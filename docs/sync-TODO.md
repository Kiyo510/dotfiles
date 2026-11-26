# dotfiles を最新化し、仕事用 PC と個人 PC で設定を同期する

仕事用 PC に溜まった変更を取り込み、管理対象を広げて、2 台の Mac で同じ設定を使えるようにする。リポジトリは公開なので、仕事固有の設定（社名・社内ホスト・社内リポジトリ・デプロイ手順）は git 管理外のローカルファイルに置き、公開側には汎用の設定だけを入れる。

## 決定事項

- 仕事固有の設定は git 管理外のローカルファイルに分ける。公開側は「あれば読み込む」だけにする
  - zsh: `zsh/local.zsh`（`.gitignore` 対象）を `config.zsh` の末尾で `[ -f ... ] && source`
  - Claude: `~/.claude/CLAUDE.company.md` を公開側の `CLAUDE.md` 末尾から `@` で import
  - Claude 設定: `~/.claude/settings.company.json` を base とマージ
- 個人 PC の状態は未確認。個人 PC では「自分の変更をコミット → `git pull --rebase`」で取り込む
- 管理範囲

  | 対象 | 方針 |
  |---|---|
  | zsh・vim・tmux・git・`.ideavimrc` | 継続 |
  | `Brewfile` / `Brewfile.work` | 共通と仕事用に分け、両方公開。社名が分かる tap だけローカルへ |
  | `~/.config/mise/config.toml` | 追加 |
  | `~/.config/karabiner/karabiner.json` | 入れない（既定値だけで同期する設定が無い。2026-11-25 に Step 3 で決定） |
  | `~/.config/alacritty/alacritty.toml` | 追加。`sync.sh` 方式からリンク方式へ |
  | `~/.config/nvim` | 別リポジトリのまま。対象外 |
  | VSCode | `vscode/sync.sh` で継続 |
  | `~/.claude` | 汎用のものだけ個別リンク |
  | Alfred | 外す（Alfred 本体の Sync folder を使う） |
  | `gh/hosts.yml`・`~/.ssh`・AWS 設定 | 入れない |

- リンクは `link.sh` を「対応表を宣言して順に張る」方式に書き直す。リンク先に実体があれば `*.bak-YYYYMMDD` に退避してから張る。何度流しても同じ結果にする
- `ZDOTDIR=$HOME/dotfiles` は変えない。生成物（`.zcompdump*`・`.zsh_sessions/`・`.zcompcache/`）は `.gitignore` で除外する。補完キャッシュは `cache-path` で `~/.cache/zsh/zcompcache` に移し、リポジトリ内に作らない
- push は全段階が終わってから、ユーザーの指示で 1 回だけ。push 前に仕事固有語のチェックを流す
- 仕事固有語のリストは `~/.dotfiles-private-words`（git 管理外、1 行 1 語）に置き、公開側のチェックスクリプトはそのファイルを読むだけにする。語そのものを公開リポジトリに書かない

## Step 1: 生成物を除外し、未コミットの差分を共通とローカルに振り分ける

既存の未コミット差分の振り分け:

| 変更 | 行き先 |
|---|---|
| `.gitconfig` の `insteadOf`（https → ssh） | 共通 |
| `.zshrc` の `asdf.sh` 読み込み削除 | 共通 |
| `git/ignore` の Claude local ファイル・`.tool-versions` | 共通 |
| `tmux` の extended-keys | 共通 |
| `config.zsh` の mise（nodebrew・nvm の無効化を含む）・asdf 0.16 対応（gRPC の `asdf where` のガードを含む）・`~/.local/bin`・Docker 補完・jump_middle と履歴削除の無効化・avr-gcc | 共通 |
| `config.zsh` の circleci 補完・gcloud・gh 補完・direnv | 共通。入っているときだけ読む（circleci・gh・direnv は `command -v`、gcloud は `brew` があり SDK の `.inc` ファイルがあるとき） |
| `config.zsh` 末尾のデプロイ用関数 3 つ | `zsh/local.zsh` へ移す |
| `vimrc` の SKK 辞書パス | 共通。macSKK の辞書があればそれ、なければ AquaSKK（`~/Library/Application Support/AquaSKK/SKK-JISYO.L`）を `filereadable()` で選ぶ |
| Alfred | `git rm -r --cached alfred` し、`.gitignore` に追加 |
| `vim/skk.sh`（未追跡・全行コメント） | 今回は触らない。Step 2 で link.sh を書き直すときに要否を決める |

