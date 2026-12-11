#!/usr/bin/env python3
"""青空文庫のテキストと比較用の文章について、文の統計を測る。

使い方:
    python3 -I aozora_measure.py GROUP:PATH [GROUP:PATH ...]

GROUP は集計のまとまり（例: terada, nakaya, claude）。PATH は読み込むファイル。
標準ライブラリだけで動く。形態素解析は使わず、文末・体言止めは文字の並びで近似する。

青空文庫の形式（「【テキスト中に現れる記号について】」か「底本：」を含む）なら、
次を取り除いてから測る。
- 先頭の題名・著者名の行と、記号の説明のブロック（----- で囲まれた部分）
- 「底本：」以降のフッタ
- 見出し・字下げ・字上げなど、行全体が注記の行
- ルビ《…》、ルビの始まりの｜、注記［＃…］、外字の※
読み込むファイルは UTF-8 で読めなければ CP932（Shift_JIS）で読む。
"""
from __future__ import annotations

import re
import statistics
import sys
from collections import Counter, defaultdict

RUBY_RE = re.compile(r"《[^》]*》")
NOTE_RE = re.compile(r"※?［＃[^］]*］")
HEADING_LINE_RE = re.compile(r"［＃[^］]*(見出し|字上げ|地付き|改ページ|ページの左右中央)[^］]*］")

OPEN_BRACKETS = "「『（(【〔［"
CLOSE_BRACKETS = "」』）)】〕］"
SENTENCE_END = "。！？!?"

CONJUNCTIONS = [
    "しかし", "だが", "けれども", "ところが", "でも", "それでも",
    "また", "さらに", "更に", "しかも", "そして", "それから", "それで",
    "つまり", "すなわち", "即ち", "要するに",
    "なお", "尚", "ただし", "但し", "もっとも",
    "一方", "だから", "従って", "したがって", "そのため", "このため",
    "例えば", "たとえば", "ところで", "まず", "先ず", "次に", "最後に",
]
# 長いものから照合する（「それでも」を「それで」より先に）
CONJUNCTIONS_SORTED = sorted(CONJUNCTIONS, key=len, reverse=True)

HIRAGANA_NOUN_ENDINGS = ("こと", "もの", "ところ", "ため", "わけ", "はず", "とき", "まま")

KANJI_RE = re.compile(r"[一-龠々〆ヶ]")
KATAKANA_RE = re.compile(r"[ァ-ヺー]")
HIRAGANA_RE = re.compile(r"[ぁ-ゖ]")
KATAKANA_WORD_RE = re.compile(r"[ァ-ヺ][ァ-ヺー]+")
PUNCT_OR_SPACE_RE = re.compile(r"[\s　、。，．・「」『』（）()【】〔〕［］！？!?：:；;…―ー-]")


def read_text(path: str) -> str:
    with open(path, "rb") as f:
        data = f.read()
    try:
        return data.decode("utf-8")
    except UnicodeDecodeError:
        return data.decode("cp932", errors="replace")


def is_aozora(text: str) -> bool:
    return "【テキスト中に現れる記号について】" in text or "\n底本：" in text


def clean_aozora(text: str) -> list[str]:
    lines = text.replace("\r\n", "\n").replace("\r", "\n").split("\n")
    # 先頭の記号説明ブロックを飛ばす
    dash_idx = [i for i, l in enumerate(lines[:60]) if re.fullmatch(r"-{10,}", l.strip())]
    start = dash_idx[1] + 1 if len(dash_idx) >= 2 else 2
    body = []
    for line in lines[start:]:
        if line.startswith("底本：") or line.startswith("底本:"):
            break
        if HEADING_LINE_RE.search(line):
            continue
        line = NOTE_RE.sub("", line)
        line = RUBY_RE.sub("", line)
        line = line.replace("｜", "")
        body.append(line)
    return paragraphs_from_lines(body)


def clean_plain(text: str) -> list[str]:
    lines = text.replace("\r\n", "\n").split("\n")
    # 1 行目は題名として除く。Markdown の見出し行も除く
    body = [l for l in lines[1:] if not l.lstrip().startswith("#")]
    return paragraphs_from_lines(body)


def paragraphs_from_lines(lines: list[str]) -> list[str]:
    """空でない 1 行を 1 段落とみなす（青空文庫は 1 段落 1 行で入力されている）。"""
    paras = []
    for l in lines:
        s = l.strip().strip("　")
        if s:
            paras.append(s)
    return paras


