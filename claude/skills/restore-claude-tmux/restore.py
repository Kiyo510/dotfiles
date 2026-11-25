#!/usr/bin/env python3
"""再起動前にtmuxで開いていたClaudeセッションを、resurrect復元後の各ペインへ resume で開き直す。

tmux-resurrect の last ファイルは、再起動直前の各ペインの位置・cwd・タイトル・起動コマンドを
保持している。Claudeが動いていたペインのタイトルは Claude が付ける会話タイトル（aiTitle）なので、
~/.claude/projects/<escaped-cwd>/*.jsonl の aiTitle と突き合わせればセッションIDを逆引きできる。
逆引きできたペインへ `tmux send-keys ... claude --resume <id>` を送る。

macOSは他プロセスのenvを読めず、動作中ClaudeのセッションIDを外から直接取得できないため、
この aiTitle 照合が唯一の実用的な同定手段になっている。

デフォルトは dry-run（計画を表示するだけ）。--go で実際に送信する。
"""
import glob
import json
import os
import subprocess
import sys
import time

HOME = os.path.expanduser("~")
PROJECTS_DIR = os.path.join(HOME, ".claude", "projects")
RESURRECT_DIRS = [
    os.path.join(HOME, ".local", "share", "tmux", "resurrect"),
    os.path.join(HOME, ".tmux", "resurrect"),
]
# タイトル先頭に付くステータス記号（Claude Code のインジケータ）
STATUS_PREFIXES = ("✳", "✻", "✽", "✢", "·", "*")
DEFAULT_TITLES = {"Claude Code", "claude"}


def find_resurrect_last(override=None):
    dirs = [override] if override else RESURRECT_DIRS
    for d in dirs:
        if not d:
            continue
        last = os.path.join(d, "last")
        if os.path.exists(last):
            return os.path.realpath(last)
    return None


def parse_resurrect_panes(path):
    """resurrect の pane 行を辞書のリストに変換する。

    pane 行はタブ区切り。cwd はパス風（先頭 ':/'）のフィールドで、その1つ前が title、
    2つ前が pane_index。末尾2つが current_command と full_command（先頭 ':'）。
    """
    panes = []
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            parts = line.rstrip("\n").split("\t")
            if not parts or parts[0] != "pane":
                continue
            cwd_idx = None
            for i in range(2, len(parts)):
                p = parts[i]
                if p.startswith(":/") or p.startswith("/"):
                    cwd_idx = i
                    break
            if cwd_idx is None or cwd_idx < 4:
                continue
            panes.append({
                "session": parts[1],
                "window": parts[2],
                "pane_index": parts[cwd_idx - 2],
                "title": parts[cwd_idx - 1],
                "cwd": parts[cwd_idx].lstrip(":"),
                "current_command": parts[-2] if len(parts) >= 2 else "",
                "full_command": parts[-1].lstrip(":"),
            })
    return panes


def is_claude_pane(pane):
    cmd = pane["current_command"].lower()
    full = pane["full_command"].lower()
    if "claude" in cmd:
        return True
    return full == "claude" or full.startswith("claude ")


def clean_title(title):
    t = title.strip()
    for pfx in STATUS_PREFIXES:
        if t.startswith(pfx):
            t = t[len(pfx):].strip()
            break
    return t


def escaped_project_dir(cwd):
    """cwd を Claude のプロジェクトディレクトリ名へ変換（'/' と '.' を '-' に置換）。"""
    return cwd.replace("/", "-").replace(".", "-")


def build_title_index(cwd, cache):
    """cwd のプロジェクトディレクトリ内で {aiTitle -> (session_id, mtime)} を作る。

    各 jsonl の「最後に現れた aiTitle」をそのセッションの現行タイトルとみなす。
    同一タイトルが複数セッションにある場合は mtime が新しい方を採用する。
    """
    if cwd in cache:
        return cache[cwd]
    pdir = os.path.join(PROJECTS_DIR, escaped_project_dir(cwd))
    index = {}
    if os.path.isdir(pdir):
        for fp in glob.glob(os.path.join(pdir, "*.jsonl")):
            sid = os.path.splitext(os.path.basename(fp))[0]
            mtime = os.path.getmtime(fp)
            last_title = None
            try:
                with open(fp, encoding="utf-8", errors="replace") as f:
                    for line in f:
                        if '"aiTitle"' not in line:
                            continue
                        try:
                            o = json.loads(line)
                        except json.JSONDecodeError:
                            continue
                        t = o.get("aiTitle")
                        if t is None and isinstance(o.get("message"), dict):
                            t = o["message"].get("aiTitle")
                        if t:
                            last_title = t
            except OSError:
                continue
            if last_title:
                prev = index.get(last_title)
                if prev is None or mtime > prev[1]:
                    index[last_title] = (sid, mtime)
    cache[cwd] = index
    return index


def tmux_current_target():
    pane_id = os.environ.get("TMUX_PANE")
    if not pane_id:
        return None
    try:
        out = subprocess.check_output(
            ["tmux", "display-message", "-p", "-t", pane_id,
             "#{session_name}:#{window_index}.#{pane_index}"],
            text=True,
        ).strip()
        return out or None
    except (subprocess.CalledProcessError, FileNotFoundError):
        return None


def tmux_existing_targets():
    try:
        out = subprocess.check_output(
            ["tmux", "list-panes", "-a", "-F",
             "#{session_name}:#{window_index}.#{pane_index}"],
            text=True,
        )
        return set(out.split())
    except (subprocess.CalledProcessError, FileNotFoundError):
        return set()


