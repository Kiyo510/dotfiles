#!/usr/bin/env python3
"""日付と自分のキャラごとのデータ（JSON）を検査し、assets/page.html に埋め込んで index.html を作る。

使い方: build_page.py "<日付> <キャラ>.json" 出力先.html
データの形は references/report.md を参照。問題があれば何も書き出さず、終了コード 1 で終わる。
"""
import json
import pathlib
import sys

RESULTS = {"勝", "負", "不明"}
WHERE = {"ステージ上", "崖のそば", "場外"}
CONF = {"確か", "推定", "低い"}


def check(day: dict) -> list[str]:
    errors: list[str] = []

    def need(obj: dict, keys: str, label: str) -> bool:
        missing = [k for k in keys.split() if obj.get(k) in (None, "")]
        if missing:
            errors.append(f"{label}: {', '.join(missing)} がない")
        return not missing

    need(day, "date character headline recordings", "全体")
    recordings = day.get("recordings") or []
    files = [r.get("file") for r in recordings]
    if len(files) != len(set(files)):
        errors.append("同じ録画が 2 回入っている")
    starts = [r.get("start") or "" for r in recordings]
    if starts != sorted(starts):
        errors.append("録画が開始時刻の順に並んでいない")

    for rec in recordings:
        label = rec.get("file", "?")
        if not need(rec, "file start seconds matches", label):
            continue
        if not rec["file"].startswith(day.get("date", "")):
            errors.append(f"{label}: {day.get('date')} の録画ではない")
        matches = rec["matches"]
        if not all([need(m, "n t opp result", f"{label} #{m.get('n')}") for m in matches]):
            continue
        numbers = [m["n"] for m in matches]
        if numbers != sorted(set(numbers)):
            errors.append(f"{label}: 試合の番号が小さい順に並んでいないか、重なっている")
            continue
        for m in matches:
            if m["result"] not in RESULTS:
                errors.append(f"{label} #{m['n']}: result が {m['result']}")
        begins = [m["t"] for m in matches]
        if begins != sorted(begins):
            errors.append(f"{label}: 試合が時刻の順に並んでいない")
        span = dict(zip(numbers, zip(begins, [*begins[1:], rec["seconds"]])))
        for key in ("deaths", "kills"):
            fields = "n t pct how where move conf why" + (" kind hit" if key == "deaths" else "")
            for x in rec.get(key) or []:
                at = f"{label} {key} #{x.get('n')} {x.get('t')}秒"
                if not need(x, fields, at):
                    continue
                if x["n"] not in span:
                    errors.append(f"{at}: その番号の試合がない")
                elif not span[x["n"]][0] <= x["t"] <= span[x["n"]][1]:
                    errors.append(f"{at}: 試合の時間の外")
                if x["where"] not in WHERE:
                    errors.append(f"{at}: where が {x['where']}")
                if x["conf"] not in CONF:
                    errors.append(f"{at}: conf が {x['conf']}")
    return errors


def main() -> int:
    source, output = map(pathlib.Path, sys.argv[1:3])
    day = json.loads(source.read_text())
    if errors := check(day):
        print("\n".join(errors), file=sys.stderr)
        return 1
    matches = [m for r in day["recordings"] for m in r["matches"]]
    count = {k: sum(m["result"] == k for m in matches) for k in ("勝", "負", "不明")}
    characters = "、".join(dict.fromkeys(m["opp"] for m in matches))
    search = f"スマブラSPの対戦録画の解析、{day['date']} {day['character']}。{len(matches)}試合 {count['勝']}勝{count['負']}敗。相手: {characters}"[:500]
    escape = lambda s: s.replace("&", "&amp;").replace('"', "&quot;").replace("<", "&lt;")
    html = (pathlib.Path(__file__).parent.parent / "assets/page.html").read_text()
    html = html.replace("__TITLE__", escape(f"{day['date']} {day['character']}"), 1)
    html = html.replace("__SEARCH__", escape(search), 1)
    # </script> で JSON の要素が閉じないように < を逃がす
    html = html.replace("__DATA__", json.dumps(day, ensure_ascii=False).replace("<", "\\u003c"), 1)
    output.write_text(html)
    for r in day["recordings"]:
        print(r["start"], f"試合 {len(r['matches'])}", f"被撃墜 {len(r.get('deaths') or [])}", f"撃墜 {len(r.get('kills') or [])}")
    print("計", len(matches), count)
    return 0


if __name__ == "__main__":
    sys.exit(main())