**完了条件**

- `.gitignore` に `.zcompdump*`・`.zcompcache/`・`.zsh_sessions/`・`zsh/local.zsh`・`alfred/` が入っている
- `git status --short` に `??` の生成物が出ない
- `zsh/config.zsh` にデプロイ用関数が無く、`zsh/local.zsh` にある（`local.zsh` は追跡されていない）
- `zsh -i -c exit` がエラーを出さない。`circleci`・`gcloud` を PATH から外した状態（`env PATH=/usr/bin:/bin zsh -i -c exit` 等）でもエラーにならない
- `vim -c 'echo g:eskk#large_dictionary.path' -c q` が macSKK 側のパスを返す
- 仕事固有語チェック（Step 2 で作る。Step 1 時点では `{ git ls-files; git ls-files --others --exclude-standard; } | tr '\n' '\0' | xargs -0 command grep -IniFf ~/.dotfiles-private-words`）が 0 件。対象は公開される側（git 管理下と、ignore されていない未追跡ファイル）のテキストに限る。git 管理外の `zsh/local.zsh`・`alfred/` と、バイナリの偶然一致は対象外（2026-11-25 に決定）

**進み具合**: 完了（733c8e8〜2a9b5ad の 12 コミット。最後の実装コミットは 2a9b5ad）

申し送り:

- 仕事固有語チェックの `grep` は、Claude Code のシェルでは ugrep（`.gitignore` を尊重し、バイナリを除外）に置き換わる。素の grep で `.` を流すと、git 管理外の `zsh/local.zsh`・`alfred/` と、`alacritty/themes/images/*.png` のバイナリに当たる。Step 2 の `scripts/check-private-words.sh` は、対象を「`git ls-files` の追跡ファイルと、ignore されていない未追跡ファイル」に絞り、`grep -I` でバイナリを除く
- Alfred は今も `~/Library/Application Support/Alfred/prefs.json` の `current` が `~/dotfiles/alfred/Alfred.alfredpreferences` を指している。git 管理からは外したが、ファイルはリポジトリのディレクトリに残っている。Sync folder を別の場所へ移すのは Alfred の GUI で行う（未実施）
- `vim/skk.sh` は未追跡のまま。Step 2 で要否を決める

## Step 2: link.sh を対応表方式に書き直す

**完了条件**

- `link.sh` の冒頭に「リンク元（dotfiles 内）→ リンク先」の対応表が 1 か所にまとまっている
- 既存のリンク（`~/.zshrc`・`.zshenv`・`.zprofile`・`.vimrc`・`.gitcommit.vim`・`.tmux.conf`・`.ideavimrc`・`.manurc`・`.gitconfig`・`.commit_template`・`.git-templates`・`~/.config/git/ignore`・`~/.config/alacritty/themes`）がすべて表にある
- `~/.zcompdump` へのリンクは表に入れない（生成物のため）
- リンク先が実体ファイル・実体ディレクトリなら `*.bak-YYYYMMDD` に退避してからリンクする。既に正しいリンクなら何もしない
- `make deploy` を 2 回続けて流し、2 回目に変更・退避が 1 件も出ない
- 仕事固有語チェックを `scripts/check-private-words.sh` として用意し、`make check-private` で流せる。`~/.dotfiles-private-words` が無ければ警告して終了コード 1

**進み具合**: 完了（1df84c7・220d323）

申し送り:

- 仕様の外で足した挙動: `make deploy-dry-run`（`./link.sh --dry-run`）で何が起きるかを先に表示する。リンク先が別の場所を指すリンクなら、退避せずに張り直す。同じ日に退避先が既にあれば `.bak-YYYYMMDD.1` のように連番をずらす。リンク元が無ければ警告して飛ばす。語リストの場所は環境変数 `DOTFILES_PRIVATE_WORDS` で差し替えられる（テスト用）
- 語リストが無いとき、`scripts/check-private-words.sh` は 1 で終わる。`make check-private` 経由だと make が `Error 1` と表示し、make 自身は 2 で終わる（make の仕様）
- 仕事用 PC の `~` は 13 件とも既に正しいリンクだったので、退避は 0 件だった。退避と張り直しは一時ディレクトリを HOME にして確かめた
- 旧 link.sh が張った `~/.zcompdump` → `~/dotfiles/.zcompdump` のリンクは削除した（2026-11-25）。compinit は `$ZDOTDIR/.zcompdump` に書くので使われていなかった。リポジトリ内の古い `.zcompdump.LP*`（ホスト名・PID 付きの一時ファイル）も削除した
- `vim/skk.sh` は使っていないので削除した（未追跡だったのでコミットは無い）
- 仕事固有語チェックは `git ls-files -z` でファイル名を受け取る。日本語名のファイルが、エスケープされて対象から漏れないようにするため