def split_sentences(paragraph: str) -> list[str]:
    """括弧の外の。！？で文を切る。段落の末尾に句点がなくても 1 文とする。"""
    sents = []
    buf = []
    depth = 0
    i = 0
    n = len(paragraph)
    while i < n:
        ch = paragraph[i]
        buf.append(ch)
        if ch in OPEN_BRACKETS:
            depth += 1
        elif ch in CLOSE_BRACKETS:
            depth = max(0, depth - 1)
        elif ch in SENTENCE_END and depth == 0:
            # 「？！」「。」」のような続きの記号を同じ文に含める
            while i + 1 < n and paragraph[i + 1] in SENTENCE_END:
                i += 1
                buf.append(paragraph[i])
            s = "".join(buf).strip()
            if s:
                sents.append(s)
            buf = []
        i += 1
    rest = "".join(buf).strip()
    if rest:
        sents.append(rest)
    return [s for s in sents if visible_len(s) > 0]


def visible_len(s: str) -> int:
    return len(re.sub(r"[\s　]", "", s))


def classify_ending(sentence: str) -> str:
    s = sentence.rstrip(SENTENCE_END + " 　")
    if not s:
        return "その他"
    if s[-1] in CLOSE_BRACKETS:
        return "括弧閉じ"
    s = s.rstrip("…―")
    if not s:
        return "その他"
    if re.search(r"(か|かしら|かな)$", s):
        return "か(疑問)"
    if re.search(r"(です|でしょう|でした|ですね|ですよ)$", s):
        return "です"
    if re.search(r"(ます|ません|ました|ましょう|ませんでした|ますね|ますよ)$", s):
        return "ます"
    if re.search(r"(ね|よ|さ|わ|ぞ|ぜ|な)$", s):
        return "ね/よ等(終助詞)"
    if re.search(r"(である|であろう)$", s):
        return "である"
    if re.search(r"(だった|であった|かった|た)$", s):
        return "た(過去)"
    if re.search(r"[んい]だ$", s) and not re.search(r"(きれい|嫌い|好き|みたい)だ$", s):
        return "た(過去)"  # 読んだ・泳いだ
    if re.search(r"(だ|だろう)$", s):
        return "だ"
    if re.search(r"(ない|ぬ|ず|まい)$", s):
        return "ない(否定)"
    if s.endswith("る"):
        return "る"
    if re.search(r"[うくすつむぶぐ]$", s):
        return "う段(る以外)"
    if s.endswith("い"):
        return "い(形容詞)"
    if KANJI_RE.search(s[-1]) or KATAKANA_RE.search(s[-1]) or re.match(r"[0-9０-９A-Za-zＡ-Ｚａ-ｚ]", s[-1]):
        return "体言止め"
    if s.endswith(HIRAGANA_NOUN_ENDINGS):
        return "体言止め"
    return "その他"


AMBIGUOUS_CONJ = {"また", "でも", "まず", "先ず", "尚", "一方", "次に", "最後に", "更に"}


def leading_conjunction(sentence: str) -> str | None:
    """文頭の接続詞を返す。名詞や副詞と紛れやすい語は、直後が読点のときか、
    直後が「の・は・が・を・も」以外のときだけ接続詞とみなす（「一方の端」を除くため）。"""
    s = sentence.lstrip("　 「『（(")
    for c in CONJUNCTIONS_SORTED:
        if not s.startswith(c):
            continue
        nxt = s[len(c):len(c) + 1]
        if c in AMBIGUOUS_CONJ and nxt not in ("、", "，") and nxt in ("の", "は", "が", "を", "も", "ら"):
            return None
        return c
    return None


def runs(seq: list[str]) -> list[tuple[str, int]]:
    out = []
    prev = None
    count = 0
    for x in seq:
        if x == prev:
            count += 1
        else:
            if prev is not None:
                out.append((prev, count))
            prev, count = x, 1
    if prev is not None:
        out.append((prev, count))
    return out


def lag1_autocorr(xs: list[float]) -> float | None:
    if len(xs) < 4:
        return None
    m = statistics.mean(xs)
    den = sum((x - m) ** 2 for x in xs)
    if den == 0:
        return None
    num = sum((xs[i] - m) * (xs[i + 1] - m) for i in range(len(xs) - 1))
    return num / den


