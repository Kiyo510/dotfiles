---
name: restore-claude-tmux
description: 再起動でtmuxを閉じたあと、再起動前に各tmuxペインで開いていたClaude Codeセッションを resume で開き直すスキル。tmux-resurrect（Ctrl+F Ctrl+R）でペイン配置を復元したあとに実行する。「再起動前のClaudeセッションを開いて」「tmuxのClaudeを復元して」「resurrect後にclaudeをresumeして」等で使う。macOSではmacを再起動するとtmuxサーバが死ぬ前提。
---

# restore-claude-tmux

再起動前に各tmuxペインで開いていたClaude Codeセッションを、resurrect復元後の同じペインへ `claude --resume <id>` で開き直す。

## 前提と仕組み

- macを再起動するとtmuxサーバは死ぬ。ペイン配置は **tmux-resurrect（Ctrl+F Ctrl+R）** で戻す運用がある前提。このスキルはレイアウトは戻さない。resurrectが戻したペインに、正しい過去セッションを流し込むのが役割。
- resurrectの `last` ファイルが、再起動直前の各ペインの位置・cwd・タイトル・起動コマンドを持っている。Claudeが動いていたペインのタイトルは Claude が付ける会話タイトル（`aiTitle`）なので、`~/.claude/projects/<escaped-cwd>/*.jsonl` の `aiTitle` と突き合わせてセッションIDを逆引きする。
- macOSは他プロセスのenvを読めず、動作中ClaudeのセッションIDを外から直接取得できない。この `aiTitle` 照合が唯一の実用的な同定手段。
- 一覧に出す「ウィンドウ名」は表示補助で、`last` は index しか持たないため復元後のライブtmuxから引く。resume先の同定は index ベースの target で行うので、名前がずれても送信先は正しい。
- タイトルが `✳ Claude Code` のまま（要約未生成の新規セッション）だったペインや、同一タイトルが複数セッションに衝突したペインは特定不可。**スキップして一覧に報告する**（何も送らない）。

## 手順

1. **前提確認**: このスキルは **tmux内のペインから** 実行すること（`$TMUX_PANE` で自ペインを判定し、自分自身にはresumeを送らない）。まだレイアウトを戻していなければ、先に `Ctrl+F Ctrl+R`（tmux-resurrect restore）を実行するようユーザーに促す。

2. **dry-run で計画を表示**:
   ```bash
   python3 ${CLAUDE_SKILL_DIR}/restore.py
   ```
   出力の「resume 対象」と「スキップ」の一覧、および `last` の保存時刻をユーザーに見せる。保存が6時間以上前なら警告が出る（再起動直前に `Ctrl+F Ctrl+S` で保存し直したか確認する）。

3. **確認**: 一覧をユーザーに提示し、「この内容でresumeしてよいか」を1回だけ確認する。3個ずつ45秒間隔で開くので、対象が20個なら全部開くまで約5分かかる点も伝える。

4. **実行**: 承認されたら `--go` を付けて送信する。全組を送り終えるまで数分かかり Bash の2分のタイムアウトを超えるので、**Bash ツールの `run_in_background: true` で実行する**:
   ```bash
   python3 ${CLAUDE_SKILL_DIR}/restore.py --go
   ```
   各対象ペインへ `tmux send-keys` で `claude --resume <id>` を送り、Enterまで打つ。3個ずつ送り、組の間で45秒待つ。一度に全部を起動すると、各セッションの MCP サーバー（uvx・npx）が同時に立ち上がり、Spotlight やウイルス対策の走査も重なって Mac が数十分重くなるため。組の大きさと間隔は `--batch <個数>`・`--interval <秒>` で変えられる。終了通知が来たら、送信結果（✓／✗）をユーザーに報告する。

## 注意

- 送信先ペインは素のシェル（idle zsh）である前提。ユーザーの `@resurrect-processes` にclaudeが含まれておらず、resurrect復元後のペインはclaudeを自動起動しないことを前提にしている。もし対象ペインで既にclaudeが起動していると、send-keysがclaude入力欄に流れてしまうので、その場合はユーザーに知らせる。
- `last` のresurrect保存ディレクトリは `~/.local/share/tmux/resurrect` を優先、なければ `~/.tmux/resurrect` を見る。別の場所なら `--dir <path>` で渡せる。
- このスキルは冪等ではない。同じ対象へ二度 `--go` すると同じペインにもう一度 `claude --resume` を打ち込むので、一度実行したら再実行しない。