## Step 3: mise・alacritty を取り込む（karabiner は外した）

**完了条件**

- `config/mise/config.toml`・`config/alacritty/alacritty.toml` が dotfiles にあり、Step 2 の対応表から `~/.config/...` にリンクされる
- `alacritty/sync.sh` と `make sync-alacritty` を削除し、リンク方式に一本化
- `mise ls` が取り込み前と同じ結果を返す
- ~~karabiner の取り込み・GUI での読み込み確認~~（2026-11-25 にユーザーの判断で karabiner を管理対象から外した）

**進み具合**: 完了（eb73e47・73c72d8。karabiner は df74bcd で取り込んだあと 1396a9b で外した）

申し送り:

- karabiner は一度ディレクトリごとリンクして取り込んだ（df74bcd）が、外した（1396a9b）。karabiner.json はキーボード種別 ANSI 以外すべて既定値で、`complex_modifications.rules` も空、仕事用 PC では常駐サービス（ログイン項目の Non-Privileged Agents・Privileged Daemons）が無効で 2025-05-21 から動いていない。ユーザーが「たいした設定をしていないなら外してよい」と判断した。`~/.config/karabiner` は実体のディレクトリに戻してある
- 今後 karabiner を取り込むなら、`karabiner.json` ではなく `~/.config/karabiner` ディレクトリをリンクする。公式ドキュメント（https://karabiner-elements.pqrs.org/docs/manual/misc/configuration-file-path/）がそう指示しており、`karabiner_cli --select-profile` で保存させると karabiner.json の inode が変わった（置き換え保存）ので、ファイル単位のリンクは外れる。Karabiner 15 は保存時に既定値と同じ項目を省くので、取り込んだファイルは保存のたびに縮む
- alacritty.toml は、`sync.sh` のリンクが外れて実体になっていた `~/.config/alacritty/alacritty.toml`（新しい書式の `[general]` の import・`[terminal.shell]`）の内容を採用した。個人 PC の Alacritty が古い版なら、この書式を読めない可能性がある
- テーマの submodule は `alacritty/themes` のまま動かしていない
- 仕事用 PC の退避は 3 件（`~/.config/alacritty/alacritty.toml.bak-20261125`・`~/.config/mise/config.toml.bak-20261125`・`~/.config/karabiner.bak-20261125/`）。消していない。karabiner の元の 8721 バイト版は `~/.config/karabiner.bak-20261125/` と `~/.config/karabiner/automatic_backups/karabiner_20261125.json` にある
- `mise ls` は取り込み前・リンク後・コミット後で同じ出力だった（evidence はセッションのスクラッチパッドにあり、リポジトリには残していない）

## Step 4: Brewfile を共通と仕事用に振り分ける

**完了条件**

- `brew bundle dump --file=-` の出力と既存 `Brewfile` の差分を、ユーザーとの対話で「共通／仕事用／不要」に振り分けた
- `Brewfile`（共通）と `Brewfile.work`（仕事用）がある。社名が分かる tap はどちらにも無い（必要ならローカルの `Brewfile.local`、`.gitignore` 対象）
- `make brew-bundle` は共通だけ、`make brew-bundle-work` は共通＋仕事用を入れる
- 両ファイルに `brew bundle check --file=... --no-upgrade` が通る（仕事用 PC で）。更新待ちは問わず、入っているかだけを見る（2026-11-25 にユーザーが決定）
- `brew bundle cleanup` はどこからも呼ばない

**進み具合**: 完了（534225d・78ce841）

申し送り:

