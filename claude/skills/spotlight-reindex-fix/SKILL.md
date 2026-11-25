---
name: spotlight-reindex-fix
description: macOSでAlfredのfile search(やSpotlight/mdfind)が特定ファイルにヒットしなくなり、Mac再起動でしか直らない事象を診断・恒久修復する。Spotlightインデックスストアの破損が原因のことが多い。「Alfredで検索できない」「Alfredがファイルを見つけない」「再起動すると直る」「Spotlightが効かない」「mdfindが空を返す」等で使う。
argument-hint: "[ヒットしないファイル名]"
---

# Spotlight/Alfred file search が効かない時の恒久修復

Alfredのfile searchは内部でmacOSのSpotlightメタデータ(`mdfind`)を使う。**Alfred固有ではなくSpotlightインデックスの問題**であることが多い。典型は「新規/更新ファイルがヒットしない、Mac再起動で一時的に直るが数日〜十数日で再発」。

## 原因の定説

Data volumeのインデックスストア `/System/Volumes/Data/.Spotlight-V100/Store-V2` が破損すると、`mds_stores` がmmapした破損ページで **SIGBUS(EXC_BAD_ACCESS)クラッシュ**、または取り込みを停止する。索引は `enabled` でもファイルが載らない。**再起動は同じストアを開き直すだけ**なので一時回復に留まり、破損本体は残って再発する。恒久修復はストアの中身を作り直すこと。

## 手順

### 1. 診断（読み取りのみ・sudo不要）
```
bash ${CLAUDE_SKILL_DIR}/scripts/diagnose.sh <確認したいファイル名>   # 例: Daily_Task.scpt
```
次が揃えばストア破損と判定：**索引はenabledなのに対象ファイルが `NOT INDEXED`**、かつ `DiagnosticReports` に当日の `mds_stores-*.ips`（クラッシュ）や `*_LP*.diag`（長時間スピン）がある。

### 2. 恒久修復（ユーザーのTerminalで実行。sudoでパスワードが要る）
索引を有効化し、ストアを消去して再構築する：
```
sudo mdutil -i on /System/Volumes/Data && sudo mdutil -E /System/Volumes/Data
```
`Indexing enabled.` が返れば受理。**ここからが肝心：フルボリュームの再インデックスは数十分〜1時間かかる。数分では判断しない。**

### 3. 優先ファイルを先に載せる（sudo不要。ユーザーの「済んだ」を受けたら必ず実行）
全体の再インデックスを待つと、毎日使うスクリプトが1時間近くAlfredから引けない。`-E` の直後に、優先ファイルだけ `mdimport` で個別に取り込む：
```
bash ${CLAUDE_SKILL_DIR}/scripts/prioritize.sh
```
対象は `~/.config/spotlight-priority-files`（ローカル。1 行 1 パス、例: `/Applications/Daily_Task.scpt`）に書いたファイル。追加・変更はこのファイルだけを直す（`diagnose.sh`・`watch-reindex.sh` は引数なしのとき、この一覧と Safari.app を確認対象にする）。実機では約10〜40秒で載った。載ったらAlfredで引けるとユーザーに伝える。

### 4. 進行監視（読み取りのみ・sudo不要）
```
bash ${CLAUDE_SKILL_DIR}/scripts/watch-reindex.sh <確認したいファイル名> --minutes 60
```
対象ファイルが全て索引に載れば成功（＝Alfredが効く）。放置して1時間後に `diagnose.sh` で再確認でもよい。**優先ファイルと Safari.app が載っても、全体の取り込みは続いている**（実機では2ファイルが3分で載った時点で `~/develop` 配下はまだ0件だった）。成否は `~/develop` などユーザーの作業ファイルでも確かめる。

### 5. 再発監視
また効かなくなったら、まず新規 `mds_stores-*.ips` が増えていないか確認 → 手順2の `-E` を再実行して1時間待つ。**reブートではなく `-E`**。

## 重要な落とし穴（実機で確認済み）

- **`-E`を数分で見限らない。** worker/CPUが動いてもindexが載り始めるまで数十分かかる。「4分で0件」は失敗ではない。
- **ストアの日時は成否の指標にならない。** `.Spotlight-V100` のディレクトリ日時は `-E` しても更新されない（中身の `Store-V2` だけ作り直すため）。判定は「対象ファイルが `mdfind` で引けるか」で行う。
- **物理削除(`rm`)はSIP有効下では不可。** rootでも `.Spotlight-V100` は "Operation not permitted"。まず `-E` で足りる。どうしても必要な時だけ [REFERENCE.md](REFERENCE.md) のリカバリーモード手順。
- **`rm` がエイリアスされている環境に注意。** `rm`→`trash-put` 等のエイリアス＋`sudo`のエイリアス展開設定だと `sudo rm` が別コマンドに化ける。削除は必ずフルパス `/bin/rm` を使う。
- **破壊的コマンドはClaudeが代行せずユーザーのTerminalで。** `!`プレフィックス実行はsudoのパスワード端末を掴めず失敗する。

詳細な次善策（リカバリーモードでSIP無効化して物理削除）は [REFERENCE.md](REFERENCE.md)。
