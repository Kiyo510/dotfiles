"""青空文庫の XHTML（Shift_JIS）から本文を抜き、文の長さ・文末・文頭の接続詞・読点を数える。
使い方: python3 -I measure.py <raw.html> [...]
"""
import re, sys, statistics, collections, html

CONJ = ["しかし","そして","また","だから","それで","ところが","つまり","例えば","たとえば","もっとも","それから","すなわち","従って","したがって","そこで","けれども","ただし","なお","要するに","一方","さらに","もちろん","実際","結局","第一","それゆえ","しかも","かくして","それにしても"]

def body(path):
    raw = open(path, "rb").read().decode("shift_jis", errors="replace")
    m = re.search(r'<div class="main_text">(.*?)<div class="bibliographical_information">', raw, re.S)
    t = m.group(1) if m else raw
    t = re.sub(r"<rp>.*?</rp>|<rt>.*?</rt>", "", t, flags=re.S)
    t = re.sub(r"<br\s*/?>", "\n", t)
    t = re.sub(r"<[^>]+>", "", t)
    t = html.unescape(t)
    title = re.search(r"<title>(.*?)</title>", raw).group(1)
    return title, t

def sentences(t):
    t = re.sub(r"[ \t　]+", "", t)
    out = []
    for para in t.split("\n"):
        para = para.strip()
        if not para: continue
        # 鉤括弧内の。で切らない簡易処理
        buf, depth = "", 0
        for ch in para:
            buf += ch
            if ch in "「『（": depth += 1
            elif ch in "」』）": depth = max(0, depth-1)
            elif ch in "。？！" and depth == 0:
                out.append(buf); buf = ""
        if buf.strip(): out.append(buf)
    return [s for s in out if len(s) >= 2]

def ending(s):
    s = s.rstrip("。？！」』）")
    for e in ["のである","のであろう","であろう","である","であった","ではない","であるが","ない","なかった","ている","ていた","と思う","と思われる","らしい","ようである","かもしれない","のだ","だろう","ろう","た","だ","る","う","か"]:
        if s.endswith(e): return e
    return "他(" + s[-2:] + ")"

for p in sys.argv[1:]:
    title, t = body(p)
    ss = sentences(t)
    lens = [len(s) for s in ss]
    mean = statistics.mean(lens); sd = statistics.pstdev(lens)
    ends = collections.Counter(ending(s) for s in ss)
    conj = collections.Counter()
    for s in ss:
        for c in CONJ:
            if s.startswith(c): conj[c] += 1; break
    commas = [s.count("、") for s in ss]
    paras = [x for x in t.split("\n") if x.strip()]
    psent = [len(sentences(x)) for x in paras]
    consec_same = sum(1 for a,b in zip(ss,ss[1:]) if ending(a)==ending(b))
    print(f"## {title} ({p.split('/')[-1]})")
    print(f"文の数 {len(ss)} / 平均 {mean:.1f} 字 / 標準偏差 {sd:.1f} / 変動係数 {sd/mean:.2f} / 最短 {min(lens)} / 最長 {max(lens)} / 中央値 {statistics.median(lens)}")
    print(f"20字以下の文 {sum(1 for l in lens if l<=20)} ({sum(1 for l in lens if l<=20)/len(lens):.0%}) / 80字以上の文 {sum(1 for l in lens if l>=80)} ({sum(1 for l in lens if l>=80)/len(lens):.0%})")
    print(f"段落数 {len(paras)} / 段落あたり文数 平均 {statistics.mean(psent):.1f} 最大 {max(psent)} / 1文だけの段落 {sum(1 for x in psent if x==1)}")
    print(f"1文あたり読点 平均 {statistics.mean(commas):.2f}")
    print(f"直前の文と文末が同じ: {consec_same}/{len(ss)-1} ({consec_same/(len(ss)-1):.0%})")
    print("文末の上位: " + ", ".join(f"{k}:{v}" for k,v in ends.most_common(12)))
    print(f"文頭の接続詞: {sum(conj.values())}/{len(ss)} ({sum(conj.values())/len(ss):.0%}) " + ", ".join(f"{k}:{v}" for k,v in conj.most_common(10)))
    print()