- 振り分けは 2026-11-25 にユーザーと決めた。仕事用は mas のアプリ 2 つだけで（名前から勤務先が推せるので git 管理外の `Brewfile.local` に置いた）、aws 系・DB クライアント・Slack・PhpStorm なども共通に入れた。不要として外したのは、入っていない cask 5 つ（google-chat・lg-onscreen-control・mysqlworkbench・notion・pdfelement）、廃止・内蔵済み・中身の無い tap 10 個、nvm・nodebrew・python@3.9〜3.11・cmatrix・figlet・bison@2.7、npm の corepack
- VSCode 拡張は Brewfile から外し、`vscode/extensions`（`vscode/sync.sh`）に一本化した
- 社名が分かる tap は無かった。仕事用の mas のアプリ 2 つは `Brewfile.local` に置いた（仕事用 PC に作成済み）。`.gitignore` には入れてあり、`make brew-bundle-work` はあれば入れる
- Homebrew 7 は信頼していない tap の formula を読まないので、`brew bundle dump` に trivy・dockle・terraform・qmk の 2 つ・assume-role が出ない。Brewfile には手で足してある。新しい Mac で `brew bundle` がこれらを入れられるか（`brew trust <tap>` が要るか）は未検証
- 素の `brew bundle dump` は asdf の go シム（`~/.asdf/shims/go` が `asdf: not found`）で落ちるので、`--no-go` を付けて取った
- `trash` は `link: false` をやめ、dump どおり `trash-cli`（`link: true`）にした
- setup.sh は `DOTFILES_PROFILE=work` のとき `make brew-bundle-work`、それ以外は `make brew-bundle` を呼ぶ。Step 7 の README に書く
- `make brew-bundle` は既定で更新も入れる。2026-11-25 時点で約 50 件の更新が出ているので、流すとそれらが上がる

## Step 5: Claude Code の CLAUDE.md・スキル・agents・hooks・rules を汎用部分だけ取り込む

**完了条件**

- `claude/CLAUDE.md`（汎用）を `~/.claude/CLAUDE.md` にリンク。末尾に `@~/.claude/CLAUDE.company.md` の import がある
- 仕事向けの節（成果物の社内共有設定、ログ基盤のコスト規則、課題キーのリンク先の例など）は `~/.claude/CLAUDE.company.md`（実体・ローカル）へ移した
- `CLAUDE.company.md` が無い環境で import が空振りしてもエラーにならないことを確認した（確認方法と結果をここに追記）
- 自作スキルのうち汎用のものを `claude/skills/<名前>/` に置き、`~/.claude/skills/<名前>` へ 1 個ずつリンク。仕事用スキルは `~/.claude/skills` に実体のまま残す
- 仕事固有語を例に含む汎用スキル・agents・hooks・rules は、例を一般化してから公開側へ入れた
- `~/.agents/skills` 由来（外部インストール）のスキルは取り込まず、入れ直すコマンドを `setup.sh` に書いた
- `*.bak-*` ファイルは取り込まない
- `make check-private` が 0 件

import の空振りの確認（2026-11-25、Claude Code 2.1.332）:

- 公式ドキュメント（context7 の `/websites/code_claude`、memory のページ）には、`@path` の import・`@~/...` のホーム相対パス・外部 import の承認ダイアログの記述はあるが、import 先が無いときの挙動は書かれていない
- 一時 HOME で試そうとしたが、認証情報が見つからず `Not logged in` で止まった。API キーは扱わない方針なので、この方法はやめた
- 代わりにプロジェクト単位で試した。信頼済みの `~/dotfiles/.tmp-importtest-missing/CLAUDE.md` に、合言葉その1・存在しない `@~/.claude/CLAUDE.company-nonexistent-test.md`・存在する `@./present.md`（合言葉その2）を書き、`claude -p` で合言葉を聞いた。2 つとも答え、終了コード 0、エラー・警告も出なかった。存在しない import を外した対照も同じ結果だった（スクラッチパッドに置いた CLAUDE.md は、対照でも読まれなかった。置き場所が原因で、import の空振りとは関係ない）
- ユーザー単位でも試した。リンクを張り替えたあと、`~/.claude/CLAUDE.company.md` がある状態と、一時的に別名にした状態で、`~/dotfiles` から `claude -p` を流した。ある状態では公開側の節（シェル）と company 側の節（アーティファクトの共有）の両方が読まれた。別名にした状態では company 側の節だけが無くなり、エラーは出ず、終了コードは 0 だった。どちらの状態でも、スキル（汎用 7 個・仕事用・外部のもの）とエージェント 3 つは一覧に出た

