#!/bin/bash
# 要約（compaction）で仕様の細部が落ちないようにする。
#  precompact : stdout が要約への指示になる。残すものを指示する
#  compact    : SessionStart(compact) の stdout が文脈に入る。今の段階の完了条件を注入し直す
# 仕様ファイルは、ブランチ名の課題キー（PROJ-1234 など）から <リポジトリ直下>/<キー>/*TODO.md を探す。
set -u
mode=${1:-compact}
input=$(cat)
cwd=$(jq -r '.cwd // empty' <<<"$input")
cd "${cwd:-$PWD}" 2>/dev/null || exit 0
root=$(git rev-parse --show-toplevel 2>/dev/null) || root=""
branch=$(git branch --show-current 2>/dev/null)
key=$(grep -oiE '[a-z]+-[0-9]+' <<<"$branch" | head -1 | tr '[:lower:]' '[:upper:]')

todo=""
if [ -n "$key" ]; then
  # worktree では仕様ファイルが元のリポジトリ側にあることがあるので、両方を探す
  main_root=$(dirname "$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)")
  for r in "$root" "$main_root" "${CLAUDE_PROJECT_DIR:-}"; do
    [ -n "$r" ] || continue
    f=$(ls "$r/$key/"*TODO.md 2>/dev/null | head -1)
    [ -n "$f" ] && { todo=$f; break; }
  done
fi

# 進み具合が「完了」で始まらない最初の「## Step」節を抜き出す
current_step() {
  awk '
    /^## Step / { if (sec != "" && !done) { print sec; found=1; exit } sec=$0 "\n"; done=0; inprog=0; next }
    /^## / { if (sec != "" && !done) { print sec; found=1; exit } sec=""; next }
    sec != "" {
      sec = sec $0 "\n"
      if ($0 ~ /^### 進み具合/ || $0 ~ /\*\*進み具合\*\*/) { inprog=1; if ($0 ~ /完了/) done=1; next }
      if (inprog && $0 ~ /[^[:space:]]/) { if ($0 ~ /^完了/) done=1; inprog=0 }
    }
    END { if (!found && sec != "" && !done) print sec }
  ' "$1"
}

if [ "$mode" = "precompact" ]; then
  cat <<EOF
要約では次を必ず残す。
- 仕様ファイルのパス${todo:+（${todo}）}と、いま取り組んでいる段階（## Step N）
- 段階の完了条件のうち、まだ満たしていないもの
- 未解決のエラー・失敗しているテストの名前と、その最新の出力の要点
- 試して駄目だった案と、駄目だった理由（同じ案を繰り返さないため）
- ユーザーがこのセッションで下した判断・指示（原文に近い形で）
- 作ったコミットのハッシュと、まだコミットしていない変更のファイル
推測で埋めない。分からないことは「不明」と書く。
EOF
  exit 0
fi

# compact: 今の段階を注入し直す
[ -n "$todo" ] || exit 0
step=$(current_step "$todo")
echo "要約の直後なので、仕様を読み直す。仕様ファイル: $todo"
if [ -n "$step" ]; then
  echo "未完了の最初の段階（作業を続ける前に、この完了条件と照らして今の状態を確かめる）:"
  printf '%s' "$step" | head -c 8000
else
  echo "未完了の段階は見つからなかった。必要なら仕様ファイルを Read で確かめる。"
fi
exit 0