def measure(paragraphs: list[str]) -> dict:
    para_sents = [split_sentences(p) for p in paragraphs]
    para_sents = [ps for ps in para_sents if ps]
    sents = [s for ps in para_sents for s in ps]
    lengths = [visible_len(s) for s in sents]
    endings = [classify_ending(s) for s in sents]
    conj = [leading_conjunction(s) for s in sents]
    commas = [s.count("、") + s.count("，") for s in sents]
    para_counts = [len(ps) for ps in para_sents]
    text = "".join(sents)
    chars = PUNCT_OR_SPACE_RE.sub("", text)
    nchar = len(chars) or 1
    ending_runs = runs(endings)
    run_lengths = [n for _, n in ending_runs]
    mean_len = statistics.mean(lengths)
    sd_len = statistics.pstdev(lengths)
    return {
        "paragraphs": len(para_sents),
        "sentences": len(sents),
        "chars": sum(lengths),
        "lengths": lengths,
        "len_mean": mean_len,
        "len_median": statistics.median(lengths),
        "len_sd": sd_len,
        "len_cv": sd_len / mean_len if mean_len else 0.0,
        "len_p10": percentile(lengths, 10),
        "len_p90": percentile(lengths, 90),
        "short_le20": sum(1 for x in lengths if x <= 20) / len(lengths),
        "long_ge80": sum(1 for x in lengths if x >= 80) / len(lengths),
        "len_autocorr": lag1_autocorr([float(x) for x in lengths]),
        "endings": Counter(endings),
        "ending_run_max": max(run_lengths),
        "ending_run_mean": statistics.mean(run_lengths),
        "in_run_ge3": sum(n for n in run_lengths if n >= 3) / len(sents),
        "conj": Counter(c for c in conj if c),
        "conj_sentences": sum(1 for c in conj if c),
        "para_initial_conj": sum(1 for ps in para_sents if leading_conjunction(ps[0])),
        "commas_mean": statistics.mean(commas),
        "commas_median": statistics.median(commas),
        "commas_per_100chars": sum(commas) / sum(lengths) * 100,
        "para_mean": statistics.mean(para_counts),
        "para_median": statistics.median(para_counts),
        "para_sd": statistics.pstdev(para_counts),
        "para_cv": (statistics.pstdev(para_counts) / statistics.mean(para_counts)),
        "para_single": sum(1 for x in para_counts if x == 1) / len(para_counts),
        "kanji_ratio": len(KANJI_RE.findall(chars)) / nchar,
        "katakana_ratio": len(KATAKANA_RE.findall(chars)) / nchar,
        "hiragana_ratio": len(HIRAGANA_RE.findall(chars)) / nchar,
        "katakana_words_per_1000chars": len(KATAKANA_WORD_RE.findall(text)) / nchar * 1000,
    }


def percentile(xs: list[int], p: float) -> float:
    ys = sorted(xs)
    if not ys:
        return 0.0
    k = (len(ys) - 1) * p / 100
    f = int(k)
    c = min(f + 1, len(ys) - 1)
    return ys[f] + (ys[c] - ys[f]) * (k - f)


ENDING_ORDER = [
    "だ", "である", "です", "ます", "た(過去)", "る", "う段(る以外)", "い(形容詞)",
    "ない(否定)", "体言止め", "か(疑問)", "ね/よ等(終助詞)", "括弧閉じ", "その他",
]


def fmt(x, nd=2):
    if x is None:
        return "-"
    if isinstance(x, float):
        return f"{x:.{nd}f}"
    return str(x)


def print_doc_table(rows: list[tuple[str, str, dict]]) -> None:
    print("## 作品ごとの基本統計")
    hdr = ["group", "file", "段落", "文", "字", "文長平均", "中央値", "SD", "CV", "p10", "p90",
           "≤20字", "≥80字", "自己相関", "読点/文", "段落文数平均", "段落CV", "1文段落"]
    print("\t".join(hdr))
    for g, name, m in rows:
        print("\t".join([
            g, name, str(m["paragraphs"]), str(m["sentences"]), str(m["chars"]),
            fmt(m["len_mean"], 1), fmt(float(m["len_median"]), 1), fmt(m["len_sd"], 1), fmt(m["len_cv"]),
            fmt(m["len_p10"], 1), fmt(m["len_p90"], 1), fmt(m["short_le20"]), fmt(m["long_ge80"]),
            fmt(m["len_autocorr"]), fmt(m["commas_mean"]), fmt(m["para_mean"]), fmt(m["para_cv"]),
            fmt(m["para_single"]),
        ]))
    print()


def print_endings(rows: list[tuple[str, str, dict]]) -> None:
    print("## 作品ごとの文末の分布（文数に対する割合）と、同じ文末の連続")
    print("\t".join(["group", "file"] + ENDING_ORDER + ["連続最大", "連続平均", "3連以上の文の割合"]))
    for g, name, m in rows:
        n = m["sentences"]
        print("\t".join([g, name] + [fmt(m["endings"].get(e, 0) / n) for e in ENDING_ORDER]
                        + [str(m["ending_run_max"]), fmt(m["ending_run_mean"]), fmt(m["in_run_ge3"])]))
    print()


