# 保留中のインラインコメントにする

問答で確かめた設計の理由を、作者が自分の PR に付ける補足として下書きする。保留中のレビューに入れて止め、送信はユーザーが GitHub の画面で行う。

## 1. PR と HEAD をそろえる

```bash
gh pr view --json number,url,headRefOid,state,baseRefName
git rev-parse HEAD
```

- `state` が `OPEN` でなければ止める
- `headRefOid` とローカルの HEAD が違えば止め、「push してから `/grill-pr post` を打ってください」と伝える。push はしない。行番号はローカルのファイルで決めるので、PR の head とずれた行に付いてしまうため
- 記録ファイルの「対象の HEAD」と今の HEAD が違えば、問答のあとにコミットが積まれている。差分（`git diff <記録の HEAD> HEAD`）を見て、候補の問答の根拠の行が変わっていれば、その問答は候補から外し、外したことを伝える

## 2. 候補を選んでもらう

候補は、記録ファイルのうち「投稿」が `未投稿` の問答（`## 投稿済み（前回）` と同じ論点のものは除く）。AskUserQuestion の multiSelect で選んでもらう。選択肢のラベルは問いの要点（例: 「戻り値を変えた影響」）、説明は付ける場所（`path:line`）と本文の 1 行目にする。1 問に出せる選択肢は 4 つまでなので、5 つ以上なら複数の問いに分ける。

候補が 0 件なら、投稿するものが無いと伝えて終える。

## 3. 本文と付ける場所を決める

問答ごとに、付ける場所と本文を決める。

- **場所**: 根拠の `path:line` のうち、PR の差分の hunk に含まれる行（変更後の側、`side: RIGHT`）。GitHub は差分の外の行にレビューコメントを付けられない。根拠の行が差分の外なら、その知識を使っている差分の中の行に付け、本文で根拠の行をリンクで指す。差分の中に適した行が無ければ、レビュー本文の箇条書きに回す
- **本文**: 作者が読み手に向けて書く補足にする
  - 「ここは〜のため〜にしています」「〜の場合は〜になります（`<テスト名>` で確かめています）」の形
  - Q&A の形（「Q: 〜 A: 〜」）、「grill」「問い詰め」などの語、作業中の経緯（「最初は〜でした」「旧実装では〜」）は書かない。差分の基点に対する最終の実装だけを書く
  - ほかの行を指すときは `[File.php:30-31](https://github.com/<owner>/<repo>/blob/<headRefOid>/<path>#L30-L31)` のリンクにする
  - 証拠のラベル（【確認済み】など）は書かない。【推論】【未検証】の部分は「〜と見込んでいます（未確認）」のように、確かめていないことが分かる書き方にする

## 4. 照合する

本文を PR に書く前に `evidence-verifier` で照合する。

1. スクラッチパッドに照合用のファイルを書く。中身は、送る本文そのもの（付ける `path:line` ごと）、主張・ラベル・証拠（`path:line` と headRefOid）の表、探した範囲・探していない範囲
2. `evidence-verifier` に、そのファイルのパスと書き込み先（PR の URL）を渡す。経緯は渡さない
3. 指摘は、指された証拠を自分で開いて確かめてから直す
4. `FAIL`・`NEEDS_INPUT` が残ったら、その部分を未確認と分かる書き方にするか、その問答を投稿から外す。どちらにしたかをユーザーに伝える

## 5. 保留中のレビューに入れる

GitHub では 1 人が 1 つの PR に持てる保留中のレビューは 1 つだけ。先に、自分の保留中のレビューがあるかを確かめる。

```bash
ME=$(gh api user --jq .login)
gh api repos/<owner>/<repo>/pulls/<n>/reviews --jq ".[] | select(.state==\"PENDING\" and .user.login==\"$ME\") | {id, node_id}"
```

**無ければ**、`event` を付けずにレビューを作る。`event` を付けないと保留中のまま残る。本文を空で作ると送信まで本文を足せなくなるので、本文を入れる（例: 「実装の理由と考慮した点を、該当行に補足しています。」と、差分の外に回した補足の箇条書き）。

```bash
gh api -X POST repos/<owner>/<repo>/pulls/<n>/reviews --input review.json
# review.json: {"commit_id": "<headRefOid>", "body": "...", "comments": [{"path": "...", "start_line": 47, "start_side": "RIGHT", "line": 48, "side": "RIGHT", "body": "..."}]}
# 1 行だけなら start_line・start_side を省く
```

**あれば**、新しく作らず、GraphQL の `addPullRequestReviewThread` で足す。REST の `pulls/<n>/comments` は保留中のレビューに入らず、すぐに公開されるので使わない。

```bash
gh api graphql -f query='mutation($r:ID!,$p:String!,$l:Int!,$b:String!){addPullRequestReviewThread(input:{pullRequestReviewId:$r,path:$p,line:$l,side:RIGHT,body:$b}){thread{comments(first:1){nodes{url}}}}}' \
  -f r=<レビューの node_id> -f p=<path> -F l=<行> -F b=@comment.md
```

## 6. 記録して止める

投稿した問答の「投稿」を `投稿済み（<コメントの URL>）` に書き換える。作成の応答に URL が無ければ、次で取る。

```bash
gh api repos/<owner>/<repo>/pulls/<n>/reviews/<レビューの id>/comments --jq '.[] | {path, line, html_url}'
```

ユーザーには、保留中のレビューの URL（PR の Files changed）、足したコメントの本数、差分の外に回した補足があればその数を伝える。送信はせず、送信してよいかも聞かない。保留中のコメントは作者本人にしか見えないので、送信するまでレビュアーには届かないことを添える。

保留中のコメントを直すときは、GraphQL の `updatePullRequestReviewComment`（コメントの node_id `PRRC_…`）を使う。REST の `PATCH pulls/comments/<id>` は保留中のコメントに 404 を返す。
