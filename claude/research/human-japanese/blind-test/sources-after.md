# 改善後のブラインドテストのお題 40 個と、人の文の出典

作り方は Step 2（`sources.md`）と同じにした。先に人の段落を選び、その段落の事実だけを言い換えたお題を書いて、AI の書き手（Skill ツールで human-japanese を読み込んだ Claude Opus 5.5 のサブエージェント）に渡した。書き手には人の文を見せていない。AI の文の本文と、各組でどちらが AI かは `answers-after.json` にある。

人の文は 2 種類から取り、どれも `sources.md` の 20 段落とは別の段落にした。C1〜C8 は青空文庫の随筆（寺田寅彦 5、中谷宇吉郎 3）、D1〜D32 は企業の技術ブログで、公開日が 2022-11-30 以前の記事だけを使った。技術ブログはどれも Step 2 と別の記事から取った。青空文庫の C6 だけは Step 2 の A1 と同じ「雪を作る話」で、A1 の次の段落にあたる。比率は Step 2 と同じく 1:4 にした。

技術ブログは、はてなブログで運営されている 10 サイトの 2021 年のアーカイブから、Step 2 で使った記事を除いて 1 サイト 8 本ずつ機械的に取り（一覧の 3 本ごとに 1 本）、本文の `<p>` から 190〜380 字の段落を候補にした。候補から、前後の文脈を一言補えば意味が通り、コードや脚注の記号（`*2` など）、URL、英文の引用を含まない段落を選んだ。同じ記事からは 2 段落まで、イベントの報告・書評・職種や社員の紹介の記事は外した。結果としてサイボウズと Sansan の段落は入っていない。青空文庫は `../evidence/aozora_sources.md` の 12 作品のうち 7 作品から、200〜360 字の段落を選んだ。

改行とルビの扱いは Step 2 と同じ。技術ブログで `<br>` の無い改行はつなぎ、`<br>` は改行として残した。青空文庫はルビ・ルビの開始記号・入力者の注記を外した。本文は 2026-12-11 に各 URL と図書カードの zip から取得し、そのまま使った。技術ブログの本文は著作権が残るので、ここには書き出しと字数だけを記録する。

## 青空文庫（である体）

段落は、本文の空でない行を 0 から数えた番号。

|組|ページの番号|作品|図書カード|段落|書き出し|字数|ページに出したお題|
|---|---|---|---|---|---|---|---|
|C1|34|寺田寅彦「科学者とあたま」|<https://www.aozora.gr.jp/cards/000042/card2359.html>|9|頭のよい人は、あまりに多く頭の力を過信する恐れがある。|237|頭のよい人が陥りやすい、自然の観察での誤り|
|C2|11|寺田寅彦「科学者とあたま」|<https://www.aozora.gr.jp/cards/000042/card2359.html>|14|頭のいい人には他人の仕事のあらが目につきやすい。|205|他人の仕事の粗が見える人と、立派に見える人の向上心の違い|
|C3|08|寺田寅彦「天災と国防」|<https://www.aozora.gr.jp/cards/000042/card2509.html>|7|文明が進むに従って人間は次第に自然を征服しようとする野心を生じた。|282|文明が進むほど天災の被害が大きくなる理由|
|C4|22|寺田寅彦「地震雑感」|<https://www.aozora.gr.jp/cards/000042/card43077.html>|13|震源の所在を知りたがる世人は、おそらく自分の宅に侵入した盗人を捕えたがると同様な|240|大地震のあとに人々が震源の場所を知りたがることへの意見|
|C5|13|寺田寅彦「津浪と人間」|<https://www.aozora.gr.jp/cards/000042/card4668.html>|12|災害記念碑を立てて永久的警告を残してはどうかという説もあるであろう。|230|津波の記念碑を建てても警告として残りにくい理由|
|C6|33|中谷宇吉郎「雪を作る話」|<https://www.aozora.gr.jp/cards/001569/card53210.html>|7|四年目の冬は、前年の実験ですっかり元気を取戻して、同じような実験を進めて行ったの|259|人工雪の実験で、四年目に「室全体を冷やせばよい」と気づいた話|
|C7|37|中谷宇吉郎「線香の火」|<https://www.aozora.gr.jp/cards/001569/card53222.html>|4|科学、たとえば物理学のような学問をやっても、皆が研究者になる必要はない。|223|科学を学んだ者の本筋は研究者になることだ、という意見|
|C8|28|中谷宇吉郎「科学と文化」|<https://www.aozora.gr.jp/cards/001569/card53232.html>|7|第三の方法は一番良い方法であるが、現在の我国では行われない方法である。|212|科学を普及させる方法のうち、一流の学者に一般向けの本を書いてもらう案|

