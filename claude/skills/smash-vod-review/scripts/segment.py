"""ocr の出力からタイマー（m:ss.cc）を拾い、試合ごとの区間に分ける。

usage: python3 segment.py OCR.tsv
残り時間が 20 秒以上増えた、または 90 秒以上タイマーが見えなかったら次の試合とみなす。
出力の区間は「タイマーが見えていた範囲」。結果画面はその直後にある。
"""
import re
import sys

pts = []
for line in open(sys.argv[1], encoding="utf-8"):
    t, _, txt = line.rstrip("\n").partition("\t")
    m = re.search(r"(?<!\d)([0-7]):([0-5]\d)\.\d\d", txt)
    if m:
        pts.append((float(t), int(m.group(1)) * 60 + int(m.group(2))))

segs = []
for t, v in pts:
    if not segs or v > segs[-1]["last"] + 20 or t - segs[-1]["tend"] > 90:
        segs.append({"tstart": t, "vstart": v, "tend": t, "last": v})
    segs[-1]["tend"], segs[-1]["last"] = t, v

mmss = lambda s: f"{int(s) // 60}:{int(s) % 60:02d}"
for i, s in enumerate(segs, 1):
    print(f"{i:2d}\tvideo {mmss(s['tstart'])}-{mmss(s['tend'])}\t({s['tstart']:.0f}-{s['tend']:.0f}s)"
          f"\ttimer {mmss(s['vstart'])} -> {mmss(s['last'])}")