**進み具合**: 完了（1e57343・1256e29・8048afd・a36aab8）

申し送り:

- 振り分けは 2026-11-25 にユーザーが承認した。汎用で取り込んだのは CLAUDE.md・agents 3 つ（Explore・spec-verifier・evidence-verifier）・hooks 3 つ（guard-edits・metrics-report・todo-context）・rules/tdd.md・スキル 7 つ（cloudwatch-logs-cost・logical-commits・mac-library-cleanup・restore-claude-tmux・skill-review・spotlight-reindex-fix・squash-commits）
- 仕事用として `~/.claude` に実体のまま残したもの: `CLAUDE.company.md`（新規）・`rules/` の仕事用ファイル（tdd.md から切り出した、共有テスト用 DB と stop-verify の部分。新規）・`hooks/stop-verify.sh`・`hooks/skill-addendum.sh`・仕事用のスキル（名前は公開側に書かない）。`skills/synced/`（claude.ai からの同期）・`.idea/`・`agents/` の `.bak-*` は取り込んでいない
- CLAUDE.md の「CloudWatch Logs の取得は費用を抑える」節は company 側へ移した。スキル cloudwatch-logs-cost は汎用として公開側にある（ユーザーの判断）
- evidence-verifier は `tools:` を列挙せず、`disallowedTools: Write, Edit, NotebookEdit` にした。接続されている Slack・Jira・Confluence の MCP をそのまま引き継ぎ、MCP が無ければ「照合できない（MCP が未接続）」として導入を促す（ユーザーの希望）。社名入りの MCP サーバー名を公開側に書かないため
- spotlight-reindex-fix の優先ファイル（仕事で毎日使うファイル）は公開側に書かず、ローカルの `~/.config/spotlight-priority-files`（1 行 1 パス）から読むようにした。仕事用 PC には作成済み。無ければ優先取り込みは何もしない。照合でこの漏れが見つかった（語リストに無い語で、`make check-private` では拾えなかった）ので、`~/.dotfiles-private-words` に語を足した
- logical-commits の「テスト用 DB を共有している」手順は、公開側では環境を問わない書き方にし、具体的な確かめ方は `~/.claude/rules/` の環境用ファイルに任せた
- 置き換え前の実体 15 件は `~/.claude-backup-20261125/` に同じ構成で退避した（`~/.claude` の中に `.bak-*` を残すと、スキルやエージェントを二重に読み込むおそれがあるため、link.sh の退避ではなく手で移した）。消していない
- 外部スキル（`~/.agents/skills`、mattpocock/skills の 14 個と coji/natural-japanese）は `setup.sh` が `npx skills add ... -g -a claude-code -y` で入れ直す。`~/.claude/skills` からリンクされていなかった find-skills は入れない。新しい Mac で実際に流しての確認はしていない
- Step 6 への申し送り: 今の `settings.json` の hooks は `stop-verify.sh`（仕事用）を Stop に登録している。base settings には入れず、company 側に置く。guard-edits.sh・todo-context.sh は汎用なので base でよい。skill-addendum.sh は settings.json から呼ばれていない
- 既存の問題（今回は直していない）: `setup.sh` は git 管理外にした `alfred/sync.sh` を source しているので、新しい Mac では止まる。Step 7 で直す

## Step 6: settings.json を base とローカルのマージで生成する

**完了条件**

- 着手前に、ユーザー単位の `~/.claude/settings.local.json` が現行版の Claude Code で読まれるかを公式ドキュメントで確認し、結果をここに書いた。読まれるならそちらで分け、以下の jq マージは不要
- （マージ方式の場合）`claude/settings.base.json`（汎用・公開）と `~/.claude/settings.company.json`（ローカル）を `make claude-settings` が jq で深くマージし、`~/.claude/settings.json` を実体で書き出す。絶対パスは `$HOME` から展開する
- `make claude-settings-diff` が、現在の `~/.claude/settings.json` と生成結果の差分を表示する
- （ユーザーの承認で追加）statusline-command.sh を `claude/` に取り込み、link.sh の対応表から `~/.claude/statusline-command.sh` へリンクする
- 生成した settings.json で Claude Code が起動し、`/model` 等の表示が生成前と同じ
- base に仕事用のマーケットプレイス・プラグイン・`autoMode.environment` が入っていない

