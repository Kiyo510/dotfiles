# dotfiles を「インストーラ 1 本・パッケージ一覧 1 つ・リンク表 1 つ」に絞る

今の型（Brewfile＋mise＋自前のリンク表＋setup.sh）は残し、複雑さの原因を外して setup.sh を 513 行（2026-11-28 時点）から減らす。当初の目安は 250 行前後だったが、Step 6 を終えた時点で 359 行、残りの削減は Step 9 の移行ガード（約 36 行）だけで、全段階を終えても 320 行前後になる見込み【推論: `wc -l setup.sh` と移行ガードの行数から】。chezmoi・nix-darwin には乗り換えない。2026-11-28 の調査（公開されている dotfiles、chezmoi と mise の公式ドキュメント、比較記事）で決めた。

## 決定事項: 道具は替えず、複雑さの原因を 3 つ外す

| # | 決めたこと | 理由 |
|---|---|---|
| 1 | chezmoi・nix-darwin・stow には乗り換えない | chezmoi は既定がコピーで、Claude Code が `~/.claude/skills` をその場で直す今の運用と合わない。nix-darwin は 2 台には重い。乗り換えても下の 3 つの原因は消えない |
| 2 | `.gitconfig` の https→ssh の一括書き換え（`insteadOf`）を `pushInsteadOf` に替える | `GIT_CONFIG_GLOBAL=/dev/null` の回避（setup.sh 8 か所・`.zshrc` 1 か所）と、brew bundle と link の順序の縛り、submodule の分岐がこれから来ている |
| 3 | asdf をやめ、go と Go のツールを mise に移す | mise は `core:go` と go バックエンド（`"go:<モジュール>" = "<版>"`）を持つ。管理する道具が 1 つ減る |
| 4 | Alfred は dotfiles で扱わず、Sync folder もやめる（cask で入れるだけ）。移行ガードだけは、古い個人 PC を片付けるまで残す | 2026-11-29 に決めた。Alfred 公式の Mac 間の同期は Sync folder だけで、2 台とも Powerpack が要る。公式ヘルプには macOS 27 で Google Drive などが `Alfred.alfredpreferences` を tar にまとめる注記がある。有名な dotfiles（mathiasbynens・holman・thoughtbot・paulirish・driesvints）はどれも Alfred を扱っていない。git で管理していた設定はウェブ検索・見た目・ブックマーク・テーマの 4 種類だけで、新しい Mac で手で設定し直せる量。移行ガードは、Alfred の設定が `~/dotfiles/alfred` を指したままの古い個人 PC を pull から守るために要る |
| 5 | `mise bootstrap`／`mise dotfiles` には今は移らず、2027 年半ばに一時 HOME で試す | 正式版になって間もない（2026-07。第三者のブログのみ）。cask・mas の状態を mise が独自に持つ、置き換えたファイルを退避しない、などの不安が残る |
| 6 | push はユーザーの指示で行う。段階ごとに push して CI を確かめるので、全段階の終わりは待たない。push の前に `make check-private` を 0 件で通す | CLAUDE.md の Git 運用に合わせる。段階ごとに CI で確かめるほうが、壊れた段階を絞りやすい |

各段階で README の該当箇所も同じコミットで直す（setup.sh の手順・止まる場面・ローカルファイルの表）。

## Step 1: 使われていない設定を消す

振る舞いを変えない片付けだけを行う。rbenv（`zsh/config.zsh:20-21`）は `~/.rbenv` が残っていて使っているか分からないので、この段階では触らない。

消すもの:

