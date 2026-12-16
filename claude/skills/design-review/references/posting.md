# 他人の PR へのコメントと、後続の課題の起票

対象が他人の PR のとき、束ごとに選ばれた出口（保留中のインラインコメント／後続の課題に起票／何もしない）を、ここの手順で行う。どちらも外へ書く作業なので、送る前に照合する。コメントは保留中のレビューに入れ、送信はユーザーの承認を得てから行う。

## 過去のコメントで口調と接頭辞をそろえる

本文を書く前に、ユーザーが過去に他人の PR へ付けたレビューコメントを 10〜20 件読み、口調・接頭辞の表記・締めの言葉・コード例の出し方をそろえる。レビューの受け手は同じチームの人で、ユーザーの書き方に慣れているため。

```bash
ME=$(gh api user --jq .login)
gh api graphql -f query="query{search(query:\"repo:<owner>/<repo> is:pr reviewed-by:$ME -author:$ME sort:updated-desc\",type:ISSUE,first:10){nodes{... on PullRequest{number reviews(author:\"$ME\",first:5){nodes{body comments(first:10){nodes{body}}}}}}}}" \
  --jq '.data.search.nodes[] | .number as $n | .reviews.nodes[] | (.body | select(. != "") | "#\($n) R: " + .), (.comments.nodes[].body | "#\($n) C: " + .)'
```

同じリポジトリで見つからなければ、`repo:` を外して組織全体で探す。それでも見つからなければ、下の既定に従う。

過去のコメントが見つからないときは、次を既定にする。見つかったときは、過去のコメントのほうに合わせる。

- 提案は「〜するのはどうでしょうか」「〜と単純になりそうです」で書き、断定しない。前提は「〜と理解しました」「〜に見えました」で示す
- 根拠に `path:line` と件数を本文で添える（「app 配下に約 22 か所」など）
- 直したあとの形は ```` ```php ```` などのコード例で示す
- この PR で直さなくてよいもの（手順 5 の「後続に回せる」）は「別 PR でよいので」「この PR では対応不要です！」と書く。「直すと良い」の束には書かない。とくに、後続の課題で呼び出し元が増える前に閉じたい直しは、「この PR で直しておくと、<課題> で呼び出し元が増える前に閉じられます」のように、この PR で直す理由を書く
- 文末に 🙏🏻 や 👍 を添えることがある
- レビュー本文は「@作者 N点コメントしました。ご確認おねがいいたしますmm」の形。解決済みのスレッドに返信したときは、「うちN点は解決済みだったスレッドへの返信なので、未解決に戻しています。」と、返信へのリンク（`https://github.com/<owner>/<repo>/pull/<n>#discussion_r<コメントの databaseId>`）を続ける。送信は手順 7 の承認を得てから行う
- 「N点」は、このレビューで足したコメントの本数にする。既存のスレッドへの返信も 1 点に数える。作者から見れば、どれも返事が要るコメントであるため

## 接頭辞を付ける

コメントの先頭に、受け手が対応の重さを一目で分かる接頭辞を付ける。表記は過去のコメントに合わせる。過去のコメントに無い接頭辞は使わない。既定の対応は次のとおり。

| 重要度（手順 5） | 接頭辞 | 本文で添えること |
|---|---|---|
| 直すべき | `[imo]` | 壊れる場面を先に書き、マージ前に直してほしいと明記する |
| 直すと良い | `[imo]` | 判断は作者に任せる書き方にする |
| 直すと良い（命名・コメント・書き方だけで、振る舞いや構造に関わらない） | `[nit]` | 細かい指摘で、直さなくてもよいと分かる書き方にする |
| 後続に回せる（起票した） | `[imo]` | 「この PR では対応不要です」と、起票した課題へのリンク |
| 前提を作者に確かめたい | `[ask]` | 答えによって指摘の要否が変わることを書く |

接頭辞の後ろに半角スペースを 1 つ置き、本文を続ける。1 つのコメントに接頭辞は 1 つだけ付ける。

## 保留中のインラインコメントを付ける

