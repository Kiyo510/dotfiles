# 上流の coji/natural-japanese に PR として出せる候補

human-japanese で NJ の扱いを変えた点と、NJ に無い規則のうち、ほかの利用者にも効きそうなものを 6 件挙げる。出すかどうかはユーザーが決める。ここでは PR も issue も出していない。

どの候補も、改善後のブラインドテストで効果を確かめられていない。human-japanese を読み込んだ書き手の文は 40 組中 30 組で見分けられた（`blind-test/result-after.md`）。根拠は調査と計測だけで、規則を当てた結果、人と見分けがつかなくなったという証拠は無い。PR に書くときもこの点を添える。

照合した NJ は、ローカルのキャッシュにある v2.0.0。上流の最新版でもう直っている可能性は確かめていない。【未検証】出す前に上流の main と issue を確認する。

## lint.py の指摘の見直し（4 件）

human-japanese の SKILL.md「2. natural-japanese の lint.py を流す」の表で、NJ と扱いを変えたもの。

| # | NJ の扱い | 候補の中身 | 根拠 |
|---|---|---|---|
| 1 | `nominal_ending`: 体言止めが無いと指摘する | 論理的な文章では指摘しないか、ジャンルで閾値を変える | 寺田・中谷の 12 作品のうち 10 作品で、体言止めの割合が 0%（`findings/aozora.md` 主張 6、`findings/summary.md` §3「体言止めは…」）。X では逆に「多すぎる」が AI の印とされている |
| 2 | `low_lexical_diversity_ttr`: 語彙の多様性が低いと指摘する | 短い文書では出さない。AI のほうが TTR が高いという研究を README か SKILL.md に注記する | AI のほうが TTR が高いという研究が 4 本ある（`findings/summary.md` §3「語彙の多様性（TTR）は…」、`findings/papers.md`） |
| 3 | `low_sentence_variance`・`low_burstiness`: 文長の CV 0.25 を閾値にする | 閾値を 0.35 前後に上げる | Claude の文は CV 0.31〜0.34 で、閾値 0.25 では拾われない。人の随筆は 0.39〜0.59（`findings/aozora.md` 主張 1、`evidence/aozora_measure_output.txt`） |
| 4 | `paragraph_lead_conjunction`: 段落頭の接続詞を指摘する | 「しかし」「それで」のように前を受ける語は外し、「また」「さらに」のような足す語だけを数える | 人と AI の差は接続詞の数より種類に出る。人の 12 作品で「さらに」は 0 回、「また」は Claude の 1/5〜1/10（`findings/aozora.md` 主張 4、`findings/summary.md` §2 #3） |

## NJ に無い規則（2 件）

| # | 候補の中身 | 根拠 |
|---|---|---|
| 5 | 返信と依頼の型（会話を続けさせる締めの句、「承知しました」の残り、依頼を条件節で包む）を規則か lint に足す。human-japanese の `scripts/lint_extra.py` の `continue_closer`・`acknowledgement` がそのまま使える | 「〜を教えていただければ、より具体的なアドバイスができます」は、Claude に多い句として論文が特定している（`findings/papers.md` P21、林2026）。NJ にはこの群の規則がほぼ無い（`findings/summary.md` §2 #28・#39） |
| 6 | 記号の検出（ダッシュ、述語のあとのコロン、全角スラッシュの並列）を lint に足す。`lint_extra.py` の `dash`・`predicate_colon`・`slash_list` が使える | `findings/summary.md` §2 #9・#16・#48。ダッシュは英語の学術文では人のほうが多く、新しいモデルは避け始めているので、日本語の仕事の文章に限る注記が要る（同 §3「ダッシュは…」） |

## 出さないもの

文の長さ・書き手の立場・言葉などの節の規則は、NJ の SKILL.md の方針（結論から書く、元に無い内容を足さない）と重なるか、human-japanese の調査でしか裏付けていない。上流に出すには根拠が弱いので、候補から外した。
