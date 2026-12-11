"""lint_extra.py — natural-japanese の lint.py が拾わない書き癖の候補を並べる。

判断はしない。出た候補を直すかどうかは SKILL.md の規則で決める。誤検出も出る。
標準ライブラリだけで動く: python3 scripts/lint_extra.py [--json] <file>

各検出の後ろの「#N」は、research/human-japanese/findings/summary.md §2 の表の番号。
"""

from __future__ import annotations

import json
import re
import statistics
import sys
from pathlib import Path

# 文の長さを測るのに要る最少の文数。これより少ないと CV が数文の違いで大きく動く
MIN_SENTENCES = 8
# Claude の 3 本は 0.31〜0.34、寺田・中谷の 12 作品は 0.39〜0.59（aozora 主張 1）
UNIFORM_CV = 0.35
# 「全文が 60 字未満なら、つなげられる 2 文を探す」（#1）
LONG_SENTENCE = 60
# 「また」「さらに」「なお」は 1 文書で合わせて 2 回まで（#3）
ADDITIVE_LIMIT = 2
ADDITIVE_RE = re.compile(r"^(また|さらに|なお|加えて)[、，]")

# (規則名, 正規表現, 直す向き)。直す向きの詳細は SKILL.md
PHRASES: list[tuple[str, re.Pattern[str], str]] = [
    ("continue_closer", re.compile(
        r"参考になれば幸い|お役に立てれば幸い|いただければ、?より具体的|具体的に知りたいこと"
        r"|ほかに.{0,20}しましょうか|お気軽に"),
     "#10・#28 会話を続けさせる締め。要る情報があれば何が要るかを聞き、無ければ削る"),
    ("impersonal_opinion", re.compile(r"と考えられ(ます|る)|が重要(です|である|だ)|が求められ(ます|る)"),
     "#5 主体のない一般論。意見なら書き手を出し、決めたことは断言する"),
    ("conclusion_declaration", re.compile(r"結論から(言う|言え|申し上げ|述べ)"),
     "#27 宣言せず結論の文から始める"),
    ("candor_declaration", re.compile(r"(正直|率直)に(言う|言え|申し上げ)|先に限界を"),
     "#43 宣言を消して中身だけ書く"),
    ("vague_condition", re.compile(r"必要に応じて"),
     "#29 どんなときに何をしてほしいかを書く"),
    ("wago_nominal", re.compile(r"確かめ(?![るたてなよずれまさらぬ])|試し(?=[がをは])|出どころ|送り受け"),
     "#31 和語を名詞にした造語。確認・出典など定着した語に戻す"),
    ("quiet_verb", re.compile(r"(無言で|黙って|静かに)(失敗|落ち|握りつぶ|壊れ|無視|捨て|終わ|消え|止ま)"),
     "#44 終了コード・出力先など動作の中身を書く"),
    ("caution_padding", re.compile(r"留意が必要|考慮(する必要|すべき)|注意が必要|推奨されません"),
     "#20 削るか、誰が何をするかにする"),
    ("dodge", re.compile(r"場合によ(る|ります)|メリットもデメリットも"),
     "#21 採用・不採用・保留と理由を書く"),
    ("permission_form", re.compile(r"ても構いません"),
     "#41 すべきことは言い切る"),
    ("source_attitude", re.compile(r"と強調して(い|お)"),
     "#42 出典の態度でなく内容を書く"),
    ("euphemism", re.compile(r"改善の余地"),
     "#45 否定の評価をそのまま書く"),
    ("abstract_word", re.compile(r"本質的|解像度|最適化"),
     "#11 改善した指標や動作を書く"),
    ("acknowledgement", re.compile(r"^(承知しました|かしこまりました)"),
     "#39 成果物には本文だけを書く"),
]

DASH_RE = re.compile(r"—|――")
PREDICATE_COLON_RE = re.compile(r"(です|ます|ました|でした|通り|とおり|以下|次)\s*[:：]\s*$")
COLON_SPACE_RE = re.compile(r"： ")
SLASH_RE = re.compile(r"／")
QUOTE_RE = re.compile(r"「([^「」]{1,8})」(?!\s*(と|という|って))")
SENTENCE_END_RE = re.compile(r"(?<=[。！？!?])")
URL_RE = re.compile(r"https?://\S+")
INLINE_CODE_RE = re.compile(r"`[^`]*`")
LIST_MARK_RE = re.compile(r"^\s*([-*+]|\d+[.)])\s+")


