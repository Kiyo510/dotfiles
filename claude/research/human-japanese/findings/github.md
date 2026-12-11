# GitHub 系統の調査: natural-japanese に足りないのは「返信・報告の組み立て」と「記号・定型の小さな癖」、それに直しすぎの歯止め

調べた日: 2026-12-11。主張には C 番号を振り、出典の URL と確度のラベルを付けた。【確認済み】は出典の本文を自分で読んだもの、【推論】は何から導いたかを添えたもの。natural-japanese(以下 NJ)の SKILL.md と lint.py に既にある規則と重なるものには「NJ と重なる」と書いた。NJ のローカルの写しは `/Users/kiyofumi.sano/.claude/plugins/marketplaces/natural-japanese/`(コミット 840bd40、[PR #36](https://github.com/coji/natural-japanese/pull/36) のマージ後)で、GitHub の main と同じ版である。

結論を先に書く。

- NJ は語・言い回し・構成の多くを既に押さえている。足りないのは、仕事の返信(Slack・PR レビューの返答)で文脈を一から組み立て直す癖、文書が自分自身や作業の経緯を語る癖、述語＋コロンでの列挙の導入・ダッシュ・普通の語を「」で囲む書き方といった記号の癖、自問自答・許可の形(「〜しても構いません」)・願望で締める結び、の 4 群である(§2)
- 英語圏・中国語圏の humanizer は、どれも「直しすぎると、それが新しい指紋になる」と警告している。NJ のブラインド評価も同じ結果を出している。human-japanese には、規則を足すのと同じ重さで「足してはいけない人間らしさ」の禁止を入れる必要がある(§4)
- AI 時代に増えた語(効く・土台・境界・入口・落とし穴・正本など)は、語の表だけでは直せない。人の文章にも出るうえ、LLM に自然さを判定させても見分けられず、言い換えると硬い漢語になって悪化することがある(§3 の C24〜C27)

## 1. natural-japanese の issue と PR: 作者は「効果を測れない規則は入れない」方針で、多くの候補を退けている

issue は 3 件、PR は 34 件(open・closed すべて)を `gh api` で読んだ。ユーザーから「まだ AI っぽい」という報告の issue は 1 件もない。報告は、SKILL.md が大きすぎること([#37](https://github.com/coji/natural-japanese/issues/37))と、lint.py のパスの誤り([#10](https://github.com/coji/natural-japanese/issues/10))の 2 件だった。「まだ AI っぽい」点は、作者自身が PR の中で評価して直している。

### 作者が見つけて直した「まだ AI っぽい」点

- C1【確認済み】Opus が書いた技術系の相談資料に、英語の概念を短い日本語 1 語に置いた語が混ざる(公開エンドポイントを「入口」、リクエストを「要求」、「失効が効く」「夜間の処理が拾う」)。原因は、書いたモデルが自分の意図で読み返すので気づけないことだと作者は書いている。対策として `calques.py` を足した。出典: [PR #17](https://github.com/coji/natural-japanese/pull/17)、[PR #19](https://github.com/coji/natural-japanese/pull/19)。NJ と重なる
- C2【確認済み】素材の作業用の名前(ブランチ名、実験の条件名)をそのまま出すことと、文書の中で「以下『高』」のような呼び名を作って読み手に覚えさせることを、原則 4 に足した。確信の高い指摘が 4 件から 0 件に減った。出典: [PR #19](https://github.com/coji/natural-japanese/pull/19)。NJ と重なる
- C3【確認済み】Opus 5.5 は括弧の中に文や列挙を詰め込む。人の文書でも 1 割前後に 1 件は出る(web 10.8%、青空文庫 16.7%)のに対し、Opus の仕事の文書では 22〜44% に出るので、AI らしさの検出ではなく読みやすさの検査(`sentence_in_paren`)として足した。出典: [PR #30](https://github.com/coji/natural-japanese/pull/30)。NJ と重なる
  - 悪い例:「移行の手順書は書きました(#512。まだレビューを受けていません)」→ 良い例:「移行の手順書は #512 に書きました。まだレビューを受けていません」([SKILL.md §3](https://github.com/coji/natural-japanese/blob/main/skills/natural-japanese/SKILL.md))
- C4【確認済み】スキルを読み込んだモデルはスキルの文体をまねる。スキル本文が「確かめる」を多用していたため、報告文に「事実の確かめ」「知らせが来る」のような和語の名詞化が出た。対策として `wago_nominalization` を lint に足し、スキル自身の文面も直した。出典: [PR #28](https://github.com/coji/natural-japanese/pull/28)、[PR #33](https://github.com/coji/natural-japanese/pull/33)。NJ と重なる
  - human-japanese への含意【推論】: スキル本文そのものが手本として読まれるので、スキル本文を対象の文体(仕事の日本語)で書く必要がある。PR #28 の観察から導いた
- C5【確認済み】ユーザーへの報告や返答の文は lint にかけないので、そこにだけ癖が残りやすい。v1.6.5 で、報告文にも §3 の見つけ方を当てると書き足した。出典: [PR #33](https://github.com/coji/natural-japanese/pull/33)、[SKILL.md §6](https://github.com/coji/natural-japanese/blob/main/skills/natural-japanese/SKILL.md)。NJ と重なる
  - human-japanese への含意【推論】: 本命の対象である Slack・PR の返信は、まさに「lint にかけない報告文」に当たる。C5 から導いた

### 提案されて退けられた規則と、その理由

| 候補 | 結果と理由 | 出典 | 確度 |
|---|---|---|---|
| C6 見出しの長さがそろいすぎていることを lint で検出 | 実装後に revert。人の技術記事と AI の記事で変動係数は分かれる(0.63 対 0.43)が、検出率は 32% 止まり。「はじめに」「まとめ」のような定型見出しは人と AI で差がなく、体言止めの見出しはむしろ人のほうが多い | [PR #1](https://github.com/coji/natural-japanese/pull/1) | 【確認済み】 |
| C7 文長(100 字超え率)・読点密度・漢字比率・カタカナ比率を AI らしさの指標にする | NO-GO。人の良文と AI を分けられない(文長の AI 検出率 1.0%)。受身比率・「〜が、〜が」の連鎖・こそあど密度は一度 GO が出たが、品質の高い人の文書で再検証して撤回 | [readability-sweep.md](https://github.com/coji/natural-japanese/blob/main/corpus/reports/readability-sweep.md)、[PR #5](https://github.com/coji/natural-japanese/pull/5) | 【確認済み】 |
| C8 「することができる」を AI らしさの印にする | 外した。生成 AI 以前の人の文書(Qiita 2022・llm-jp)のほうが多く使っていた。読みやすさの冗長さとしてだけ扱う | [PR #14](https://github.com/coji/natural-japanese/pull/14)、[lint.py の TRANSLATIONESE_PATTERNS の注記](https://github.com/coji/natural-japanese/blob/main/skills/natural-japanese/scripts/lint.py) | 【確認済み】 |
| C9 禁止語「最後に」「まさに」 | 削除。コーパスで人のほうが多かった(「最後に」は人 48 回・AI 2 回、「まさに」は人 24 回・AI 0 回) | [lint.py の FORBIDDEN_PHRASES の注記](https://github.com/coji/natural-japanese/blob/main/skills/natural-japanese/scripts/lint.py) | 【確認済み】 |
| C10 別のコンテキストの読み手役に本文を読ませ、通じない語を挙げさせる | 一度入れて外した。書く時間が約 2 倍になり、外しても指摘はほぼ増えなかった。読み手役に「分かりにくい語をすべて」と広く聞くと、問題のない版でも 30 行で 57〜70 件を挙げた | [PR #17](https://github.com/coji/natural-japanese/pull/17)、[PR #19](https://github.com/coji/natural-japanese/pull/19) | 【確認済み】 |
| C11 主語と対象の抜け・要らない断り書き・1 か所の指摘から同じ根を探す | 入れていない。いまのスキルで書いた文書では確信の高い指摘が出なかった。判断の基準は測る前に決めた | [PR #19](https://github.com/coji/natural-japanese/pull/19) | 【確認済み】 |
| C12 6 軸ルーブリックで採点し、合格まで自律ループを回す(v1.5.0) | v1.6.0 で作り直し、いまの references に `eval-rubric.md` はない。v1.6.0 は「書く力は最新モデルに任せ、苦手なところだけを直す」方針 | [PR #7](https://github.com/coji/natural-japanese/pull/7)、[PR #15](https://github.com/coji/natural-japanese/pull/15) | 【確認済み】(ファイルがないことは `ls references` で確認) |
| C13 生成 AI 時代の言い回しを 2 つの BERT で見つける | スキル本体では使わないと判断し、別リポジトリ([coji/ja-ai-style-corpus](https://github.com/coji/ja-ai-style-corpus))に分けた | [PR #12](https://github.com/coji/natural-japanese/pull/12) | 【確認済み】 |
| C14 構成の直し(全見出しを結論にするなど)を一律に当てる | 理由があるときだけに絞った。ブラインド評価で、全見出しを結論に書き換えた改稿は読み手にとっての価値では元に勝ったが、人が書いたように見えるかでは負けた | [SKILL.md §3「理由があるときだけ直すもの」](https://github.com/coji/natural-japanese/blob/main/skills/natural-japanese/SKILL.md) | 【確認済み】 |
| C15 読み手の理解確認と、コミットメッセージ・コードコメント・PR コメントの書き分けを足す(外部の寄稿) | 寄稿者自身が閉じた。作者のコメントはなく、理由は分からない | [PR #35](https://github.com/coji/natural-japanese/pull/35) | 【確認済み】(閉じたのが寄稿者であることは events で確認) |

- C16【推論】C6〜C14 から、human-japanese の規則は「人の文書にも同じくらい出る特徴」を AI の印として扱わないこと、追加するたびに人の文書での誤検出と直しすぎを測ることが要る。NJ の作者が退けた理由の大半が、この 2 点だったことから導いた
- C17【確認済み】[#37](https://github.com/coji/natural-japanese/issues/37) は、SKILL.md が約 53KB あり呼び出しのたびに全文が読み込まれるので、細目を references に分けたいという相談。同時に、分けた細目を読まずに進めて仕上がりが落ちる恐れも書いている。human-japanese を NJ と併用するなら、読み込む量の設計が要る【推論】(#37 の指摘から)

## 2. natural-japanese に足りない候補(本命)

NJ の SKILL.md・lint.py・calques.py の規則と突き合わせ、NJ に対応する規則が見当たらなかったものを並べる。仕事の文章(Slack・PR・Jira・Confluence・報告書)で効くものを先に置いた。

### 2-1. 返信で、相手が知っている文脈を組み立て直す

- C18【確認済み】AI は文脈を共有しない読み手を想定して書くので、スレッドの返信でも問題の言い直し・診断の経緯・証拠を並べてから結論に着く。返信では、結論を先に書き、相手が賛成するかを変えうる理由(たいてい相手が知らない事実 1 つと、行動に要るリンク)だけを残す。診断と証拠はチケットや後の文書に回す。各文は単独では問題がないので、文単位の推敲では残る。出典: [blader/humanizer SKILL.md §26 "Re-explaining what the reader knows"](https://github.com/blader/humanizer/blob/main/SKILL.md)
  - 悪い例【推論】(blader の英語の例を日本語の PR レビューの返信に置き換えた): 「ご指摘のとおり、これは回避策で根本対応ではありません。本来は MergeService で…を直すべきで、監査ログから…で修正できます。QA で確認したところ 123 件中 6 件でした。MergeService は共通部品なので…」
  - 良い例: 「回避策だという点は同意です。この PR はこのアカウントに限った修正にして、MergeService の修正と既存データの補正は別チケットにします。MergeService は全アカウント共通なので、ここで直すと全アカウントの統合の流れを確かめる必要があるためです」
- C19【確認済み】返信の冒頭で、相手の質問を言い直してから答える(「〜についてのご質問ですね」)、相手の仕事を褒めながら要約し直してから本題に入る(recap-flattery)のは、情報を増やさない。ただし「火曜のご質問の件:請求書は 3 日に送りました」のように、どの質問への答えかを示すだけのものは残す。出典: [avoid-ai-writing references/patterns.md "Acknowledgment loops" "Recap-flattery opener"](https://github.com/conorbronsdon/avoid-ai-writing/blob/main/references/patterns.md)
  - 日本語の例【推論】(同じ型を日本語の PR 返信に当てた): 悪い例「ご丁寧なレビューありがとうございます。ご指摘いただいた N+1 の件と命名の件、どちらも的確なご指摘だと思います。」→ 良い例「N+1 は abc123 で直しました。命名は別 PR にします」
- C20【確認済み】返信を最後の行で答えるのは AI の典型の形で、blader は "the answer itself sitting in the last line" を見張る対象に挙げている。出典: [blader/humanizer §26](https://github.com/blader/humanizer/blob/main/SKILL.md)。NJ の原則 1(結論を先に)と一部重なるが、NJ は文書を想定しており、返信の「相手が既に持っている文脈を削る」は書いていない【確認済み】([SKILL.md §2](https://github.com/coji/natural-japanese/blob/main/skills/natural-japanese/SKILL.md))
- C21【確認済み】生成 AI 以後の Qiita 記事は、地の文の文字数が 976 字から 1,914 字に約 2 倍になった(2019〜2022 年平均と 2026 年の比較)。ただし筆者は、AI が書いた文章の増加と人の書き方の変化を区別できていないと断っている。出典: [逆瀬川「生成AI以前と以後でエンジニアの文章はどう変わったのか」](https://nyosegawa.com/posts/qiita-writing-before-after-ai/)
  - 【推論】C18 と C21 から、「長さ」そのものが AI らしさの手がかりになりうる。仕事の返信では、元の文章の半分で言えないかを確かめる規則が候補になる

### 2-2. 文書が自分自身や作業の経緯を語る

- C22【確認済み】AI は主題ではなく文書そのものを語る。何を置き換えたか(「以前の方式を置き換えるために追加した」)、どう作ったか(「各社の公開価格から作成し、確認できなかったものはその旨を記載している」)、読み手に見えている並びの説明(「下の表で比較する」)。変更の記録・リリースノート・移行ガイド以外では、いまの状態を書く。読み手がたどれる出典の記載と、読み手の行動を変える注意は残す。出典: [blader/humanizer §25](https://github.com/blader/humanizer/blob/main/SKILL.md)、[avoid-ai-writing "Diff-anchored writing"](https://github.com/conorbronsdon/avoid-ai-writing/blob/main/references/patterns.md)
  - 悪い例【推論】(blader の例を日本語に移した): 「価格は各ベンダーの公開情報をもとに整理しました。確認できなかったものは推測せず、その旨を記載しています。」→ 良い例「価格は各社の公開価格。2 社は公開していないので、問い合わせが要る」
  - コードコメントへの含意【推論】: 「〜を修正するため、〜に変更した」のような変更の経緯をコメントに書く癖も同じ型である。avoid-ai-writing の Diff-anchored writing がコメントとドキュメントを対象にしていることから
- C23【確認済み】調べた内容の限界を語ったうえで、もっともらしい推測で埋める(「公開情報は限られているが、1990 年代に設立されたとみられる」)。Wikipedia の編集者は、出典の入手性や使い方についての断り書きを、いまもっとも多い兆候の一つに挙げている。出典: [Wikipedia: Signs of AI writing "Hedging disclaimers about source availability"](https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing)、[blader/humanizer §23](https://github.com/blader/humanizer/blob/main/SKILL.md)。NJ の「推測で埋めない」(冒頭の規則・原則 5)と一部重なる。NJ は推測を禁じているが、「断り書きを語る文そのもの」を削る規則はない【確認済み】

### 2-3. 記号の癖

- C28【確認済み】述語のあとにコロンを置いて箇条書きへつなぐ形(「手順は以下の通りです：」「実行します:」)は英語の組み方で、日本語では述語で文が閉じているのでコロンが余る。「使い方:」のような名詞のラベルは自然。noslop は人の文書 440 本と生成文書 390 本で測り、手掛かりの強さを「強い(人の文書にほとんど出ない)」としている。出典: [noslop docs/rules.md P20](https://github.com/owayo/noslop/blob/main/docs/rules.md)、[textlint-rule-preset-ai-writing no-ai-colon-continuation](https://github.com/textlint-ja/textlint-rule-preset-ai-writing)
  - 悪い例:「申請に必要な書類は以下の通りです：」→ 良い例:「申請には次の書類が要る。」(noslop の例)
  - NJ に対応する規則はない【確認済み】(lint.py にコロンを見る検出器は `**ラベル**:` の BOLD_LABEL_RE だけ)
- C29【確認済み】ダッシュ(——、―)は Qiita で 1,000 字あたり 0.04 から 0.43 に増えた。出典: [逆瀬川の記事](https://nyosegawa.com/posts/qiita-writing-before-after-ai/)。日本語の humanizer も、全角ダッシュをコロン・改行・読点に置き換えるよう書いている。出典: [stop-ai-slop-jp SKILL.md ルール 14](https://github.com/iKora128/stop-ai-slop-jp/blob/main/SKILL.md)、[kubosho sentence-connection](https://github.com/kubosho/textlint-rule-preset-ja-no-ai-slop)。NJ の lint に検出器はない【確認済み】(v1.5.0 で translationese.md に足された「ダッシュ挿入句」は、v1.6.0 の references 整理で references ごとなくなった)
  - 注意【確認済み】: Wikipedia は、新しいモデルの一部がダッシュを避けるよう調整され、句点と読点以外の記号を一切使わないこと自体が兆候になりつつあると書いている。出典: [Wikipedia: Signs of AI writing "Em dashes"](https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing)
- C30【確認済み】固有名詞と直接の引用以外で、形容詞や心情・普通の語を「」で囲む(「軽い」「動けばヨシ」)。出典: [stop-ai-slop-jp ルール 13](https://github.com/iKora128/stop-ai-slop-jp/blob/main/SKILL.md)。NJ に対応する規則はない【確認済み】
  - 【推論】仕事の文章では、作った呼び名を「」で囲んで導入する癖(C2 の「以下『高』」)と根が同じ。NJ の PR #19 と stop-ai-slop-jp の規則を合わせて導いた
- C31【確認済み】中黒で 3 項目を並べる(A・B・C)のを「と」「や」でつなぐ。出典: [stop-ai-slop-jp ルール 14](https://github.com/iKora128/stop-ai-slop-jp/blob/main/SKILL.md)。NJ にない。ただし meiseki は逆に、文を分けて重ねた並列の事実を「本番・ステージング・開発のどの環境でも」と中黒でまとめる直しを勧めている([meiseki patterns.md H3](https://github.com/bamboo-nova/meiseki/blob/main/.agents/skills/meiseki/references/patterns.md))。両者は食い違うので、中黒そのものではなく「評価語の三項並列」(C36)に絞るのがよい【推論】(2 つの出典の食い違いから)

### 2-4. 文の型の小さな癖

- C32【確認済み】読み手が抱いてもいない問いを立て、直後に「それは」「答えは」「実は」で自分で答える。noslop は手掛かりを「弱い」(人にも同じくらい出る)とし、節ごとに繰り返すと答えの前に毎回もったいぶった間が挟まると書いている。出典: [noslop R11 SELF_ANSWER](https://github.com/owayo/noslop/blob/main/docs/rules.md)、[blader/humanizer §4 "Is it worth the price? Honestly?"](https://github.com/blader/humanizer/blob/main/SKILL.md)。NJ にない
- C33【確認済み】勧めや手順を許可の形で書く(「追記しても構いません」)と、何をすればよいかが曖昧になる。選択の余地を示すときや、本当に許可を伝えるときは残す。出典: [noslop P28 PERMISSIVE_ACTION](https://github.com/owayo/noslop/blob/main/docs/rules.md)。NJ にない
- C34【確認済み】「参考になれば幸いです」「お役に立てれば」で締める、「まずは〜を始めてみてください」と実践を促して締める、「課題は残るが、今後の発展が期待される」と課題から期待へ流して締める。noslop はそれぞれ弱い・中程度・中程度の手掛かりとしている。出典: [noslop P27・R19・R15](https://github.com/owayo/noslop/blob/main/docs/rules.md)、[blader/humanizer §13・§22](https://github.com/blader/humanizer/blob/main/SKILL.md)。NJ の原則 12(結びで要約を繰り返さない)と禁止語「いかがでしたか」と一部重なる
- C35【確認済み】出典を主語にして、内容ではなく出典の態度を語る(「本書は、確認を省くと入力の誤りを見逃すと強調しています」)。内容をそのまま書けるかを確かめる。出典: [noslop P25 SOURCE_STANCE](https://github.com/owayo/noslop/blob/main/docs/rules.md)。NJ にない
  - 【推論】調査報告で「公式ドキュメントは〜と明記しています」「PR の説明は〜と述べています」が続く形に当たる。P25 の対象(本・記事・資料・ドキュメント)から導いた
- C36【確認済み】評価語・抽象語をちょうど 3 つ並べる(「迅速・柔軟・効率的」)形が複数の文に繰り返し出る、名詞句を 3 つ以上並べて句点で終える文が繰り返し出る。noslop はそれぞれ中程度・強いとしている。出典: [noslop R16・R18](https://github.com/owayo/noslop/blob/main/docs/rules.md)。三つ並べる癖は英語圏でも中心の兆候。出典: [Wikipedia "Rule of three"](https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing)、[blader/humanizer §6](https://github.com/blader/humanizer/blob/main/SKILL.md)。NJ は既存の文書を直すときに「元にない数の枠組み(理由は 3 つある)を足さない」とは書いているが、書くときに三つ並べる癖そのものを見る規則はない【確認済み】
  - 直し方の注意【確認済み】: 本当に 3 つあるもの(障害の振り返りで挙がった 3 件の故障など)を、三つ並べを崩すために削らない。出典: [qu-ai-wei pattern-catalog.md「三连」](https://github.com/LifelongLazyLearner/qu-ai-wei/blob/main/references/pattern-catalog.md)
- C37【確認済み】見出しの直後に、見出しを言い直すだけの一文段落を置く(「## 性能」の直後に「速度は重要だ。」)。出典: [blader/humanizer §24](https://github.com/blader/humanizer/blob/main/SKILL.md)。NJ にない
- C38【確認済み】説明や例のあとに、それが何を示したかを名指しする一行で締める(「これが本当の利点だ」)、同じ締めの一行を節ごとに置く、短い断片を連ねる。新しい事実を足す一文は残す。出典: [blader/humanizer §2](https://github.com/blader/humanizer/blob/main/SKILL.md)、[noslop R21 REPEATED_SHORT_SLOGAN](https://github.com/owayo/noslop/blob/main/docs/rules.md)。NJ の演出の言葉(§3)と一部重なる。NJ は「元にない決め台詞を足す」直し方を誤りの例に挙げているが、書くときの段落の締めを見る規則はない【確認済み】
- C39【確認済み】依頼を条件節に置き、主節で自分の行動を約束する(「設定ファイルを送ってもらえれば、こちらで CI の設定に反映します」)。「送ってほしいです」と依頼として書く。出典: [kubosho request-in-condition](https://github.com/kubosho/textlint-rule-preset-ja-no-ai-slop)。NJ にない
  - 【推論】Slack の依頼で頻出しうる。何を誰に頼んでいるかが主節に出ないため。kubosho の検出例から導いた
- C40【確認済み】プログラムの動作に「無言で」「黙って」「静かに」を付ける(「コマンドは無言で終了します」)と、終了コード・出力先といった動作の中身が書かれない。出典: [kubosho unspecified-behavior](https://github.com/kubosho/textlint-rule-preset-ja-no-ai-slop)、[p1ass 検出する単語「黙って」「静かに」「無言」](https://github.com/p1ass/textlint-rule-preset-ai-words-ja)。英語の "silently fails" の逐語訳なので、NJ §3 の 4(英語の逐語訳)と重なるが、calques.py の語の一覧には入っていない【確認済み】
- C41【確認済み】ソフトウェア開発の説明に別分野の用語を流用する(「正本」「越権」「未決」「憲法」「布告」、単体の「語」)。出典: [kubosho foreign-field-term](https://github.com/kubosho/textlint-rule-preset-ja-no-ai-slop)。NJ の原則 4(読み手の分野の呼び名にそろえる)と重なる
- C42【確認済み】抽象的な名詞に体の動きの動詞を当てる(「論点が立ち上がる」「限定が落ちる」)。出典: [kubosho physical-verb-for-abstract](https://github.com/kubosho/textlint-rule-preset-ja-no-ai-slop)。NJ §3 の 1・5 と calques.py と重なる
- C43【確認済み】名詞を助詞なしでつなぐ(「所有者不一致では 404 を返す」「検証の未実施を理由に」)。「所有者が一致しない場合は」と書く。出典: [kubosho nominalized-kango](https://github.com/kubosho/textlint-rule-preset-ja-no-ai-slop)。NJ §3 の 7(動作の名詞化)と重なる

### 2-5. 修辞・語り手の癖(英語圏から移せるもの)

- C44【確認済み】自分が率直であることを宣言してから言う("I want to be upfront:"、"To be fully transparent:")。宣言の節を消しても情報が減らないなら削る。「Windows では試していない」のような開示そのものは残す。avoid-ai-writing は、正規表現での検出を試して撤回し、読んで判断する規則にしたと書いている。出典: [avoid-ai-writing "Narrated candor"](https://github.com/conorbronsdon/avoid-ai-writing/blob/main/references/patterns.md)。日本語では「正直に言うと」「率直に言いますが」「あえて言うなら」が当たる。出典: [stop-ai-slop-jp references/phrases.md「咳払いの前置き」](https://github.com/iKora128/stop-ai-slop-jp/blob/main/references/phrases.md)。NJ の禁止語にはない【確認済み】
  - 【推論】調査報告で「先に限界を明記しておきます」「隠さずに書くと」が当たる。avoid-ai-writing の例("Two caveats I would rather flag than let you discover later")の日本語の対応から
- C45【確認済み】列挙のあとで、その中の 1 つを指して「ここがポイントです」「最後のものが意外な点だ」とラベルを貼る。説明だけで重みが伝わるように書く。出典: [avoid-ai-writing "Self-labeling significance"](https://github.com/conorbronsdon/avoid-ai-writing/blob/main/references/patterns.md)。NJ の禁止語「ポイントは」「重要なのは」と一部重なる
- C46【確認済み】誰も言っていない反論に答える、誰も検討していない選択肢を退ける("A tempting approach would be…")。前の版の下書きの名残であることが多い。出典: [blader/humanizer §5](https://github.com/blader/humanizer/blob/main/SKILL.md)。NJ の打ち消しの規則(§3「誰も言っていない思い込みを先回りして打ち消す文」)と重なる
  - 悪い例【推論】(blader の例を日本語に移した): 「セッショントークンは 24 時間ごとに更新する。cron で認証サービスを再起動して更新する方法も考えられるが、それでは全セッションが切れてしまう。更新はその場で行い、クライアントは自動で取り直す」→ 良い例「セッショントークンは 24 時間ごとにその場で更新し、クライアントは自動で取り直す」
- C47【確認済み】決定を抽象名詞に帰して、決めた人を消す("The decision emerged after the offsite")。出典が決めた人を示しているときだけ名指しし、推測で「チーム」などを補わない。「データによると導入はまだ初期だ」のような慣用の擬人化は残す。出典: [avoid-ai-writing "False agency"](https://github.com/conorbronsdon/avoid-ai-writing/blob/main/references/patterns.md)。NJ の擬人化(§3 の 3)・無生物主語の lint と重なる
  - 【推論】議事録・報告書の「方針が固まった」「合意が形成された」が当たる。NJ の議事録の規則(主語を補わない)と合わせ、補わずにユーザーに聞く形になる
- C48【確認済み】「〜しても良いかもしれない」「可能性がありうる」のように、法助動詞とぼかしの副詞を重ねると、慎重そうで何も言わない文になる。元の不確かさを表す 1 つだけを残す。条件を伴うもの(「メモリに収まれば速くなるかもしれない」)は両方残す。出典: [avoid-ai-writing "Hedge-stacked predictions"](https://github.com/conorbronsdon/avoid-ai-writing/blob/main/references/patterns.md)、[stop-ai-slop-jp「三段ヘッジ」](https://github.com/iKora128/stop-ai-slop-jp/blob/main/references/phrases.md)、[qu-ai-wei「限定词和安全垫串联」](https://github.com/LifelongLazyLearner/qu-ai-wei/blob/main/references/pattern-catalog.md)。NJ の原則 10(確信の度合いを書き分ける)と重なる
- C49【確認済み】段落を入れ替えても文章が壊れないなら、論が積み上がっておらず、項目を並べただけである(paragraph-reshuffle test)。書き手の側の点検で、書き手の判定には使えない。出典: [avoid-ai-writing "Paragraph-reshuffle immunity"](https://github.com/conorbronsdon/avoid-ai-writing/blob/main/references/patterns.md)。NJ §5 の構造の点検(見出しと先頭文で論旨が追えるか)と一部重なる

## 3. 日本語の同種のリポジトリ: 語の表は増えているが、作者たち自身が「表だけでは直せない」と書いている

| リポジトリ | 中身 | 確度 |
|---|---|---|
| [textlint-ja/textlint-rule-preset-ai-writing](https://github.com/textlint-ja/textlint-rule-preset-ai-writing)(1,169 stars) | 「表現を縛るのではなく、構造を縛る」が原則。太字ラベル・絵文字の箇条書き、誇張表現、見出し内の太字、述語＋コロン | 【確認済み】 |
| [p1ass/textlint-rule-preset-ai-words-ja](https://github.com/p1ass/textlint-rule-preset-ai-words-ja)(134 stars) | 逆瀬川の調査で増えた語を辞書にした 53 語(効く・壊れる・走る・焼き込む・黙って・正本・土台・入口・落とし穴・切り分ける・静かに・〜した瞬間 など)。主題を短く示して打つ読点(「ポイントは、次の 3 つです」)も既定は無効で持つ | 【確認済み】 |
| [kubosho/textlint-rule-preset-ja-no-ai-slop](https://github.com/kubosho/textlint-rule-preset-ja-no-ai-slop) | 技術文書の逐語訳の動詞(割る・置く・寄せる・繋ぐ)、依頼の条件節、比喩の「骨格」「土台」、別分野の用語、名詞の直結など 10 規則。各規則に「検出されない例」を並べている | 【確認済み】 |
| [owayo/noslop](https://github.com/owayo/noslop) | Rust 製の linter。P・R・S の 60 余りの規則に、人の文書 440 本と生成文書 390 本で決めた手掛かりの強さを付ける。文書全体の点数は出さない | 【確認済み】 |
| [iKora128/stop-ai-slop-jp](https://github.com/iKora128/stop-ai-slop-jp)(494 stars) | ブログ向け。「AI 臭の正体は、書き手の不在だ」が大原則。false agency、命題型見出し、偏愛語(解像度・手触り・本質・営み)、横文字の比喩(思考の OS をアップデート)、記号の残骸 | 【確認済み】 |
| [bamboo-nova/meiseki](https://github.com/bamboo-nova/meiseki) | 読みやすさの構文カタログ A〜H と prh の LLM 定型句辞書。NJ の悪文カタログの元の一つ(NJ の README が参考に挙げている) | 【確認済み】 |
| [coji/ja-ai-style-corpus](https://github.com/coji/ja-ai-style-corpus) | NJ の作者による、AI 時代に増えた語を語の表なしに見つける研究とデータ | 【確認済み】 |

- C24【確認済み】AI 時代に増えた語の多くは、人の仕事の文章にも普通に出る。「つながる・守る・残る・届く」は生成 AI 以前の仕事の文章にも 1,000 文書あたり 54〜110 回出る。違いは「使われるかどうか」ではなく「どれくらい自然に選ばれるか」にある。出典: [ja-ai-style-corpus docs/findings.md「語の表」](https://github.com/coji/ja-ai-style-corpus/blob/main/docs/findings.md)
- C25【確認済み】LLM に「自然か」を判定させても、AI 時代の言い回しは見分けられない。差の大きい語を含む文 120 件で「不自然・やや不自然」とした割合は 10% と 8% で、対照の文(17%・6%)と変わらなかった。出典: 同上「LLM に判定させる」
  - 【推論】Claude が自分で読み返すだけでは、この種の語は残る。NJ が calques.py のように機械で候補を並べる方式を取ったのと同じ理由。C25 と C1 から導いた
- C26【確認済み】AI 時代の語に印が付いた箇所を LLM にすべて言い換えさせると、印はほぼ 0 になるが、多くは普通の和語を硬い漢語に替えただけ(流れ→手順、足す→追加する、確かめる→確認する)で、悪くなった例もあった。「印が消えることは、文章が良くなったことを意味しない」。出典: 同上「語の単位で直す道具にはならない」
- C27【確認済み】推敲する LLM に、同じ 1 回の依頼の中で AI 時代の語に注意を向けさせると、読みやすさの直しが減った。語の直しは推敲とは別の呼び出しに分けると、読みやすさは変わらなかった(47 本で読みやすさの判定はすべて「同じ」)。出典: 同上「推敲の手順に組み込むとき」
  - 【推論】human-japanese を NJ の後段に置くなら、NJ の推敲と同じ呼び出しで語の置き換えまでさせず、工程を分けるのがよい。C27 から導いた
- C50【確認済み】生成 AI 以後の Qiita では、太字が 1,000 字あたり 1.26 個から 3.83 個に、箇条書きの割合が 8.9% から 16.4% に、「まとめ」を含む見出しの記事が 12% から 52% に増えた。1 文あたりの読点は 0.63 から 0.95 に増えた。平均文長と文長のばらつきの変化は、以前からの傾向で説明できる範囲だった。出典: [逆瀬川の記事](https://nyosegawa.com/posts/qiita-writing-before-after-ai/)。太字・箇条書き・定型見出しは NJ と重なる
  - 読点について【確認済み】: noslop は 1 文あたり平均 2 個以上を弱い手掛かりとして示し、人が AI らしいと感じる特徴のうち実測で差が確かめられた数少ないものだと書いている([noslop R13](https://github.com/owayo/noslop/blob/main/docs/rules.md))。一方 NJ のコーパス検証では読点密度は NO-GO だった(C7)。指標の取り方が違う(NJ は密度の閾値、noslop は 1 文あたりの平均)ので、どちらが正しいかはこの範囲では決められない
- C51【確認済み】「しましょう」を含む記事は 10.3% から 6.0% に、文頭の「また、」も減った。感嘆符は 1,000 字あたり 0.93 から 0.29 に減り、です・ます調の文は 50% から 66% に増えた。出典: [逆瀬川の記事](https://nyosegawa.com/posts/qiita-writing-before-after-ai/)
  - 【推論】「AI は〜しましょうと書く」という昔の印象は、いまの生成文には当てはまらない。禁止語の表は世代とともに古くなる。英語圏でも blader が「語の癖はモデルのリリースごとに変わり、構造の癖は残る」と書いている([blader/humanizer "Why AI text sounds the way it does"](https://github.com/blader/humanizer/blob/main/SKILL.md))のと合う
- C52【確認済み】textlint-rule-preset-ai-writing の誇張表現の「より自然な表現」の例には、「これは大きな変化をもたらすでしょう」「重要な変化が起こるでしょう」が入っている。出典: [README の no-ai-hype-expressions](https://github.com/textlint-ja/textlint-rule-preset-ai-writing)
  - 【推論】置き換え先の例そのものが、NJ の無生物主語(「〜をもたらす」)と推量の語尾に当たる。他のリポジトリの置換表をそのまま取り込まず、NJ の lint にかけてから使う必要がある。NJ の INANIMATE_SUBJECT_PATTERNS に「もたらす」が入っていることから導いた

## 4. 直しすぎが新しい指紋になる: 英語圏・中国語圏・NJ の評価が同じことを言っている

- C53【確認済み】「人間らしい声を戻せ」と指示すると、モデルは決まった「人間らしい動き」の道具箱に手を伸ばし、作者になかった人格を足す。avoid-ai-writing は、blader/humanizer の独立した負荷試験で、AI らしい言い回しが断片と歯切れのよいリズムの「humanizer の声」に置き換わったと書いている。そのうえで、元の文章になかったものとして、作った経験談(「何度も見てきた」)、作った利害(「今ほど〜なときはない」)、作った逆張り、宣言した率直さ、演出のダッシュ、文を断片に切ること、作った具体(数値・名前・日付)を足すことを禁じている。出典: [avoid-ai-writing SKILL.md "Never inject these"](https://github.com/conorbronsdon/avoid-ai-writing/blob/main/SKILL.md)。NJ の冒頭の規則(元にない内容を足さない)と重なる
- C54【確認済み】文の長短が機械的に交互に並ぶ、体言止めが 4 割を超える、といった「直し方の型」が新しい均一さになる。出典: [noslop R12 OVERCORRECTION](https://github.com/owayo/noslop/blob/main/docs/rules.md)。NJ も、体言止めがないという指摘に合わせて体言止めを足さない、疑問形や体言止めを型を崩す手段として入れない、と書いている([SKILL.md §2 原則 8・§4](https://github.com/coji/natural-japanese/blob/main/skills/natural-japanese/SKILL.md))。NJ と重なる
- C55【確認済み】中国語の humanizer は「AI が書いたかを判定しない」「語・文型・箇条書きそのものは誤りではない。語の表で機械的に置き換えない」と明記している。出典: [shuorenhua dist/shuorenhua-mini.md](https://github.com/MrGeDiao/shuorenhua/blob/main/dist/shuorenhua-mini.md)、[qu-ai-wei pattern-catalog.md 冒頭](https://github.com/LifelongLazyLearner/qu-ai-wei/blob/main/references/pattern-catalog.md)
- C56【確認済み】Wikipedia は、完璧な文法、改まった語調、「地味」「華美」な文体、接続語、出典のない内容は、それだけでは AI の兆候にならないと書いている。人は AI の文章を見分けるのが苦手で、LLM は人の文章で学習しているので、多くの兆候は人の文章にも出る。出典: [Wikipedia: Signs of AI writing "Ineffective indicators"](https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing)
- C57【確認済み】直すときに意味を変えない境界として、中国語の humanizer は次を挙げる。「可能」を「必然」に、「できる」を「する」に変えない。「次に確認する」を「もう一度確認する」にしない。「権限不足が原因ではない」を「権限は足りている」にしない(否定が縛っている事実まで保つ)。元の文に実行者がなければ、能動にするために「チームが」を補わない。出典: [shuorenhua references/editing-guide.md](https://github.com/MrGeDiao/shuorenhua/blob/main/skills/shuorenhua/references/editing-guide.md)、[shuorenhua-mini.md](https://github.com/MrGeDiao/shuorenhua/blob/main/dist/shuorenhua-mini.md)。NJ の冒頭の規則・§3(主語を補わない)と重なる。否定の範囲を保つことは NJ の §5-1(否定と条件の入れ子の真偽)と一部重なる

## 5. 仕事の文章には移さないほうがよいもの

- C58【確認済み】stop-ai-slop-jp は、見出しを「○○は△△だ」型の主張にせず、テーマの名前(名詞句)で立てるよう求めている。出典: [stop-ai-slop-jp ルール 7](https://github.com/iKora128/stop-ai-slop-jp/blob/main/SKILL.md)。これは NJ の §1(見出しに結論を書く)と、ユーザーの CLAUDE.md の規則(見出しは結論を入れる)と食い違う
  - 【推論】ブログと仕事の文書で読み手の目的が違うことによる食い違い。NJ 自身も、全見出しを結論にすると人が書いたように見えなくなると測っている(C14)ので、human-japanese では「結論の見出しは 2〜3 か所までにし、全部を同じ型にしない」(NJ §1・§3 の既存の規則)を保つのがよい
- C59【確認済み】stop-ai-slop-jp は、調べた事実に伝聞(「らしい」「そうです」)を混ぜる、誤字や言い淀みを消さない、口調の揺れ(「だよね」「なんすよ」)を混ぜる、毒・自虐・皮肉を残す、中間温度(「悪くない」「まあまあ」)を入れる、を勧めている。出典: [stop-ai-slop-jp references/structures.md 3-3・4-5・4-6・5-1・6-2](https://github.com/iKora128/stop-ai-slop-jp/blob/main/references/structures.md)
  - 【推論】仕事の報告では、伝聞の語尾は確信の度合いを変え(NJ の冒頭の規則に反する)、口調の揺れは「です・ます体とである体をそろえる」(NJ §2)に反する。これらを足すことは、avoid-ai-writing の「足してはいけない人間らしさ」(C53)にも当たる。移すなら「元の素材にある揺れを消さない」の形にとどめる
- C60【確認済み】hardikpandya/stop-slop は「副詞はすべて削る」「受動態は使わない」「ダッシュはどこでも外す」と一律に書いている。出典: [stop-slop SKILL.md](https://github.com/hardikpandya/stop-slop/blob/main/SKILL.md)。一方 blader と avoid-ai-writing は、ダッシュ・受動態・ぼかしは単独では弱い兆候で、ほかの兆候と重なったときだけ直すとしている([blader §8・§9・§11](https://github.com/blader/humanizer/blob/main/SKILL.md))
  - 【推論】一律の禁止は C54 の「直しすぎの均一さ」を生む。human-japanese の規則には、blader のように「1 回で直すもの」と「ほかと重なったときだけ直すもの」の区別を付けるのがよい

## 捨てた主張

書かなかったものは 6 件ある。

1. Aboudjem/humanizer-skill の 55 パターンの中身: README の一覧しか見ておらず、パターンの本文を開いていない。avoid-ai-writing が引用している 2 件(P38 段落の入れ替え、P43 情報が進まない段落)だけを、avoid-ai-writing の記述として C49 に使った
2. 中国語の研究(CCL 2023 など)が「生成文は長く、句長の変化が小さい」と測ったという内容: qu-ai-wei の出典欄で読んだだけで、論文を開いていない
3. 逆瀬川の記事の「385 語」の全体の一覧: 要約しか得ておらず、一覧を確かめていない
4. Wikipedia の「Section summaries」(In summary で締める)と「Elegant variation」: 古いモデルの兆候で、いまは頻度が下がったと Wikipedia 自身が書いているので、仕事の文章の規則の候補から外した(同じものの言い換えを避ける規則は NJ §3 の 2 に既にある)
5. avoid-ai-writing の Tier 1〜3 の英単語の表(delve, leverage など): 語の表で、日本語に移せない
6. blader の §10(ハイフンの付け方)・§21(曲がった引用符)・§20 の Title Case: 英語の表記に固有で、日本語に移せない

## 探した範囲と探していない範囲

### 探した範囲

- coji/natural-japanese: issue 3 件と PR 34 件(open・closed すべて)の本文とコメント(`gh api`)。ローカルの写しの SKILL.md 全文、lint.py の辞書と閾値の部分、README、corpus/reports の skill-eval-findings.md と readability-sweep.md の判定表
- coji/ja-ai-style-corpus: README と docs/findings.md
- 英語圏: blader/humanizer の SKILL.md、conorbronsdon/avoid-ai-writing の SKILL.md と references/patterns.md の一部の節、hardikpandya/stop-slop の SKILL.md、Wikipedia「Signs of AI writing」(WebFetch で 3 回に分けて全体を要約させた。要約は取得用のモデルが作ったもので、原文の全文は自分では読んでいない)
- 中国語圏: MrGeDiao/shuorenhua の mini 版と editing-guide.md、LifelongLazyLearner/qu-ai-wei の pattern-catalog.md の一部の節
- 日本語: textlint-ja/textlint-rule-preset-ai-writing・p1ass/textlint-rule-preset-ai-words-ja・kubosho/textlint-rule-preset-ja-no-ai-slop の README、owayo/noslop の README と docs/rules.md の一部の規則、iKora128/stop-ai-slop-jp の SKILL.md と references の一部、bamboo-nova/meiseki の patterns.md の D・G・H と prh 辞書の一部、逆瀬川の Qiita の記事(WebFetch の要約)
- GitHub の検索語: humanizer skill、humanizer claude、Signs of AI writing、anti-slop、avoid AI writing、AI tells writing、slop writing、textlint ai、AI臭、AI臭い、脱AI、AI文体、AIっぽい 日本語、ai-slop japanese、japanese ai writing lint など

### 探していない範囲

- natural-japanese の evals/RESULTS.md・release-notes の HTML・corpus の他のレポート(antithesis-recalibration.md、business-fp-check.md など)の本文
- 検索で見つけたが開いていないリポジトリ: Aboudjem/humanizer-skill(本文)、jalaalrd/anti-ai-slop-writing、adenaufal/anti-slop-writing、KKKKhazix/human-writing、YusukeShimizu/textlint-rule-ja-ai-signature(設計メモの構成だけ見た)、BoxPistols/ux-writing-dead-cliche、amane-katagiri/oh-my-onajimi、shinshin86/ai-writing-fix-cli、minorun365/unslop-ai-app(UI 向け)、jurigis/avoid-ai-writing-multilingual(日本語を含まない)
- blader/humanizer・avoid-ai-writing の issue と PR(却下された規則とその理由は、natural-japanese 以外では調べていない)
- 引用された論文(arXiv:2606.04177、HAP-E、CCL 2023、EMNLP 2024 など)の本文
- GitHub 以外の日本語の記事(note、Zenn、Qiita の個別記事)。逆瀬川の記事だけは、複数のリポジトリが根拠にしていたので開いた