1. 既に自分の保留中のレビューがあるかを確かめる。GitHub では 1 人が 1 つの PR に持てる保留中のレビューは 1 つだけ
   - `gh api repos/<owner>/<repo>/pulls/<n>/reviews --jq '.[] | select(.state=="PENDING") | {id, node_id, user: .user.login}'`
2. 束ごとに、既存のスレッド（SKILL.md 手順 2 で残したファイル）の続きにあたるかを決める。同じ論点・同じコミットでの対応・作者の理解を受けた指摘は、新しいスレッドを立てずにそのスレッドへの返信にする。冒頭で「<コミット> で〜してもらった件の続きです」と、どの返信を受けたかを書く。続きにあたらない束は、本文と付ける場所（`path` と変更後の行番号。範囲なら開始行も）を決める。直し方が数行で書けるなら ```` ```suggestion ```` を付ける。suggestion の中身は、指定した行の範囲をそっくり置き換える内容にする
3. 本文を照合する（下の「送る前に照合する」）
4. 保留中のレビューが無ければ、`event` を付けずに、送信時の本文（下の「レビュー本文」）を `body` に入れてレビューを作る。`event` を付けないと保留中のまま残る。本文が空のまま作った保留中のレビューは、送信するまで本文を足せない（GraphQL の `updatePullRequestReview` も REST の PUT も「Could not edit a review with a missing body.」で拒む）

   ```bash
   gh api -X POST repos/<owner>/<repo>/pulls/<n>/reviews --input review.json
   # review.json: {"commit_id": "<headRefOid>", "body": "...", "comments": [{"path": "...", "start_line": 47, "start_side": "RIGHT", "line": 48, "side": "RIGHT", "body": "..."}]}
   ```

5. 保留中のレビューが既にあれば、GraphQL の `addPullRequestReviewThread` で足す（REST の `pulls/<n>/comments` は保留中のレビューに入らず、即時に公開される）

   ```bash
   gh api graphql -f query='mutation($r:ID!,$b:String!){addPullRequestReviewThread(input:{pullRequestReviewId:$r,path:"<path>",line:<行>,side:RIGHT,body:$b}){thread{comments(first:1){nodes{url}}}}}' -f r=<レビューの node_id> -f b="<本文>"
   ```

6. 既存のスレッドへの返信は、GraphQL の `addPullRequestReviewThreadReply` で保留中のレビューに入れる（REST のレビュー作成は `in_reply_to` を受け付けない）。返信先が解決済みのスレッドは、返信しても畳まれたままで作者が見落とすので、レビュー本文に返信先を書く

   ```bash
   gh api graphql -f query='mutation($r:ID!,$t:ID!,$b:String!){addPullRequestReviewThreadReply(input:{pullRequestReviewId:$r,pullRequestReviewThreadId:$t,body:$b}){comment{databaseId}}}' -f r=<レビューの node_id> -f t=<スレッドの id（PRRT_…）> -F b=@reply.md
   ```

7. 送信してよいかを AskUserQuestion で聞く。承認なしに送信しない。問いには、保留中のレビューの URL、コメントの本数、レビュー本文の全文、未解決に戻すスレッド（返信先が解決済みだったもの）を書く。選択肢は「Comment で送信」「Request changes で送信」「Approve で送信」「送信しない（自分で送る）」の 4 つ。勧める種類を先頭に置いて「(Recommended)」を付け、次の基準で選ぶ。本文を直したいときは「Other」かメモで受け取り、直した本文で聞き直す
   - 重要度が「直すべき」の束がある → Request changes
   - 「直すべき」が無く、「直すと良い」以下だけ → Comment。作者の判断に任せる指摘で、マージを止めないため
   - 指摘が `[nit]` だけで、ほかに気になる点が無い → Approve
   - ユーザーが前に Approve 済みの PR で、新しく「直すべき」を出す → Request changes にし、本文に「前回 Approve しましたが、<束の要点> の件でマージ前に見てほしいです」と、Approve を取り消す理由を書く。Approve が残ったままだと、そのままマージされうるため
8. 承認されたら、承認された本文と種類で送信する。送信の結果の `state` が送信済み（`COMMENTED`・`CHANGES_REQUESTED`・`APPROVED`）になったのを確かめてから、返信先が解決済みだったスレッドを未解決に戻す。送信より先に戻すと、返信の本文が見えないまま未解決だけが作者に見えるため。戻したら `isResolved` を読み直して確かめる

   ```bash
   gh api graphql -f query='mutation($r:ID!,$b:String!){submitPullRequestReview(input:{pullRequestReviewId:$r,event:COMMENT,body:$b}){pullRequestReview{state submittedAt url}}}' -f r=<レビューの node_id> -F b=@review_body.md
   # event は COMMENT・REQUEST_CHANGES・APPROVE のどれか
   gh api graphql -f query='mutation{unresolveReviewThread(input:{threadId:"<PRRT_…>"}){thread{isResolved}}}'
   ```

9. 「送信しない（自分で送る）」が選ばれたら、保留中のまま残す。解決済みのスレッドに返信していれば、送信を待って未解決に戻すスクリプトを Bash の `run_in_background` で動かす。スクリプトは 60 秒ごとにレビューの状態を見て、送信されたらスレッドを未解決に戻して終わる。レビューが消されたら、戻さずに終わる

   ```bash
   # <スキルのディレクトリ> は SKILL.md のあるディレクトリ（参照ファイルでは ${CLAUDE_SKILL_DIR} が置き換わらないため）
   bash <スキルのディレクトリ>/scripts/unresolve-after-submit.sh <owner/repo> <n> <レビューの databaseId> <PRRT_…> [<PRRT_…>...]
   ```

   このセッションが閉じるとスクリプトも止まる。ユーザーへの報告で、送信まではセッションを開いたままにすること、閉じたなら送信後に「未解決に戻して」と頼めばよいことを伝える

保留中のコメントを直すときは、GraphQL の `updatePullRequestReviewComment`（コメントの node_id `PRRC_…`）を使う。REST の `PATCH pulls/comments/<id>` は保留中のコメントに 404 を返す。別のスレッドへ移すときは、移す先に返信を足してから `deletePullRequestReviewComment` で元を消す。

本文の行の参照は、`L30-31` のような相対の書き方にせず、`[File.php:30-31](https://github.com/<owner>/<repo>/blob/<headRefOid>/<path>#L30-L31)` のリンクにする。返信に移すと、別のファイルのスレッドに付いて何の行か分からなくなるため。

本文は日本語で、提案 → 壊れる場面 → 直し方の順に書く。証拠のラベル（【確認済み】など）はコメントには書かない。代わりに、【推論】【未検証】の部分は「〜と見込んでいます（未確認）」のように、確かめていないことが分かる書き方にする。

## 後続の課題に起票する

1. 起票先のプロジェクト・エピック・課題の種類をユーザーに確かめる。指定が無ければ聞く
2. 本文に次を入れる
   - やること（1〜2 文）
   - 背景: どの PR・コミットのどの `path:line` で、何が起きているか。壊れる場面
   - 完了条件: 合否が分かる条件。選択肢が残るなら、選んだときにそれぞれ何を足すか
   - 関連: 元の PR・課題へのリンク
3. 本文を照合する（下の「送る前に照合する」）
4. 起票したら、その束を `[imo]` のインラインコメントにし、「この PR では対応不要です」と課題へのリンクを書く

## 送る前に照合する

PR のコメントも課題の本文も、送る前に `evidence-verifier` で照合する。手順 4 でラベルを付けていても省かない。照合は、書き手の経緯を知らない立場で主張と証拠を突き合わせるためにある。

1. スクラッチパッドに照合用のファイルを書く。中身は、送る本文そのものと、主張・ラベル・証拠（`path:line` とコミットのハッシュ）の表、探した範囲・探していない範囲
2. `evidence-verifier` に、そのファイルのパスと書き込み先（PR の URL・課題のプロジェクト）を渡す。経緯は渡さない
3. 指摘は、指された証拠を自分で開いて確かめてから直す
4. `FAIL`・`NEEDS_INPUT` が残ったまま送るときは、残った点を本文で未確認と分かる書き方にし、送る前にユーザーに伝える