def _masked_lines(text: str) -> list[str]:
    """コードブロック・インラインコード・URL を空白に置き換えた行の一覧を返す（行番号は保つ）。"""
    lines = text.splitlines()
    out: list[str] = []
    in_fence = False
    for line in lines:
        if line.lstrip().startswith("```"):
            in_fence = not in_fence
            out.append("")
            continue
        if in_fence:
            out.append("")
            continue
        line = INLINE_CODE_RE.sub(lambda m: " " * len(m.group()), line)
        line = URL_RE.sub(lambda m: " " * len(m.group()), line)
        out.append(line)
    return out


def _sentences(lines: list[str]) -> list[tuple[int, str]]:
    """(行番号, 文) の一覧。見出し・表の行は除き、箇条書きは記号を外して文に数える。"""
    result: list[tuple[int, str]] = []
    for no, line in enumerate(lines, start=1):
        s = line.strip()
        if not s or s.startswith("#") or s.startswith("|"):
            continue
        s = LIST_MARK_RE.sub("", s)
        for part in SENTENCE_END_RE.split(s):
            part = part.strip()
            if part:
                result.append((no, part))
    return result


def _length(sentence: str) -> int:
    return len(re.sub(r"\s", "", sentence))


def check(text: str) -> list[dict]:
    """text の中の候補を {"rule", "line", "text", "hint"} の辞書で返す。"""
    lines = _masked_lines(text)
    found: list[dict] = []

    def add(rule: str, line: int, snippet: str, hint: str) -> None:
        found.append({"rule": rule, "line": line, "text": snippet.strip()[:80], "hint": hint})

    for no, line in enumerate(lines, start=1):
        if not line.strip():
            continue
        if DASH_RE.search(line):
            add("dash", no, line, "#16 読点か別の文にする")
        if PREDICATE_COLON_RE.search(line):
            add("predicate_colon", no, line, "#9 述語で文を閉じる。2〜3 個なら地の文で書く")
        if COLON_SPACE_RE.search(line):
            add("colon_space", no, line, "#9 全角コロンの後に空白を置かない")
        if SLASH_RE.search(line):
            add("slash_list", no, line, "#48 「A と B」「A または B」と書き分ける")
        if not line.lstrip().startswith("#"):
            for m in QUOTE_RE.finditer(line):
                add("quote_emphasis", no, m.group(), "#17 固有名と引用以外は「」で囲まない")
        for rule, pattern, hint in PHRASES:
            if pattern.search(LIST_MARK_RE.sub("", line.strip())):
                add(rule, no, line, hint)

    sentences = _sentences(lines)

    additive = [(no, s) for no, s in sentences if ADDITIVE_RE.match(s)]
    if len(additive) > ADDITIVE_LIMIT:
        words = "・".join(ADDITIVE_RE.match(s).group(1) for _, s in additive)
        add("additive_conjunction", additive[ADDITIVE_LIMIT][0],
            f"{len(additive)} 回（{words}）",
            "#3 足す接続詞は 2 回まで。消して主題から書き出すか、理由・逆接の語に替える")

    if len(sentences) >= MIN_SENTENCES:
        lengths = [_length(s) for _, s in sentences]
        mean = statistics.mean(lengths)
        cv = statistics.pstdev(lengths) / mean if mean else 0.0
        if cv < UNIFORM_CV:
            add("uniform_sentence_length", 1, f"{len(lengths)} 文、文長の CV {cv:.2f}",
                f"#1 CV {UNIFORM_CV} 未満。込み入った箇所は 1 文で長く書き、軽い所は短く切る")
        if max(lengths) < LONG_SENTENCE:
            add("no_long_sentence", 1, f"{len(lengths)} 文、最長 {max(lengths)} 字",
                f"#1 全文が {LONG_SENTENCE} 字未満。つなげられる 2 文を探す")

    found.sort(key=lambda f: f["line"])
    return found


def main(argv: list[str]) -> int:
    as_json = "--json" in argv
    paths = [a for a in argv if a != "--json"]
    if len(paths) != 1:
        print("usage: python3 scripts/lint_extra.py [--json] <file>", file=sys.stderr)
        return 1
    path = Path(paths[0])
    if not path.is_file():
        print(f"ファイルが読めない: {path}", file=sys.stderr)
        return 1
    findings = check(path.read_text(encoding="utf-8"))
    if as_json:
        print(json.dumps(findings, ensure_ascii=False, indent=2))
    elif not findings:
        print("候補なし")
    else:
        for f in findings:
            print(f"{f['line']:>4}  {f['rule']:<24} {f['text']}\n      → {f['hint']}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