ユーザー単位の `settings.local.json` の確認（2026-11-25、Claude Code 2.1.332）:

- 公式ドキュメント（context7 の `/websites/code_claude`。permissions のページの "When your local settings file needs trust"）に、`~/.claude/settings.local.json` は local scope なので、ホームディレクトリそのもので起動したセッションでしか読まれない、全プロジェクトに効かせるなら `~/.claude/settings.json` に書く、とある。settings のページのスコープ表も、local は `.claude/settings.local.json`（プロジェクト単位）だけを挙げている
- 実際に試した。`~/.claude/settings.local.json` に `{"model":"haiku"}` だけを書き、`claude -p "say ok" --output-format json` の `modelUsage` を見た。`~/dotfiles` で起動すると `claude-opus-5-5`（読まれない）、`~` で起動すると `claude-haiku-5-5`（読まれる）。試したファイルは消した
- 読まれないので、jq マージ方式にした（ユーザーが選択）

**進み具合**: 完了（024d17c・d8f0b58）

申し送り:

- 振り分けは 2026-11-25 にユーザーが承認した。base: env・WebSearch／WebFetch の allow・mylogin を守る deny 3 行・git の ask・model・git 確認のインラインフック・guard-edits・todo-context・statusLine・公式プラグイン 3 つ・alwaysThinkingEnabled 等の表示設定。company（`~/.claude/settings.company.json`、作成済み）: 仕事用スキルの allow・deny、Stop の stop-verify、仕事用のマーケットプレイスとプラグイン、`autoMode.environment`
- マージ（`scripts/claude-settings.sh`）は、オブジェクトを再帰、配列を base の後ろに company を連結（重複は除く）、スカラーは company が勝つ。jq の `*` は配列を上書きするので使っていない。company が無ければ base だけで生成する
- base に絶対パスは無い。コマンドは `"$HOME/..."` と書き、実行時にシェルに展開させる（既存のフックと同じ書き方。生成時の置換はしていない）
- statusline-command.sh を `claude/` に取り込み、link.sh でリンクした。元の実体は `~/.claude-backup-20261125/statusline-command.sh` に移した
- 仕様の外で足した挙動: 生成結果が今のファイルと同じなら何もしない。違えば元のファイルを `~/.claude` の外の `~/.claude-backup-YYYYMMDD/` に移してから書く（同名があれば `.1`・`.2` と連番）。入力・出力・退避先は環境変数 `CLAUDE_SETTINGS_BASE`・`CLAUDE_SETTINGS_COMPANY`・`CLAUDE_SETTINGS_OUT`・`CLAUDE_SETTINGS_BACKUP_DIR` で差し替えられる（試験用）。`--diff` はキーの順序を無視して値の違いだけを見る
- 仕事用 PC では、生成前との差分は statusLine の 1 行（絶対パス → `$HOME`）だけだった。置き換え前の settings.json は `~/.claude-backup-20261125/settings.json` にある。消していない。生成した settings.json は最初 600 になっていたので 644 に戻し、スクリプトも 644 で書くよう直した
- 生成前後に `claude -p`（`--output-format stream-json --debug hooks`）で、Bash を 3 本（echo・`git commit --dry-run`・`my_print_defaults`）試させて比べた。モデル（claude-opus-5-5）・PreToolUse の 2 本と Stop の stop-verify が動いた回数・拒否された 2 本・スキル数・エージェント・プラグインの顔ぶれが同じだった。違いはプラグインの並び順だけ（base の後ろに company を足すため）。statusLine は、生成後のコマンドに JSON を渡して生成前と同じ出力になることを確かめた。対話画面の `/model` 表示は見ていない
- Step 7 への申し送り: `/config`・`/model`・プラグインの有効化などを画面から変えると、生成した settings.json に直接書かれ、次の `make claude-settings` で消える。README に「先に `make claude-settings-diff` で確かめ、残したい変更は base か company に移す」と書く。`setup.sh` からはまだ `make claude-settings` を呼んでいない

## Step 7: 個人 PC での反映手順を README に書く

**完了条件**