## 企業の技術ブログ（です・ます体）

字数は改行と空白を除いた数。

|組|ページの番号|サイト|記事|公開日|書き出し|字数|ページに出したお題|
|---|---|---|---|---|---|---|---|
|D1|32|freee Developers Hub|[freee の API では BigDecimal をどう扱うべきなのか？](https://developers.freee.co.jp/entry/freee-api-bigdecimal)|2021-12-25|サーバサイドでは丸め誤差を防ぐ必要がある|215|API で小数を BigDecimal から float に変えて返す案を最初は考えた経緯|
|D2|24|freee Developers Hub|[Argo CD & Rollouts を使って freee会計に canary release を導入しました!!](https://developers.freee.co.jp/entry/introduced-canary-release-with-argo-cd-and-rollouts)|2021-12-20|Argo CD の GUI から Rol|236|Argo Rollouts の canary の promote・abort を一括で操作したかった理由|
|D3|36|freee Developers Hub|[freee Product Securityのこれまでとこれから](https://developers.freee.co.jp/entry/product-security)|2021-12-08|アラートは、正規表現でマッチしたrequ|279|セキュリティのアラートの限界と、人の気づきを拾う仕組み|
|D4|31|freee Developers Hub|[freee Product Securityのこれまでとこれから](https://developers.freee.co.jp/entry/product-security)|2021-12-08|PSIRTとはいっても、producti|200|プロダクトセキュリティのチームの仲間を採用で集めた話|
|D5|25|SmartHR Tech Blog|[【SmartHRのQA連載：第4弾】E2E自動テストコードは怖くない〜プログラミング未経験者の挑戦と結果報告〜](https://tech.smarthr.jp/entry/2021/11/19/120232)|2021-11-19|分析レポートのQA担当になったことがきっ|270|QA 担当になって E2E 自動テストを書き始めたきっかけ|
|D6|20|SmartHR Tech Blog|[【SmartHRのQA連載：第3弾】ATDD導入と選択](https://tech.smarthr.jp/entry/2021/11/09/183120)|2021-11-09|技術面とプロセス面で考えたんです。技術面|195|ATDD を始めるとき、テストの範囲と導入の進め方をどう決めたか|
|D7|29|SmartHR Tech Blog|[SmartHR UI のリリース作業を GitHub Actions で自動化した話](https://tech.smarthr.jp/entry/2021/09/17/170237)|2021-09-17|リリースノートにはこのリリースに含まれる|210|リリースノートに今回のリリース分の変更履歴だけを載せる方法|
|D8|26|クックパッド開発者ブログ|[Redshiftのデータをサービス改善に役立てるデータ転送システム Queuery](https://techlife.cookpad.com/entry/2021/12/03/093000)|2021-12-03|さらに通常の（PostgreSQLプロト|214|Redshift に通常の方法で接続するときの問題|
|D9|21|クックパッド開発者ブログ|[Redshiftのデータをサービス改善に役立てるデータ転送システム Queuery](https://techlife.cookpad.com/entry/2021/12/03/093000)|2021-12-03|このままでは社員の誰かが他チームのQue|198|データ転送システム Queuery のアカウントの権限を分ける必要があった理由|
|D10|40|SmartHR Tech Blog|[SmartHR とフルリモートワークと、時々、オフィス](https://tech.smarthr.jp/entry/2021/07/05/120106)|2021-07-05|きちんと証明するのは難しいのですが、前述|226|フルリモートでもうまくいっているのは、出社していた時代の信頼のおかげだという実感|
|D11|38|ZOZO TECH BLOG|[ZOZOTOWN カート決済機能リプレイス Phase1 〜 キャパシティコントロールの実現](https://techblog.zozo.com/entry/zozotown-cart-and-payment-system-replacement-phase1)|2021-12-06|ZOZOTOWNでは、福袋のように限定で|195|カート決済のリプレイスで「過熱商品」にも対応した理由|
|D12|39|ZOZO TECH BLOG|[INFORMATION_SCHEMAを用いたBigQueryのストレージ無駄遣い調査](https://techblog.zozo.com/entry/investigating-waste-of-bq-storage)|2021-11-24|現在のZOZOのデータ基盤は約100のG|295|大規模な BigQuery 基盤で、ストレージ費用の無駄を見つけて減らした方法|
|D13|15|ZOZO TECH BLOG|[Vertex AIで作るBizDevメンバー向けモデリング環境](https://techblog.zozo.com/entry/vertex-ai-for-bizdev-member)|2021-11-12|いくらAutoML Tablesがノーコ|335|AutoML Tables に入れるデータを作る SQL が施策ごとに書き換えられて傷んでいく問題|
|D14|05|ZOZO TECH BLOG|[Vertex AIで作るBizDevメンバー向けモデリング環境](https://techblog.zozo.com/entry/vertex-ai-for-bizdev-member)|2021-11-12|しかし、AutoML Tablesではこ|295|負例をサンプリングしたモデルで、AutoML Tables の AUC が評価に使いにくい理由|
|D15|09|ZOZO TECH BLOG|[AWSで構築するSelenium自動テスト環境とその運用](https://techblog.zozo.com/entry/aws-selenium-test-automation)|2021-10-21|検討の結果、AWSを選定しました。その理|226|自動テストの環境の移行先に GCP でなく AWS を選んだ理由|
|D16|30|ZOZO TECH BLOG|[AWSで構築するSelenium自動テスト環境とその運用](https://techblog.zozo.com/entry/aws-selenium-test-automation)|2021-10-21|移行先のAurora MySQLはサーバ|213|自動テストの結果を保存する DB に Aurora Serverless を選んだ理由|
|D17|01|ZOZO TECH BLOG|[「その課題解決はユーザー体験向上に寄与する？」ボトムアップからの改善提案の工夫](https://techblog.zozo.com/entry/zozotown-ios-improvement-method)|2021-10-19|大きなインパクトを与える新規案件の開発だ|302|iOS チームが小さな改善を自分たちで提案している理由|
|D18|18|クックパッド開発者ブログ|[RecBole を用いてクックパッドマートのデータに対する50以上のレコメンドモデルの実験をしてみた](https://techlife.cookpad.com/entry/2021/11/04/090000)|2021-11-04|この論文が示したように、レコメンドの研究|218|レコメンドの研究で手法どうしを公平に比べにくい現状|
|D19|12|クックパッド開発者ブログ|[RecBole を用いてクックパッドマートのデータに対する50以上のレコメンドモデルの実験をしてみた](https://techlife.cookpad.com/entry/2021/11/04/090000)|2021-11-04|レコメンドにおいて、そのユーザが過去アク|221|食材の EC でのレコメンドで、過去に買った商品をどう出すかが大事な理由|
|D20|06|KAYAC Engineers' Blog|[EmacsとVisual Studio Codeの使い分け](https://techblog.kayac.com/emacs-with-vscode)|2021-12-19|例外として、凝ったテキスト編集を行いたい|206|普段は VS Code でも、凝ったテキスト編集のときだけ Emacs を使う理由|
|D21|02|KAYAC Engineers' Blog|[2021年サーバーサイドのエンジニアが使ってよかったもの10選](https://techblog.kayac.com/2021/12/07/120000)|2021-12-07|今年、PCのリプレイスでM1 MBPが支|292|M1 Mac で一部の Docker イメージが動かない問題と、マルチアーキテクチャのビルド|
|D22|27|エムスリーテックブログ|[エムスリーの IaC 3年史（と、インフラのこれから）](https://www.m3tech.blog/entry/m3infra-3-years-history)|2021-12-14|この時期の IaC における課題感として|275|ansible で IaC をしていた時期の課題と、当時の体制との相性|
|D23|04|エムスリーテックブログ|[エムスリーの IaC 3年史（と、インフラのこれから）](https://www.m3tech.blog/entry/m3infra-3-years-history)|2021-12-14|プライベートネットワークの境界を維持した|236|オンプレとクラウドをつないだことで、クラウド移行の手順が定まった話|
|D24|35|Retty Tech Blog|[mabl導入によるQAプロセスの意識改革](https://engineer.retty.me/entry/2021/12/18/110000)|2021-12-18|導入当初はテスト項目を充実させて次々とm|209|E2E テストツール mabl に何を任せ、何を人手に残すかを決め直した話|
|D25|14|Retty Tech Blog|[mabl導入によるQAプロセスの意識改革](https://engineer.retty.me/entry/2021/12/18/110000)|2021-12-18|「重要なカスタマージャーニーに絞っている|269|mabl のテストの失敗を環境のせいだと疑って、本物のバグを見逃しかけた話|
|D26|07|Hatena Developer Blog|[はてなの技術組織2021](https://developer.hatenastaff.com/entry/2021/12/tech-group-snapshot-2021)|2021-12-25|まずはプロダクトの運用をチームで行えるよ|224|プロダクトのチームに運用を任せ、技術選択もチームに委ねた方針|
|D27|16|Hatena Developer Blog|[はてなの技術組織2021](https://developer.hatenastaff.com/entry/2021/12/tech-group-snapshot-2021)|2021-12-25|そうして、近年では当初想定していたオーナ|230|チームに任せた結果、全体では非効率になったので標準化を進める話|
|D28|10|クックパッド開発者ブログ|[マイクロマネジメントは悪か？よりよい組織をつくるためのマネジメント形態についての考察](https://techlife.cookpad.com/entry/2021/07/26/160000)|2021-07-26|一方で、マネージャーの認知能力が組織の認|218|マイクロマネジメントで組織の判断の質と速さが頭打ちになる理由|
|D29|03|クックパッド開発者ブログ|[マイクロマネジメントは悪か？よりよい組織をつくるためのマネジメント形態についての考察](https://techlife.cookpad.com/entry/2021/07/26/160000)|2021-07-26|後者については、主に組織の進む "速度"|300|マクロマネジメントが速さで勝つには、メンバーの実行力が要るという条件|
|D30|23|Hatena Developer Blog|[画像の表示で画面がズレないよう変更したことで、はてなブログの何が改善されたのか](https://developer.hatenastaff.com/entry/2021/08/05/101010)|2021-08-05|変更前のimgタグでは、画像の縦横長が指|190|img タグに縦横の大きさが無いと、画像の表示で画面がずれる仕組み|
|D31|17|エムスリーテックブログ|[Goによる動的なJSON生成パターンの比較検討~Elasticsearch Query生成機構を求めて~](https://www.m3tech.blog/entry/go-json-es)|2021-12-08|一方でデメリットは、生成するJSONを大|192|Go で JSON を構造体から生成する方法の欠点|
|D32|19|freee Developers Hub|[スクラム採用をチームに取り入れてみた話](https://developers.freee.co.jp/entry/scrum-recruiting)|2021-12-21|申告チームでもなかなか採用が進まずに苦し|247|チームでの採用活動が、日々の業務に押されて進まなかった状況|

## AI の書き手に渡した指示

書き手は general-purpose のサブエージェント 4 体（C1〜C8、D1〜D11、D12〜D22、D23〜D32）。お題は `topics.json`（スクラッチパッド。人の文を含まない）に、お題ごとの `facts`（人の文の文ごとの中身を言い換えて並べたもの）、目標の字数 `n`、想定のブログ名を書き、書き手には担当の key だけを読ませた。指示の共通部分は Step 2 と同じで、違いは Skill ツールで読み込むスキルを `human-japanese` に変え、その手順（natural-japanese の lint.py と lint_extra.py を流すこと）に従わせた点だけ。サブエージェントには `~/.claude/CLAUDE.md` の「日本語の文体」（Step 4 で直したもの）も読み込まれている。

前後の文脈に頼る段落（C8、D1、D8、D9、D10、D14、D18、D20〜D23、D26〜D29、D31、D32）は、`facts` の先頭の括弧に文脈を書いた。D6 はインタビュー記事の回答なので、話し言葉寄りでよいと書いた。

## 書き手の報告と、仕上がりの検査

- lint.py と lint_extra.py で最後まで残った検出は 2 件。C6 の low_burstiness（-0.319、閾値 -0.3）と D21 の low_sentence_variance（CV 0.222）で、どちらも書き手が「リズムを整えるためだけに文を変えない」という human-japanese の規則に従って残したと報告した。calques.py の候補（「流す」「落ちる」「目を通す」など）は、分野の普通の言い方として残した
- 字数は 39 本が目標の ±15% に入った。D14 は空白を除いて 250 字で、目標 295 字の下限（251 字）に 1 字足りない。半角空白を含めると 256 字で、書き手は空白込みで数えていた。中身は変えずにそのまま使った
- AI の文 11 本（D12、D13、D17、D23〜D29、D32）は空行で 2 段落に分かれている。人の文に空行の入った段落は無い。Step 2 でも AI の文 10 本に空行があり、そのまま出したので、比べられるよう今回もそのままにした

## 結果を読むときに割り引くこと

- C1〜C8 の人の文は昭和の随筆で、表記と言い回しで時代が分かる（Step 2 と同じ）。C と D は分けて集計する
- D31 の人の文には誤字が 1 か所ある（「Elasticsearchn」）。ページの本文は変えていない
- 2 段落を取った作品・記事が 10 ある（C1・C2、D3・D4、D8・D9、D13・D14、D15・D16、D18・D19、D22・D23、D24・D25、D26・D27、D28・D29）。並び順は乱数で決めたので隣り合うとは限らないが、回答者が文体の似た 2 段落を同じ書き手と見抜けば、片方の手がかりがもう片方に効く
- ページの並び順は、40 個の key を `random.Random(20261212)` で並べ替えて決めた。A／B の配置は `build_page.py` に seed 20261212 を渡して決めた（AI が A の組が 22、B の組が 18）