def tmux_window_names():
    """ライブ tmux から {"session:window_index" -> window_name} を作る。

    resurrect の last はウィンドウ index しか持たないため、名前は復元後の
    現在の tmux から引く。取得できないときは空 dict を返す（列は空欄になる）。
    """
    try:
        out = subprocess.check_output(
            ["tmux", "list-windows", "-a", "-F",
             "#{session_name}:#{window_index}\t#{window_name}"],
            text=True,
        )
    except (subprocess.CalledProcessError, FileNotFoundError):
        return {}
    names = {}
    for line in out.splitlines():
        key, _, name = line.partition("\t")
        if key:
            names[key] = name
    return names


def send_resume(target, session_id):
    subprocess.check_call(
        ["tmux", "send-keys", "-t", target, "-l",
         "claude --resume %s" % session_id])
    subprocess.check_call(["tmux", "send-keys", "-t", target, "Enter"])


def main():
    go = "--go" in sys.argv
    override = None
    batch_size = 3
    interval = 45
    for i, a in enumerate(sys.argv):
        if a == "--dir" and i + 1 < len(sys.argv):
            override = sys.argv[i + 1]
        if a == "--batch" and i + 1 < len(sys.argv):
            batch_size = max(1, int(sys.argv[i + 1]))
        if a == "--interval" and i + 1 < len(sys.argv):
            interval = max(0, int(sys.argv[i + 1]))

    last = find_resurrect_last(override)
    if not last:
        print("エラー: tmux-resurrect の last ファイルが見つからない。")
        print("  探索先: " + ", ".join(RESURRECT_DIRS))
        return 1

    age = time.time() - os.path.getmtime(last)
    age_str = "%d分前" % (age / 60) if age < 3600 else "%.1f時間前" % (age / 3600)
    print("resurrect: %s" % last)
    print("保存時刻: %s（%s）" % (
        time.strftime("%Y-%m-%d %H:%M:%S", time.localtime(os.path.getmtime(last))),
        age_str))
    if age > 6 * 3600:
        print("⚠️ 保存が6時間以上前。再起動直前に Ctrl+F Ctrl+S で保存し直した状態か確認すること。")
    print()

    panes = [p for p in parse_resurrect_panes(last) if is_claude_pane(p)]
    if not panes:
        print("resurrect の中に Claude ペインが見つからなかった。")
        return 0

    self_target = tmux_current_target()
    existing = tmux_existing_targets()
    win_names = tmux_window_names()
    cache = {}
    used_ids = {}  # session_id -> target（重複 resume 防止）

    plan = []       # (target, window, cwd, title, session_id)
    skipped = []    # (target, window, title, reason)

    for p in panes:
        target = "%s:%s.%s" % (p["session"], p["window"], p["pane_index"])
        window = win_names.get("%s:%s" % (p["session"], p["window"]), "")
        title = clean_title(p["title"])
        if target == self_target:
            skipped.append((target, window, title, "このスキルを実行中のペイン自身"))
            continue
        if existing and target not in existing:
            skipped.append((target, window, title, "復元後にこのペインが存在しない"))
            continue
        if not title or title in DEFAULT_TITLES:
            skipped.append((target, window, title or "(空)", "タイトル未生成でセッション特定不可"))
            continue
        index = build_title_index(p["cwd"], cache)
        hit = index.get(title)
        if not hit:
            skipped.append((target, window, title, "aiTitle 一致なし（cwd: %s）" % p["cwd"]))
            continue
        sid = hit[0]
        if sid in used_ids:
            skipped.append((target, window, title, "同一IDを %s で既に resume 予定（重複）" % used_ids[sid]))
            continue
        used_ids[sid] = target
        plan.append((target, window, p["cwd"], title, sid))

    print("=== resume 対象 (%d) ===" % len(plan))
    for target, window, cwd, title, sid in plan:
        print("  %-10s  %-24s  %-8s  %s" % (target, window, sid[:8], title))
    if skipped:
        print()
        print("=== スキップ (%d) ===" % len(skipped))
        for target, window, title, reason in skipped:
            print("  %-10s  %-24s  %s  — %s" % (target, window, title, reason))

    if not go:
        print()
        print("上記は dry-run。実行するには --go を付けて再実行する。")
        return 0

    if not plan:
        print()
        print("送信対象なし。")
        return 0

    # 一斉に起動すると、各セッションが MCP サーバー（uvx・npx）を同時に立ち上げ、
    # Spotlight やウイルス対策の走査も重なって Mac 全体が数十分重くなる。
    # 数個ずつ間隔を空けて起動し、前の組の MCP 起動が落ち着いてから次を開く。
    batches = [plan[i:i + batch_size] for i in range(0, len(plan), batch_size)]
    print()
    print("=== 送信中（%d 個ずつ・%d 秒間隔・全 %d 組、約 %d 分） ===" % (
        batch_size, interval, len(batches), (len(batches) - 1) * interval // 60))
    for n, batch in enumerate(batches, 1):
        if n > 1:
            time.sleep(interval)
        print("--- %d/%d 組目（%s） ---" % (n, len(batches), time.strftime("%H:%M:%S")))
        for target, window, cwd, title, sid in batch:
            try:
                send_resume(target, sid)
                print("  ✓ %s → claude --resume %s (%s)" % (target, sid[:8], title))
            except subprocess.CalledProcessError as e:
                print("  ✗ %s 送信失敗: %s" % (target, e))
        sys.stdout.flush()
    return 0


if __name__ == "__main__":
    sys.exit(main())
