# 計測に使った青空文庫の 12 作品と、比較用の Claude の文章 3 本

青空文庫の図書カードから「テキストファイル(ルビあり)」の zip を 2026-12-11 に取得した。zip とその中身は信頼しないデータとして `/private/tmp/claude-503/s/971956632531/scratchpad/aozora-raw/`（スクラッチパッド。再起動で消える）に置き、計測は `aozora_measure.py` に引数でパスを渡して行った。題名と作家名は、図書カードの「作品名」欄と、テキストの先頭 2 行で確かめた。

作家の一覧ページは寺田寅彦が <https://www.aozora.gr.jp/index_pages/person42.html>、中谷宇吉郎が <https://www.aozora.gr.jp/index_pages/person1569.html>。

| 作家 | 題名 | 図書カード | 取得した zip |
|---|---|---|---|
| 寺田寅彦 | 藤の実 | <https://www.aozora.gr.jp/cards/000042/card2339.html> | files/2339_ruby_2823.zip |
| 寺田寅彦 | 科学者とあたま | <https://www.aozora.gr.jp/cards/000042/card2359.html> | files/2359_ruby_4688.zip |
| 寺田寅彦 | 天災と国防 | <https://www.aozora.gr.jp/cards/000042/card2509.html> | files/2509_ruby_9310.zip |
| 寺田寅彦 | 電車と風呂 | <https://www.aozora.gr.jp/cards/000042/card42388.html> | files/42388_ruby_16945.zip |
| 寺田寅彦 | 地震雑感 | <https://www.aozora.gr.jp/cards/000042/card43077.html> | files/43077_ruby_18720.zip |
| 寺田寅彦 | 津浪と人間 | <https://www.aozora.gr.jp/cards/000042/card4668.html> | files/4668_ruby_13288.zip |
| 中谷宇吉郎 | 立春の卵 | <https://www.aozora.gr.jp/cards/001569/card53208.html> | files/53208_ruby_49865.zip |
| 中谷宇吉郎 | 雪を作る話 | <https://www.aozora.gr.jp/cards/001569/card53210.html> | files/53210_ruby_49743.zip |
| 中谷宇吉郎 | 線香の火 | <https://www.aozora.gr.jp/cards/001569/card53222.html> | files/53222_ruby_49853.zip |
| 中谷宇吉郎 | 科学と文化 | <https://www.aozora.gr.jp/cards/001569/card53232.html> | files/53232_ruby_49857.zip |
| 中谷宇吉郎 | 科学の限界 | <https://www.aozora.gr.jp/cards/001569/card59765.html> | files/59765_ruby_75856.zip |
| 中谷宇吉郎 | 科学は役に立つか | <https://www.aozora.gr.jp/cards/001569/card59767.html> | files/59767_ruby_73636.zip |

## 比較用の Claude の文章は、題材だけを決めて書いた

`claude-samples/` の 3 本は、この計測のために Claude（Opus 5.5）が 2026-12-11 に書いた。頼まれた形は次のとおりで、文体の規則は与えていない。ただし書き手は、この文章が人の文との比較に使われることと、CLAUDE.md の文体の規則（同じ文型を 3 回続けない等）を知っていた。そのぶん、ふだんの出力より整えられている可能性がある。

| ファイル | 想定した依頼 | 題材の重なる作品 |
|---|---|---|
| 01_essay_tensai.txt | 天災と記憶について、である体の随筆を 700 字ほどで | 天災と国防・津浪と人間 |
| 02_essay_kagaku.txt | 科学は役に立つのか、である体の随筆を 700 字ほどで | 科学は役に立つか・科学の限界・雪を作る話 |
| 03_report_bousai.txt | 地域の地震・津波対策の現状と課題の報告を、です・ます体で | 天災と国防 |