- `test_password.txt`（空のファイル）
- `zsh/config.zsh:26` の `dumpmonita` と、`zsh/.manurc` の `dumpmonita`・heroku・ichirou の行（12・21〜23 行目）
- `zsh/.zprofile:21-22` の `EDITOR='nano'`・`VISUAL='nano'`（`zsh/config.zsh:165` で `code` に上書きしている）
- `zsh/config.zsh:184` の avr-gcc@8 の PATH
- `.zshrc:15` の `fpath+=${ZDOTDIR:-~}/.zsh_functions`（そのディレクトリが無い）
- `compinit` の 2 回目（`zsh/config.zsh:192-193`）。Docker の補完の `fpath=(~/.docker/completions $fpath)` は、1 回目の `compinit`（141 行目）より前に移す
- `setup.sh:495` の `# source "$PROJECT_ROOT/vim/skk.sh"`、`Makefile:70-72` のコメントアウトした shellcheck、`zsh/config.zsh`・`zsh/plugins.zsh` の中でコメントアウトしたままのブロック（nvm・nodebrew・peco の履歴検索・jump_middle・失敗したコマンドを履歴から消す処理。peco の履歴検索は `plugins.zsh` にあった）

**完了条件**

- 上の行がすべて無い（`grep -nE 'dumpmonita|avr-gcc|zsh_functions|skk.sh|nano' zsh/ .zshrc setup.sh Makefile -r` が 0 件）
- `grep -c compinit zsh/config.zsh` で `compinit` を呼ぶ行が 1 つだけ
- `zsh -i -c 'echo ok'` がエラー無しで `ok` を出し、`zsh -i -c 'echo $EDITOR'` が `code`
- `make deploy-dry-run` が「変更 0 件」
- CI（`.github/workflows/macos.yml`）が通る

