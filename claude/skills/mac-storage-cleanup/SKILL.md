---
name: mac-storage-cleanup
description: Mac のストレージ逼迫時に ~/Library・~/.cache・~/.local を読み取り専用で精査し、消してよいものを ✅（安全）／⚠️（条件付き）／❌（触らない）に分けて一覧化し、承認された項目だけを削除する。Docker.raw、JetBrains・Android Studio の旧バージョンフォルダ、Homebrew・pnpm・Go などのキャッシュ、uv・npm・Copilot などの ~/.cache、trash-cli のゴミ箱（~/.local/share/Trash）や mise の旧バージョンなどの ~/.local、アンインストール済みアプリの残骸が主な対象。「Macの容量が足りない」「ストレージを空けたい」「~/Library を整理して」「~/.cache を整理して」「消していいもの洗い出して」「ディスクがいっぱい」等で使う。
allowed-tools: Bash(bash ${CLAUDE_SKILL_DIR}/scripts/scan.sh)
---

# Mac のストレージ整理（~/Library・~/.cache・~/.local）

調査と削除を必ず分ける。最初の応答では何も消さず、一覧を出してユーザーの承認を待つ。承認は「✅ を全部」のように範囲で来ることが多いので、その範囲だけ実行し、除外指示（例: 特定の Docker ボリュームは残す）は削除コマンドの選び方にまで反映する。

## 手順

### 1. 調査（読み取りのみ）

```
bash ${CLAUDE_SKILL_DIR}/scripts/scan.sh
```

数分かかるので timeout は長め（300000ms 程度）にする。出力から大きい順に原因を特定し、気になるフォルダは `du -d1 -h` で一段ずつ降りる。

### 2. 判定して一覧化

[REFERENCE.md](REFERENCE.md) の判定基準でカテゴリごとに表にする。各行に「サイズ・判断（✅/⚠️/❌）・根拠」を書き、最後に回収量の目安（✅ のみ／⚠️ 込み）を出す。根拠は推測でなく確認した事実で書く。例: 「アプリ本体が /Applications にも ~/Applications にも無い」「現行は PhpStorm 2026.2 なのでそれより前の版」。

### 3. 承認された範囲を削除

- 削除直前に `df -h /System/Volumes/Data` を取っておく
- キャッシュを消すアプリが起動中なら（scan.sh の RUNNING 欄）その項目は保留し、終了を頼む。終了の報告を受けたら `pgrep -x` で本当に止まったか確認してから消す
- 削除は `rm -rf` でなく `/bin/rm -rf` で行う。この環境の `rm` は `trash-put` の別名で、`rm` で消すとファイルは `~/.local/share/Trash` に移るだけで空きが増えない
- `/bin/rm -rf` には絶対パスを列挙して渡す。ワイルドカードで消さない
- `/bin/rm` の出力を `| head` で切らない。パイプが閉じると `rm` が途中で止まる。エラーはファイルに書き出して数を確かめる
- Go のモジュールキャッシュ（`pkg/mod`）は読み取り専用で作られるので、`go clean -modcache` を使うか、`chmod -R u+w` してから消す
- 公式のクリーンアップコマンドがあるもの（docker、brew、pnpm、go、golangci-lint、uv、npm、mise）はそちらを使う

### 4. 結果を報告

削除前後の ~/Library・~/.cache・~/.local のサイズ・Docker.raw のサイズ・空き容量を表にし、予定から変えた点（起動中で保留した、中身を見て残した等）を明記する。

`du` が減ったのに `df` の空きが増えないときは、まず `~/.local/share/Trash` の `du` を見て、ゴミ箱に移っただけになっていないかを確かめる。`df -h` は GiB、`diskutil` は GB 表記なので、同じ空きでも数字がずれる点にも注意する。

## 事故を防ぐための決まりごと

- `Docker.raw` を Finder や rm で消さない。使用中の DB ボリュームごと失う。中身は docker コマンドで減らせば、ファイル自体も縮む
- `docker volume prune` や `docker system prune --volumes` は、ユーザーが個別に許可しない限り使わない。使っていないボリュームでも、ローカル DB のデータとして残したいことがある
- ms-playwright の `mcp-chrome*` はブラウザのプロファイル（ログイン状態）なので残す。消すのは `chromium-*`・`chromium_headless_shell-*`・`ffmpeg-*` だけ
- Keychains、Mail、Group Containers、1Password、Google/DriveFS、Chrome の `Default`／`Profile N` フォルダは触らない