- README に、新しい Mac と既存の個人 PC それぞれの手順がある（`git status` 確認 → 自分の変更をコミット → `git pull --rebase` → `make deploy` → `make claude-settings` → `make brew-bundle`）
- ローカルファイル（`zsh/local.zsh`・`CLAUDE.company.md`・`settings.company.json`・`~/.dotfiles-private-words`）の役割と、無くても動くことが書いてある
- AquaSKK の辞書パスが個人 PC の実際の場所と合っているかを確かめる手順がある
- push はユーザーの指示を受けてから。push 前に `make check-private` が 0 件

2026-11-25 にユーザーの指示で足した条件:

- README に `DOTFILES_PROFILE=work` のとき `make brew-bundle-work` になることが書いてある
- ローカルファイルの表に `~/.config/spotlight-priority-files`・`Brewfile.local` も入っている。社名・社内ホスト・社内スキル名を README に書かない
- Step 6 の申し送りの注意（画面から変えた設定は生成した settings.json に書かれ、次の `make claude-settings` で消える。先に `make claude-settings-diff`、残す変更は base か company へ）が README にある
- `setup.sh` が git 管理外の `alfred/sync.sh` を source しない。Alfred の Sync folder を GUI で移す手順が README にある。既存 PC では `git pull --rebase` で追跡を外した `alfred/` が作業ツリーから消えるので、pull より前に移す
- `setup.sh` は `~/.claude/settings.json` が無いときだけ `make claude-settings` を流し、あるときは `make claude-settings-diff` を表示して案内するだけ（ユーザーが選択）。jq が無ければ生成せず案内だけを出す
- 未確認の点のラベルは、ユーザーの指示の言葉どおり【未確認】にする（CLAUDE.md の【未検証】は調査報告のラベルなので、README には当てない）
- 未検証の点（新しい Mac での `brew trust` の要否、`npx skills add` の入れ直し、Alacritty の新しい書式を個人 PC の版が読めるか）が README に「未確認」と分かる形で残っている
- README の構成はユーザーが承認した（8 節）。文体は CLAUDE.md の日本語の規則に従う

**進み具合**: 完了（83265a6・21bd4bb・cb283c4）

申し送り:

- 照合は 1 回目が FAIL（既存 PC の手順に Alfred の退避が無い）、直して 2 回目が PASS。alfred/ は Step 1 で追跡を外したので、既存 PC で `git pull --rebase` すると作業ツリーから消える。旧 `alfred/sync.sh` は Alfred の設定フォルダを `~/dotfiles/alfred` へのリンクにしていたので、README では pull の前に写しを取り、Sync folder を外へ移す手順にした
- 承認した構成に無い手作業を 2 つ README に足した。setup.sh は submodule を取らない（clone に `--recursive` が無い）ので、SSH 鍵を登録してから `git submodule update --init`（`.gitconfig` が https を ssh に書き換えるため）。Node は mise で入れるので setup.sh の時点では npx が無いことが多く、`mise install` のあと npx の 2 行を手で流す
- 仕事用 PC の macOS には `/usr/bin/jq` があった。新しい Mac で brew より前に jq があるかは分からないので、setup.sh は jq が無ければ案内だけにした
- 照合で見つかった既存の問題を、ユーザーの指示で直した（47c7737）。setup.sh は Homebrew を入れたあと `.zprofile` に `brew shellenv` を書き足すだけで、今のシェルでは eval していなかったので、新しい Mac では直後の `make brew-bundle` が brew を見つけられずに止まっていた。今は `/opt/homebrew`・`/usr/local` の brew を探して eval し、PATH に無いが入っているときは入れ直さない。`~/.zprofile`（`zsh/.zprofile` へのリンク）への追記はやめた。`zsh/.zprofile` は既に `brew shellenv` を読んでいる。brew の部分だけを抜き出し、`env -i PATH=/usr/bin:/bin` で試した。直す前はインストール直後に終了コード 1、直したあとは brew が見つかった。インストーラを偽物に差し替え、「入れてから見つける」「入れても見つからない（終了コード 1）」の分岐も確かめた。本物の新しい Mac では試していない

## Step 8: CI を今の形のまま直し、setup.sh が新しい Mac で最後まで流れるようにする

