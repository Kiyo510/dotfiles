#!/usr/bin/env python3
"""ブラインドテストの回答ページと答えのファイルを作る。

入力の pairs.json（id・topic・ai・human を持つ配列）を読み、組ごとに AI の文を A／B の
どちらに置くかを乱数で決める。ページには A／B の本文だけを書き、どちらが AI かは
answers-*.json にだけ書く。

使い方: build_page.py <pairs.json> <テンプレートの html> <出力の html> <出力の answers.json> <seed>
"""
import html, json, random, sys

pairs_path, tpl_path, out_html, out_answers, seed = sys.argv[1:6]
pairs = json.load(open(pairs_path, encoding="utf-8"))
rng = random.Random(int(seed))

items, answers = [], []
for p in pairs:
    ai_is_a = rng.random() < 0.5
    a, b = (p["ai"], p["human"]) if ai_is_a else (p["human"], p["ai"])
    items.append({"id": p["id"], "topic": p["topic"], "a": a, "b": b})
    answers.append({
        "id": p["id"],
        "topic": p["topic"],
        "ai_side": "A" if ai_is_a else "B",
        "human_source": p["source"],
        "ai_text": p["ai"],
    })

data = json.dumps(items, ensure_ascii=False).replace("</", "<\\/")
page = open(tpl_path, encoding="utf-8").read().replace("/*__DATA__*/[]", data)
open(out_html, "w", encoding="utf-8").write(page)
json.dump({"seed": int(seed), "pairs": answers}, open(out_answers, "w", encoding="utf-8"),
          ensure_ascii=False, indent=2)
print(f"{len(items)} 組。AI が A の組: {sum(1 for x in answers if x['ai_side'] == 'A')}")