**進み具合**: 完了（[054330e](https://github.com/Kiyo510/dotfiles/commit/054330e)・[fede973](https://github.com/Kiyo510/dotfiles/commit/fede973)）。grep 0 件・`compinit` 1 行・`zsh -i` で `ok` と `code`・`make deploy-dry-run` の「変更 0 件」は手元で確認済み。CI は [macos #46157287476](https://github.com/Kiyo510/dotfiles/actions/runs/46157287476)（c5afe55 の push、2026-11-28）で通った。Docker Desktop を更新すると、`config.zsh` の末尾に 2 回目の `compinit` を足し直すことがある【未検証】ので、そのときは消す。

## Step 2: link.sh の Claude Code のファイルを glob で回す

スキル・agent・hook を足すたびに `link.sh` の `LINKS` を直さずに済むようにする。`claude/skills/*`・`claude/agents/*`・`claude/hooks/*`・`claude/rules/*` は、ディレクトリの中身を glob で集めて `$HOME/.claude/<同じ相対パス>` へ 1 つずつ張る（スキルはディレクトリごと、ほかはファイルごと）。`claude/CLAUDE.md` と `claude/statusline-command.sh` は今のまま表に書く。仕事用のファイルは `~/.claude` に実体のまま置く方針を変えないため、`~/.claude/skills` などのディレクトリ自体はリンクにしない。

**完了条件**

- `link.sh` の `LINKS` に `claude/skills/`・`claude/agents/`・`claude/hooks/`・`claude/rules/` で始まる行が無い
- 今の環境で `make deploy-dry-run` が「変更 0 件」（張る先が今と同じ）
- 一時ディレクトリに `claude/skills/dummy/SKILL.md` を足して `./link.sh --dry-run` を流すと、`~/.claude/skills/dummy` へのリンクが表示される（確かめたら消す）
- CI が通る

**進み具合**: 完了（[e73199b](https://github.com/Kiyo510/dotfiles/commit/e73199b)）。`LINKS` に `claude/skills/`・`agents/`・`hooks/`・`rules/` の行が無いこと（grep 0 件）、`make deploy-dry-run` の「変更 0 件」、一時ディレクトリのコピーに dummy スキルを足した dry-run で `~/.claude/skills/dummy` へのリンクが出ることは手元で確認済み（dummy は確かめたあと消した）。空の HOME で dry-run すると、`~/.claude` の下に張るのは dummy を除いて 16 件で、消した表の行と同じ顔ぶれだった。spec-verifier は CI 以外を実装済みとした。CI は [macos #46157287476](https://github.com/Kiyo510/dotfiles/actions/runs/46157287476) で通り、`check-second-run.sh` の「link.sh が変更 0 件」も OK だった。

## Step 3: https→ssh の一括書き換えをやめ、push だけ ssh にする

`.gitconfig` 末尾の `[url "ssh://git@github.com"] insteadOf = https://github.com` を `[url "git@github.com:"] pushInsteadOf = https://github.com/` に替え、末尾に `[include] path = ~/.gitconfig.local` を足す。取得は https、push は ssh になる。仕事の private リポジトリを ssh で取る設定（社名の org に絞った `insteadOf`）は、git 管理外の `~/.gitconfig.local` に置く。

そのうえで回避を外す。

- `setup.sh` の `GIT_CONFIG_GLOBAL=/dev/null`（8 か所）と `.zshrc:4` の 1 か所
- submodule を ssh か https で取り分ける分岐（`setup.sh:299-310`）。`git submodule update --init` 1 本にする
- brew bundle を link.sh より前に流す理由のコメント（`setup.sh:171-173`）。順序はそのままでよい
- README の「仕事固有の設定」の表に `~/.gitconfig.local` を足し、`scripts/doctor.sh` の work のときに確かめるファイルにも足す

注意: `~/dotfiles` の origin は `ssh://git@github.com/Kiyo510/dotfiles.git` なので、この段階の影響を受けない。https で clone した仕事のリポジトリは、`~/.gitconfig.local` を置くまで取得が https になり、認証で落ちることがある【未検証】。

**完了条件**

- `grep -rn GIT_CONFIG_GLOBAL setup.sh .zshrc` が 0 件
- `git config --get-regexp '^url\.'` が `pushInsteadOf` の 1 行だけ（`~/.gitconfig.local` の分を除く）
- 仕事用 PC で `~/.gitconfig.local` を置いたあと、仕事の private リポジトリで `git fetch` が通る（ユーザーが手で確かめる）
- master への push で流れる CI（2 回目に更新を通す）が通る。PR の CI だけでは更新を通らないので、push の後に確かめる

**進み具合**: 完了（[09a8036](https://github.com/Kiyo510/dotfiles/commit/09a8036)）。`GIT_CONFIG_GLOBAL` の grep 0 件、`git config --get-regexp '^url\.'` が `.gitconfig` の `pushInsteadOf` 1 行と `~/.gitconfig.local` の 1 行だけ、`make deploy-dry-run` の「変更 0 件」、`make check-private` の 0 件は手元で確認済み。仕事用 PC には 2026-11-28 に `~/.gitconfig.local`（仕事の org に絞った `insteadOf`）を置き、仕事の private リポジトリを https の URL で `git fetch` すると ssh に書き換わって通ることを確かめた。手元の clone の origin はどれも ssh の URL で保存されているので、`insteadOf` を外しても取得は変わらない。個人 PC で private リポジトリを https の URL で取るものがあるかは確かめていない【未検証】。CI は master への push で流れた [macos #46157287476](https://github.com/Kiyo510/dotfiles/actions/runs/46157287476) で通り、2 回目の「更新（git fetch と rebase）が止まらずに流れた」も OK だった。

## Step 4: asdf をやめ、go と Go のツールを mise に移す

`config/mise/config.toml` の `[tools]` に `go = "1.26.11"` と、`asdf/go/go_tool.txt` の 4 つを `"go:<モジュール>" = "<版>"` で足し、`disable_tools = ["go"]` を消す。`[env]` に `GOTOOLCHAIN = "local"` を置き、mise が選んだ go を使わせる（mise 公式の Go のページの推奨）。

消すもの:

- `asdf/` の 3 ファイルと、`link.sh` の `asdf/.tool-versions` の行。`~/.tool-versions` のリンクも消す（mise は `~/.tool-versions` も読むため、残すと二重に効く）
- `setup.sh:354-370` の asdf の処理
- `zsh/config.zsh:186-188`（asdf の shims）と `196-198`（`asdf where golang`）
- `Brewfile` の `brew "asdf"`
- `git/ignore` 末尾の `.tool-versions` は、プロジェクトの `.tool-versions` を無視するためのものなので残す

Go のツールの版を `latest` にするか固定するかは、この段階で決める。固定すれば `scripts/check-second-run.sh:14` で判定から外している「Go のツールは毎回流す」を外せる。`latest` のとき mise が毎回取りに行くかは確かめていない【未検証】。

**完了条件**

- `grep -rln asdf --exclude-dir=.git --exclude-dir=docs .` が `git/ignore` 以外に何も出さない（README の手順からも消えている）
- 新しいシェルで `which go` が mise のパス、`go version` が 1.26.11、`which air dlv reviewdog vegeta` がすべて見つかる
- CI が通る。版を固定したなら、`check-second-run.sh` の Go のツールの除外も外して通る

**進み具合**: 完了（[a62d7e6](https://github.com/Kiyo510/dotfiles/commit/a62d7e6)）。Go のツールの版は固定に決めた（air 1.67.4・dlv 1.27.2・reviewdog 0.21.3・vegeta 12.13.0。上げるときは `mise outdated --bump` で見て `config/mise/config.toml` を直す）。`check-second-run.sh` の Go のツールの除外も外した。vegeta は `go_tool.txt` の旧パス `github.com/tsenart/vegeta` だと v12.7.0+incompatible で止まるので、メジャー版のパス `github.com/tsenart/vegeta/v12` で書いた。次のことは手元で確認済み。asdf の grep は `git/ignore` だけを出す。`~/.tool-versions` のリンクは消した。新しいログインシェル（`env -i ... zsh -l -i -c`）で go・air・dlv・reviewdog・vegeta がすべて `~/.local/share/mise/installs` の下に見つかり、`go version` は 1.26.11、`GOTOOLCHAIN=local`。`mise install` の 2 回目は「installed 0 tools」で、`make deploy-dry-run` は「変更 0 件」。spec-verifier は CI 以外を実装済みとした。CI は master への push（[28e0dcf](https://github.com/Kiyo510/dotfiles/commit/28e0dcf)）で流れた [macos #46217767726](https://github.com/Kiyo510/dotfiles/actions/runs/46217767726) で通った。1 回目の `mise install` は go と Go のツール 4 つを含む 7 つを入れ（64.2 秒。Go のツールのビルドは 1 つ 49〜57 秒）、2 回目は「installed 0 tools · 7 already installed」だった。Go のツールの除外を外した `check-second-run.sh` は 6 項目すべて OK で「2 回目に変化はありませんでした」。`Brewfile` に残っていた `brew "vegeta"` は二重に入るので消し、mise に寄せた（[06ffea8](https://github.com/Kiyo510/dotfiles/commit/06ffea8)）。手元の Homebrew の vegeta も外し、`which -a vegeta` が mise のものだけになることを確かめた。2026-11-30 に `[env]` の `GOTOOLCHAIN = "local"` をやめ、Go の既定（auto）に戻した。tools/toggle-tool は git で管理する `.tool-versions` が go 1.24.4 を、go.mod が 1.25.0 以上を指していて、local では「go.mod requires go >= 1.25.0」で `go build` が止まった。auto に戻すと go 1.25.0 に切り替わって通った。mise 公式の Go のページは local を「mise が選んだ版と違う版が見えるとき」の設定として載せていて、常に置けという推奨ではなかった。この変更（[c0e0711](https://github.com/Kiyo510/dotfiles/commit/c0e0711)）は master への push（[658f81d](https://github.com/Kiyo510/dotfiles/commit/658f81d)）で流れた [macos #46343899877](https://github.com/Kiyo510/dotfiles/actions/runs/46343899877) で通り、`check-second-run.sh` は 6 項目すべて OK だった

## Step 5: SSH 鍵の作成と登録を gh に任せる

`gh auth login -p ssh` は、鍵が無ければ作成とアップロードを提案する（`gh auth login --help`）。今の `setup.sh` は `--skip-ssh-key` を付けたうえで、同じことを自前で行っている（`setup.sh:255-280`）。`ssh-keygen` と `gh ssh-key add` の部分（`register_ssh_key` と `setup_github_ssh` の大半）を、`gh auth login -h github.com --web -p ssh` 1 本に置き換える。

`~/.ssh/config` の `UseKeychain`・`AddKeysToAgent` を書き足す処理（`ensure_ssh_config`）と `ssh-add --apple-use-keychain` は、gh がしないので残す。gh が作る鍵のファイル名・パスフレーズの聞き方・ログイン済みで鍵が無いときの挙動は確かめていない【未検証】ので、先に一時 HOME で `gh auth login` を流して確かめてから書き換える。

**完了条件**

- `setup.sh` に `ssh-keygen` と `gh ssh-key add` が無い
- 一時 HOME（鍵なし・gh 未ログイン）で setup.sh の SSH の部分を流すと、`~/.ssh/id_ed25519` ができ、`ssh -T git@github.com` が通る（ユーザーが端末で確かめる。確かめたあと、GitHub に登録した試験用の鍵を消す）
- 端末でないとき（CI）は今と同じく飛ばし、CI が通る

**進み具合**: 完了（[903c35d](https://github.com/Kiyo510/dotfiles/commit/903c35d)）。gh の挙動は、書き換える前に cli/cli v2.103.3 のソースで確かめた（`pkg/cmd/auth/shared/login_flow.go:156-205`・`pkg/ssh/ssh_keys.go:51-83`）。鍵は `~/.ssh/id_ed25519`（`ssh-keygen -t ed25519 -C "" -N <パスフレーズ>`）で、パスフレーズは「(Optional)」と 1 回だけ聞く。`~/.ssh/*.pub` が 1 つでもあれば鍵は作らず、登録する鍵を選ばせる。タイトルの既定は「GitHub CLI」。`admin:public_key` を足すのは登録する鍵を選んだときだけ。ログイン済みで流しても止める分岐は無く、警告を出して入れ直す（`login_flow.go:260-261`・`328-330`）が、実際に流しては確かめていない【未検証】。`grep -nE 'ssh-keygen|gh ssh-key add' setup.sh` の 0 件、`bash -n setup.sh`、`make deploy-dry-run` の「変更 0 件」は手元で確認済み。鍵なし・gh 未ログインの一時 HOME で SSH の部分を流す試験（ssh は一時 HOME の鍵だけを使い、ssh-agent は専用、gh は `--insecure-storage`）は、ユーザーが端末で流して `ssh -T` が通った。試験の鍵を GitHub から消したかは確かめていない【未検証】。spec-verifier は、CI・鍵の削除・ログイン済みのときの挙動の 3 点以外を実装済みとした。CI は master への push（[66e8d39](https://github.com/Kiyo510/dotfiles/commit/66e8d39)）で流れた [macos #46220531496](https://github.com/Kiyo510/dotfiles/actions/runs/46220531496) で通った。1 回目・2 回目とも SSH の段は「端末でないので、SSH 鍵の作成と GitHub への登録を飛ばします」で、`check-second-run.sh` は 6 項目すべて OK だった。試験で GitHub に登録した鍵（タイトル「dotfile test」、2026-11-29T03:24:40Z）は 2026-12-01 に `gh ssh-key delete` で消し、`gh ssh-key list` に普段使いの鍵だけが残ることを確かめた

## Step 6: Alfred の Sync folder の扱いをやめ、dotfiles で Alfred を扱わない

決定 4 のとおり、Alfred は Brewfile の `cask "alfred"` で入れるだけにする。設定は各 Mac の既定の場所（`~/Library/Application Support/Alfred/`）に置き、新しい Mac では手で設定する。移行ガード（`alfred_uses_dotfiles`・`stop_for_alfred` と pull の前の確かめ）は Step 9 まで残す。

消すもの:

- `setup.sh` の Sync folder を探して `prefs.json` を書き換える処理（`ALFRED_SYNC_FILE`・`alfred_sync_guide`・`find_alfred_sync_folder`・`point_alfred_to`・`setup_alfred_sync`）
- `scripts/doctor.sh` の Alfred の Sync folder の確かめと、`~/.config/dotfiles/alfred-sync-folder`（`local`）の仕組み
- README の手順 11、「止まらずに先へ進むもの」の Alfred、`make doctor` の節の Alfred の行、新しい Mac の準備の Google ドライブと Alfred の記述

直すもの: 移行ガードが止まったときの案内（setup.sh の `stop_for_alfred` と README の「止まる場面」の表）は、Sync folder を Google Drive に移す手順から、公式の同期の解除の手順（Alfred を終了し、`Alfred.alfredpreferences` を `~/Library/Application Support/Alfred/` に写し、`prefs.json` を消して起動し直す）に替える。Powerpack が無くてもできる。`.gitignore` の `alfred/` は、古い作業ツリーに残ったフォルダを commit しないために残し、コメントを直す。

**完了条件**

- `grep -rn -i 'sync folder\|alfred-sync-folder\|CloudStorage' setup.sh scripts/ README.md` が 0 件
- `grep -n -i alfred setup.sh` が、`ALFRED_DIR`・`alfred_uses_dotfiles`・`stop_for_alfred` と pull の前の確かめの行だけ
- `make doctor` が Alfred の行を出さない
- `bash -n setup.sh && bash -n scripts/doctor.sh` が通り、`make deploy-dry-run` が「変更 0 件」
- CI が通る

**進み具合**: 完了（[02e8d55](https://github.com/Kiyo510/dotfiles/commit/02e8d55)）。手元では、完了条件の grep が 0 件で、`grep -n -i alfred setup.sh` に出るのは `ALFRED_DIR` と移行ガードの行だけだった。`make doctor` は「完了」だけを出し、`make deploy-dry-run` は「変更 0 件」。この PC は `~/.config/dotfiles/alfred-sync-folder` が `local` で、変更前の doctor.sh も Alfred を確かめないため、`make doctor` では前後を見分けられない。前後の違いは CI で見え、変更前の [macos #46236774190](https://github.com/Kiyo510/dotfiles/actions/runs/46236774190) のログには Sync folder の案内と doctor の Alfred の行が出ていた。構文の確かめは、コミットのときに `bash -n setup.sh scripts/doctor.sh` で流していた。この形では bash は 1 つ目しか読まず、2 つ目は位置パラメータになるので、doctor.sh は確かめていなかった。2026-11-29 に `bash -n setup.sh && bash -n scripts/doctor.sh` で流し直し、どちらも通った。一時 HOME で Alfred の設定を `~/dotfiles/alfred` へのリンクにすると、移行ガードは写しを取り、標準の場所へ写す新しい案内を出して exit 1 で止まった。spec-verifier の判定は NEEDS_INPUT で、判断できないとしたのは `bash -n`（出力が空だった）と CI の 2 点。`bash -n` は照合のあと手元で流し直し、照合し直さずにコミットした。CI は master への push（[31e56d2](https://github.com/Kiyo510/dotfiles/commit/31e56d2)）で流れた [macos #46237588104](https://github.com/Kiyo510/dotfiles/actions/runs/46237588104) で通り、`check-second-run.sh` は 6 項目すべて OK だった。ログに出る Alfred は、1 回目の `Installing alfred` と、2 回目に入れ済みを示す `Using alfred` だけ。仕事用 PC の Alfred は同期の解除が要らない。`~/.config/dotfiles/alfred-sync-folder` が `local` で、`com.runningwithcrayons.Alfred-Preferences` に `syncfolder` が無く、標準の場所を使っている（2026-11-29 に確認）。旧 setup.sh も `local` なら何もせず戻っていた（[02e8d55](https://github.com/Kiyo510/dotfiles/commit/02e8d55) の親の `setup.sh` 416〜419 行）。個人 PC の Alfred が Sync folder を使っているかは【未検証】。この記録の誤りを直した [6baeae2](https://github.com/Kiyo510/dotfiles/commit/6baeae2) の push で流れた [macos #46331746185](https://github.com/Kiyo510/dotfiles/actions/runs/46331746185) も、`check-second-run.sh` の 6 項目すべて OK で通った

## Step 7: 完了済みの設計ログと、README の移行期の記述を消す

Step 6 を待たずに進めてよい。

- `docs/sync-TODO.md`・`docs/oneshot-TODO.md` を消す（git の履歴に残る）
- README から、2026-11-26 より前の setup.sh で入れた PC 向けの注意（「`dotfiles-sync` が無い PC は……」の段落）を消す。仕事用 PC と個人 PC の両方で `dotfiles-sync` が使えることを、先にユーザーが確かめる
- README から、2026-11-29 より前の setup.sh で入れた PC で asdf の残りを消す段落（「2026-11-29 より前の setup.sh で入れた PC は……」と 3 行のコマンド、続く `.tool-versions` の段落）を消す。個人 PC で 3 行を流し、`which go` が mise のパスを指すことを、先にユーザーが確かめる
- setup.sh などのコメントのうち「以前は〜」の経緯だけを書いた行を消す。なぜその書き方をしているかの説明は残す

**完了条件**

- `docs/` に `rearch-TODO.md` 以外が無い
- `grep -n '以前は' setup.sh link.sh scripts/*.sh vscode/sync.sh zsh/config.zsh` に残った行が、どれも今の書き方の理由を説明している
- `make check-private` が 0 件

**進み具合**: 実装中。docs の 2 ファイルを消した（[b14ba3d](https://github.com/Kiyo510/dotfiles/commit/b14ba3d)）。「以前は」のコメントは、経緯だけの 3 行（`link.sh` の VSCode、`setup.sh` の Claude Code とプラグイン）を消した。z の判定の行は理由として書き直した（[8b2c64e](https://github.com/Kiyo510/dotfiles/commit/8b2c64e)）。`grep -n '以前は' setup.sh link.sh scripts/*.sh vscode/sync.sh zsh/config.zsh` は 0 件。`make check-private` は 0 件。`make deploy-dry-run` は「変更 0 件」。「以前の」で始まる `setup.sh:42`（Alfred の移行ガード。Step 9 で消す）と `setup.sh:165`・`scripts/check-second-run.sh:18`（SKIP_BREW_BUNDLE を立てない理由）は、grep の対象外で、今の書き方の理由も含むので残した。残りは README の段落 3 つ（「`dotfiles-sync` が無い PC は……」、「2026-11-29 より前の setup.sh で入れた PC は……」と 3 行のコマンド、続く `.tool-versions` の段落）。仕事用 PC では `dotfiles-sync` が zsh の関数として定義されていることを確かめた（2026-11-29）。個人 PC では、`type dotfiles-sync` が関数と出ることと、asdf の片付けの 3 行を流したあと新しいシェルで `which go` が `~/.local/share/mise/installs/go/` の下を指すことを、ユーザーがまだ確かめていない（2026-12-01 時点）。2 点を確かめてから 3 段落を消し、spec-verifier で照合して完了にする。ここまでの変更は master への push（[62b1422](https://github.com/Kiyo510/dotfiles/commit/62b1422)）で流れた [macos #46220778401](https://github.com/Kiyo510/dotfiles/actions/runs/46220778401) で通り、`check-second-run.sh` は 6 項目すべて OK だった。CI の結果を書いた [29c324a](https://github.com/Kiyo510/dotfiles/commit/29c324a) の push で流れた [macos #46225932620](https://github.com/Kiyo510/dotfiles/actions/runs/46225932620) も、6 項目すべて OK で通った

## Step 8: mise bootstrap を一時 HOME で試し、移るかを決める（2027 年半ば以降）

コミットを伴わない調査の段階。Step 1〜7 を済ませた状態の Brewfile・`link.sh` の表・`zsh/macos_defaults.sh`・mise の設定を、`[bootstrap.packages]`・`[dotfiles]`（`~/.claude` は `symlink-each`）・`[bootstrap.settings.macos.*]`・`MISE_ENV=work` の `config.work.toml` に写し、一時 HOME で `mise bootstrap --dry-run` と `mise bootstrap` を流す。

確かめること:

- Homebrew で入れ済みの cask・mas を入れ直そうとしないか（第三者のブログで指摘あり）
- 既存のファイルとぶつかったときに、退避せずに置き換えないか
- 2 回目に何も変わらないか（`mise bootstrap plan --detailed-exitcode` が 0）
- macOS の defaults の書式が `[bootstrap.settings.macos.*]` のままか（旧書式は 2028.5.0 で読まれなくなる予定）

**完了条件**

- 上の 4 点の結果と、「移る／移らない／いつ見直すか」をこのファイルに書いた

**進み具合**: 未着手（2027 年半ばまで待つ）

## Step 9: Alfred の移行ガードを消す（古い個人 PC を片付けてから）

着手の条件: 古い個人 PC で Alfred の設定が `~/dotfiles/alfred` を指していない（setup.sh が移行ガードで止まらない）か、古い個人 PC を使わなくなった。あわせて Step 7 が済んでいる（README の「`dotfiles-sync` が無い PC は……」の段落は「pull の前に Alfred の写しを取る」と書いていて、移行ガードを消すと事実と合わなくなるため）。

消すもの: `setup.sh` の `ALFRED_DIR`・`alfred_uses_dotfiles`・`stop_for_alfred` と pull の前の確かめ、README の「止まる場面」の表の Alfred の行。`.gitignore` の `alfred/` は残す。

**完了条件**

- `grep -ci alfred setup.sh` が 0
- `grep -n -i alfred README.md` に出るのが、Homebrew で入れるだけと書いた行だけ
- CI が通る

**進み具合**: 未着手（古い個人 PC の片付け待ち）

## 段階の外の確かめ残し: 4 点が【未検証】のまま

2026-11-29 に残りの TODO を洗い出したときの一覧（2026-12-01 に洗い出し直し、変わりがないことを確かめた）。どれもコミットを伴わない確認で、結果が分かったらこの表から消す（問題が見つかったら段階を足す）。2 点は個人 PC で、残りは次の機会（新しい Mac・Docker Desktop の更新）に確かめる。

| 項目 | 確かめ方 |
|---|---|
| 個人 PC の Alfred が Sync folder を使っていないか（仕事用 PC は使っていないことを確認済み） | 個人 PC で Alfred の Preferences > Advanced の同期先を見るか、`defaults read com.runningwithcrayons.Alfred-Preferences syncfolder` が「does not exist」になるかを見る。使っていれば、README の「止まる場面」の表にある公式の同期の解除の手順で標準の場所へ戻す |
| gh にログイン済みのまま `gh auth login` し直したときの挙動 | cli/cli v2.103.3 のソースで「警告を出して進む」と読んだだけで、流していない。次に新しい Mac で setup.sh を流したときに確かめる |
| 個人 PC が private repo を https で使っていないか（Step 3） | 個人 PC で `git config --get-regexp '^url\.'` を見る |
| Docker が `compinit` を足し直さないか（Step 1） | Docker Desktop を更新したあと、`grep -c compinit ~/.zshrc` が 1 のままか見る |