2026-11-26 にユーザーが「CI の修正・追加は不要か」と聞き、調べた結果をもとに方針を選んだ。CI は案 B「今の形のまま直す」（setup.sh を丸ごと流す）。setup.sh は 3 点を直す。

**完了条件**

- `.github/workflows/macos.yml` の `runs-on` が、廃止された macos-13 ではなく、今あるイメージ（macos-15）になっている
- `actions/checkout`・`actions/cache` が Node 24 で動く版（checkout v7・cache v6）になっている
- キャッシュするパスが Apple シリコンの Homebrew（`/opt/homebrew`）になっている
- CI が checkout した版で setup.sh を流す（GitHub から master を clone し直さない、master に切り替えて pull しない）。`setup.sh` は `DOTFILES_NO_UPDATE=true` のとき更新を飛ばし、未設定なら従来どおり master に切り替えて pull する
- `HOMEBREW_BUNDLE_*_SKIP` の名前が今の Brewfile にある名前になっている
- `setup.sh` が `vscode/sync.sh`・`asdf/go/sync.sh` を source せず、別のプロセスで流す。`vscode/sync.sh` は `vscode/` の中の settings.json・keybindings.json・extensions を使う。`asdf/go/sync.sh` は asdf に go が無ければ飛ばし、setup.sh を止めない
- `git/sync.sh` を消し、setup.sh から呼ばない（link.sh の対応表が同じリンクを張る）
- Brewfile の公式でない tap 5 つに `trusted: true` が付いている。README の「brew trust が要るか」の【未確認】を、確かめた結果に書き換えた
- 一時 HOME で、CI と同じ形（`~/dotfiles` を checkout 先へのリンクにし、`DOTFILES_NO_UPDATE=true`、`SKIP_BREW_BUNDLE=true`）で setup.sh が終了コード 0 で最後まで流れる
- `make check-private` が 0 件
- 実際の GitHub Actions での実行は push のあとでしか確かめられない。push はユーザーの指示を待つ

**進み具合**: 完了（b1ff68d・ecc3887・5c2a684・00a5a8b・eb4fac1・f1792be・995b790）

申し送り:

- 仕様を書く前に 4 コミット（b1ff68d〜00a5a8b）を積み、あとから仕様を書いて、全体をまとめて照合した（PASS）。順番が逆だった
- 調べた結果（2026-11-26）: Actions の実行履歴は 0 件で、origin への最後の push は 2024-04-02。macos-13 イメージは 2025-12-04、macos-14 は 2026-11-02 に廃止され、今の macos-latest は macos-26 を指す。checkout@v4・cache@v4 は node20 で、Node 20 は 2026-09-23 にランナーから外れた。根拠は GitHub の changelog（2025-09-19 macos-13、2026-09-24 Node 20、2026-10-01 macos-14）と、`gh api` で読んだ各 action の action.yml
- 仕様の外で変えたこと: 「Remove existing symlinks」（Intel の `/usr/local/bin`）とコメントアウトされていた zsh の読み込みテストを消した。キャッシュは `restore-keys` を外し、キーに `runner.arch` を足し、`hashFiles('Brewfile')` にした。キャッシュは「Brewfile が同じなら brew bundle を飛ばす」目印としてだけ効く（ヒットしても Cellar を戻すだけで、リンクはしない）。`/opt/homebrew/Cellar` は大きいので、リポジトリのキャッシュ上限（10 GB）に当たるかは push 後に見る
- Homebrew 7.0.16 は公式でない tap の信頼が既定で必須（`HOMEBREW_REQUIRE_TAP_TRUST` の既定値が true）。仕事用 PC でも信頼済みの tap は 0 件で、`brew info aquasecurity/trivy/trivy` は拒否された。一時 Brewfile（tap 1 つと assume-role）で `brew bundle --no-upgrade` を流し、trust.json に `remind101/formulae` が登録され、そのあと `brew info` が通るのを確かめた。手元の trust.json にはこの 1 件が残っている。未導入の formula を新しい Mac で入れる場面は試していない
- 一時 HOME で setup.sh を CI と同じ形で通した。`defaults`・`killall`・`npx`・`code`・`asdf` はスタブ、brew bundle は `SKIP_BREW_BUNDLE=true` で飛ばした。ランナー上で `killall Dock` などが通るか、brew bundle が全部入るか（時間・容量を含む）は push 後に CI で見る