def print_conj_and_chars(rows: list[tuple[str, str, dict]]) -> None:
    print("## 作品ごとの接続詞（文頭、1,000文あたり）と文字種")
    print("\t".join(["group", "file", "接続詞で始まる文/1000文", "段落頭が接続詞の割合",
                     "漢字率", "カタカナ率", "ひらがな率", "カタカナ語/1000字", "読点/100字"]))
    for g, name, m in rows:
        n = m["sentences"]
        print("\t".join([g, name, fmt(m["conj_sentences"] / n * 1000, 1),
                         fmt(m["para_initial_conj"] / m["paragraphs"]),
                         fmt(m["kanji_ratio"], 3), fmt(m["katakana_ratio"], 3), fmt(m["hiragana_ratio"], 3),
                         fmt(m["katakana_words_per_1000chars"], 1), fmt(m["commas_per_100chars"], 2)]))
    print()


def print_groups(rows: list[tuple[str, str, dict]]) -> None:
    groups: dict[str, list[dict]] = defaultdict(list)
    for g, _, m in rows:
        groups[g].append(m)
    print("## グループごとの集計（文はすべてまとめて計算。CV と段落CVは作品ごとの値の平均）")
    print("\t".join(["group", "作品", "文", "文長平均", "中央値", "SD", "CV(まとめて)", "CV(作品平均)",
                     "≤20字", "≥80字", "読点/文", "段落文数平均", "1文段落", "段落CV(作品平均)",
                     "接続詞/1000文", "3連以上の文の割合", "連続最大", "漢字率", "カタカナ率"]))
    for g, ms in groups.items():
        lengths = [x for m in ms for x in m["lengths"]]
        n = len(lengths)
        mean = statistics.mean(lengths)
        sd = statistics.pstdev(lengths)
        total_par = sum(m["paragraphs"] for m in ms)
        chars = sum(m["chars"] for m in ms)
        print("\t".join([
            g, str(len(ms)), str(n), fmt(mean, 1), fmt(float(statistics.median(lengths)), 1), fmt(sd, 1),
            fmt(sd / mean), fmt(statistics.mean(m["len_cv"] for m in ms)),
            fmt(sum(1 for x in lengths if x <= 20) / n), fmt(sum(1 for x in lengths if x >= 80) / n),
            fmt(sum(m["commas_mean"] * m["sentences"] for m in ms) / n),
            fmt(n / total_par), fmt(sum(m["para_single"] * m["paragraphs"] for m in ms) / total_par),
            fmt(statistics.mean(m["para_cv"] for m in ms)),
            fmt(sum(m["conj_sentences"] for m in ms) / n * 1000, 1),
            fmt(sum(m["in_run_ge3"] * m["sentences"] for m in ms) / n),
            str(max(m["ending_run_max"] for m in ms)),
            fmt(sum(m["kanji_ratio"] * m["chars"] for m in ms) / chars, 3),
            fmt(sum(m["katakana_ratio"] * m["chars"] for m in ms) / chars, 3),
        ]))
    print()
    print("## グループごとの文末の分布（まとめて）")
    print("\t".join(["group"] + ENDING_ORDER))
    for g, ms in groups.items():
        c = Counter()
        for m in ms:
            c.update(m["endings"])
        n = sum(c.values())
        print("\t".join([g] + [fmt(c.get(e, 0) / n) for e in ENDING_ORDER]))
    print()
    print("## グループごとの接続詞の内訳（文頭、1,000文あたり。0 は省く）")
    for g, ms in groups.items():
        c = Counter()
        for m in ms:
            c.update(m["conj"])
        n = sum(m["sentences"] for m in ms)
        items = ", ".join(f"{k}={v / n * 1000:.1f}" for k, v in c.most_common())
        print(f"{g}: {items}")
    print()


def main(argv: list[str]) -> int:
    if not argv:
        print(__doc__)
        return 2
    rows = []
    for arg in argv:
        if ":" not in arg:
            print(f"GROUP:PATH の形で渡す: {arg}", file=sys.stderr)
            return 2
        group, path = arg.split(":", 1)
        text = read_text(path)
        paras = clean_aozora(text) if is_aozora(text) else clean_plain(text)
        m = measure(paras)
        rows.append((group, path.rsplit("/", 1)[-1], m))
    print_doc_table(rows)
    print_endings(rows)
    print_conj_and_chars(rows)
    print_groups(rows)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
