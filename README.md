# kiyo_dotfiles [![macos](https://github.com/Kiyo510/dotfiles/actions/workflows/macos.yml/badge.svg)](https://github.com/Kiyo510/dotfiles/actions/workflows/macos.yml)

仕事用と個人用の 2 台の Mac で同じ設定を使うための dotfiles。リポジトリは公開なので、仕事固有の設定は git 管理外のローカルファイルに置き、ここには汎用の設定だけを入れる。

## 導入も更新も setup.sh を流すだけで済む

macOS 15 Sequoia 以上の Apple シリコンの Mac で流す。Sonoma 14 以下は 2026-09 から Homebrew の対象外（Tier 3）で、bottle が無くビルドに失敗するものや、mas のアプリを確かめられない（jq が見つからない）ものが出る。

新しい Mac（`~/dotfiles` がまだ無い Mac）は、次の 1 行を流す。setup.sh が Homebrew を入れてから `~/dotfiles` を clone し、残りの設定まで進める。

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Kiyo510/dotfiles/master/setup.sh)"
```

流す前に App Store にサインインしておく。Brewfile の `mas` の行（Keynote・Numbers・Pages・Xcode）は、App Store にサインインしていないと入らない。後からでもよく、サインインしてから `dotfiles-sync` を流し直せば続きから入る。

個人 PC ではプロファイルの確認に `y`（personal）と答える。SSH 鍵は gh が作って登録するので、「Generate a new SSH key」に Yes と答え、ブラウザで GitHub にログインする（「対話で聞かれるのは 4 種類」の節）。新しい Mac では、最後の `make doctor` に SKK の辞書と `brew bundle check` で入っていないものが残りやすい。案内に従って直し、`dotfiles-sync` を流し直す。Alfred は Homebrew で入れるだけで、設定は dotfiles でも Alfred の同期機能でも扱わないので、新しい Mac では Alfred の設定画面で手で設定する。

既存の PC は、どのディレクトリからでも `dotfiles-sync` を打つ（`~/dotfiles` で `make setup` を打っても同じ）。setup.sh が `git pull --rebase` で最新を取り込み、足りないものだけを入れる。

`dotfiles-sync` が無い PC（2026-11-26 より前の setup.sh で入れた PC）は、1 回目だけ上のワンライナーを流す。`make setup` は手元の古い setup.sh を流し、古い版は確かめ無しに `git stash` してから pull するので、Alfred の設定を写し無しで失うことがある。ワンライナーなら最新の setup.sh が、pull の前に Alfred の写しを取る

```bash
dotfiles-sync
```

`dotfiles-sync` は `zsh/config.zsh` で定義した zsh の関数で、中身は `bash ~/dotfiles/setup.sh`。引数はそのまま setup.sh に渡り、`DOTFILES_PROFILE=work dotfiles-sync` のように前に付けた環境変数も引き継がれる。

2026-11-29 より前の setup.sh で入れた PC は、最新を取り込んだあとに asdf の残りを手で消す。今の setup.sh は go と Go のツールを mise で入れ、Brewfile から asdf と vegeta（mise の go バックエンドで入れる）を外した。ただし `brew bundle` は Brewfile に無いものを消さず、`link.sh` も表から外したリンクを消さないので、asdf・Homebrew の vegeta・`~/.asdf`（古い go の本体とモジュールのキャッシュ）・`~/.tool-versions`（消えた `asdf/.tool-versions` を指すリンク）が残る。mise は `~/.tool-versions` も読むので、次の 3 行で消す。消したあと、新しいシェルで `which go` が `~/.local/share/mise/installs/go/` の下を指せば済んでいる。

`asdf local` で各リポジトリに置いた `.tool-versions` も残り、mise はそれを読んで、入っていない版ごとに `mise WARN  missing: go@…` を出し続ける（`git/ignore` で git から外しているので、`git status` には出ない）。`find ~/develop -maxdepth 4 -name .tool-versions` で探し、`git ls-files .tool-versions` が何も出さない（リポジトリが管理していない）ものは消す。リポジトリが管理しているものは消さず、`mise install` でその版を入れる。

```bash
brew uninstall asdf vegeta
rm -rf ~/.asdf
rm -f ~/.tool-versions
```

何度流しても安全に作ってあり、変える必要が無いものには触らない。最後に `make doctor` が、setup.sh では済ませられず手作業が残っているものだけを一覧で出す（「残っている手作業は make doctor が一覧で出す」の節）。何も残っていなければ「完了」とだけ出る。

## 対話で聞かれるのは 4 種類で、どれも必要なときにしか出ない

| 聞かれること | 出る場面 |
|---|---|
| Homebrew のインストーラーのパスワード | Homebrew が入っていないとき（新しい Mac の 1 回目） |
| プロファイルを personal にするか（`n` なら work） | `DOTFILES_PROFILE` も `~/.config/dotfiles/profile` も無いとき |
| SSH 鍵のパスフレーズ | `ssh -T git@github.com` が通らず端末のとき。`~/.ssh` に公開鍵が無ければ `gh auth login` が鍵を作るときに聞く（空でもよい）。`ssh-add --apple-use-keychain` でキーチェーンに入れるときにもう一度入れる |
| gh のブラウザでの認証・鍵の選択とタイトル | `ssh -T git@github.com` が通らず端末のとき。ログイン済みでも `gh auth login -p ssh` を流し直す。`~/.ssh` に公開鍵があれば登録する鍵を選び、鍵のタイトル（既定は GitHub CLI）を入れる。鍵を登録するときだけ、gh は `admin:public_key` の権限を足してログインする |

仕事用 PC では、プロファイルの確認に `n` と答えるか、初回から `DOTFILES_PROFILE=work` を付けて流す。プロファイルが work だと、`brew bundle` が仕事用の `Brewfile.work`・`Brewfile.local` も入れ、`make doctor` が仕事用のローカルファイルも確かめる。

```bash
DOTFILES_PROFILE=work /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Kiyo510/dotfiles/master/setup.sh)"
```

プロファイルは `DOTFILES_PROFILE` → `~/.config/dotfiles/profile` → 確認の順で決まる。環境変数か確認で決めたときは `~/.config/dotfiles/profile` に書くので、2 回目以降は付けなくてよい。端末でない（CI など）ときは何も聞かない。プロファイルは personal にしてファイルには書かず、SSH 鍵の作成と登録も飛ばす。

## setup.sh が自分で止まるのは 5 つの場面で、直してから流し直せば続きから進む

どれも、何が起きたかと次にすることを標準エラーに出してから止まる。

| 止まる場面 | そのときにすること |
|---|---|
| `~/dotfiles` に未コミットの変更がある（追跡しているファイルだけを数える。`git add` していないファイルは数えない） | 残したい変更はコミットし、要らなければ `git restore` で捨ててから流し直す。`git stash` はしない（戻し忘れて見えなくなるため） |
| Alfred の設定が `~/dotfiles/alfred` を指している（以前の setup.sh で導入した PC） | setup.sh が `~/alfred-backup-YYYYMMDD` に写しを取ってある。`alfred/` は git 管理から外したので、そのまま pull すると Alfred の設定を失う。Alfred 公式の同期の解除の手順で、設定を標準の場所へ写してから流し直す（Powerpack は要らない）。Alfred を終了し、`~/Library/Application Support/Alfred/Alfred.alfredpreferences` が `~/dotfiles/alfred` へのリンクなら `rm` で消し、`~/dotfiles/alfred/Alfred.alfredpreferences` を `~/Library/Application Support/Alfred/` に `cp -Rp` で写し、同じ場所の `prefs.json` を消して（Alfred が設定を探す場所が標準に戻る）、Alfred を起動し直す |
| `git pull --rebase origin master` が衝突した | setup.sh が `git rebase --abort` で pull の前の状態に戻してある。`~/dotfiles` で手で pull し、衝突を直してから流し直す |
| Homebrew を入れたのに `brew` が見つからない（`/opt/homebrew/bin/brew` も `/usr/local/bin/brew` も無い） | Homebrew のインストーラーの出力を見て入れ直してから流し直す |
| `DOTFILES_PROFILE` が work でも personal でもない | 正しい値にして流し直す |

master 以外のブランチにいるときは、作業中とみなして pull せずに先へ進む。push していないコミットは `--rebase` で載せ直す。

止まらずに先へ進むものもある。`brew bundle` で入らないもの、SSH 鍵の登録の失敗、`mise install`（Go のツールを含む）・外部スキルの失敗、VSCode の拡張が入らないときで、どれも標準エラーに出して次へ進む。SSH 鍵の登録に失敗しても、`.gitconfig` は取得を https のまま行い push だけを ssh にするので、submodule（Alacritty のテーマと tmux-resurrect）や tap の clone は落ちない。登録は、端末で setup.sh を流し直すと続きから行う。

## setup.sh は次の 12 の手順を上から順に流す

上から順に次を行う。

1. Homebrew が無ければ入れ、今のシェルで `brew shellenv` を読む。まっさらな Mac には git が無いので、clone より先に入れる（Homebrew のインストーラーが Command Line Tools を入れる）
2. `~/dotfiles` が無ければ clone し、あれば上の確かめをしてから pull する（`DOTFILES_NO_UPDATE=true` なら pull しない）
3. プロファイルを決める
4. `brew bundle --no-upgrade`（work なら仕事用も）。足りないものだけを入れ、更新はしない（更新は `make brew-upgrade`）
5. `link.sh` でシンボリックリンクを張る。リンク先に実体があれば `<リンク先>.bak-YYYYMMDD` に退避してから張る。VSCode の `settings.json`・`keybindings.json` もここで張る。`claude/` の下のスキル・agent・hook・rule は、`link.sh` が glob で集めて `~/.claude` の同じ相対パスへ 1 つずつ張る（スキルはディレクトリごと）ので、足しても `link.sh` の表は直さなくてよい。`~/.claude/skills` などのディレクトリ自体はリンクにしないので、仕事用のものを実体のまま隣に置ける
6. Claude Code の `~/.claude/settings.json` を、無いときだけ生成する。既にあれば差分を表示するだけ（「Claude Code の settings.json は生成物」の節）
7. SSH 鍵の作成と GitHub への登録（`ssh -T git@github.com` が通らず、端末のときだけ）。`~/.ssh/config` の `Host github.com` に足りない行を書き足し、`gh auth login -h github.com --web -p ssh` に鍵の作成と登録を任せる（`~/.ssh` に公開鍵が無ければ `~/.ssh/id_ed25519` を ed25519 で作る）。できた鍵は `ssh-add --apple-use-keychain` でキーチェーンに入れる
8. submodule を取る
9. Claude Code を公式のネイティブインストーラ（`curl -fsSL https://claude.ai/install.sh | bash`）で入れ（`~/.local/bin/claude` があれば飛ばす）、外部スキルを公式のプラグインのマーケットプレイスから `claude plugin marketplace add` と `claude plugin install` で入れる（入っていれば何もしない）。続けて `mise install` で Node・python・go と Go のツールを入れる（版はすべて `config/mise/config.toml` に固定して書く。入っている版は入れ直さないので、2 回目以降は何もしない。Go のツールを上げるときは `mise outdated --bump` で新しい版を見て、`config/mise/config.toml` を直す）
10. VSCode の拡張のうち、`vscode/extensions` にあって入っていないものを入れる。入っている拡張の一覧を書き戻すのは `make sync-vscode` のときだけ
11. macOS の設定を、今の値と違う項目だけ書く。既定のブラウザが Chrome でなければ `scripts/default-browser.sh` で変える（macOS が確認のダイアログを出すので、端末のときだけ）。書いたときだけ Dock や Finder を再起動する。z を入れる
12. `make doctor`

Homebrew は公式でない tap の formula を、信頼を登録するまで読まない（`brew trust`）。Brewfile の `tap` の行に `trusted: true` を付けてあるので、`brew bundle` が tap の行を処理するときに信頼を登録する。手で `brew trust` を流す必要はない（入れ済みの formula では確かめた。新しい Mac で未導入の formula を入れる場面は試していない）。

## 仕事固有の設定は git 管理外のローカルファイルに置く

仕事用 PC では、setup.sh を流したあとに次のローカルファイルを手で置き、`make claude-settings` を流し直す。公開側のファイルはこれらを「あれば読む」だけにしている。どれも無くても動くので、個人 PC では作らなくてよい。

| ファイル | 役割 | 無いとき |
|---|---|---|
| `~/dotfiles/zsh/local.zsh` | マシン固有の zsh の関数・環境変数。`zsh/config.zsh` の末尾で読む | 何も読まない |
| `~/.claude/CLAUDE.company.md` | 仕事用の Claude Code への指示。`claude/CLAUDE.md` の末尾から `@` で読み込む | import が空振りするだけで、エラーは出ない |
| `~/.claude/settings.company.json` | 仕事用の Claude Code の設定（権限・フック・プラグインなど）。`make claude-settings` が base とマージする | base だけで生成する |
| `~/.dotfiles-private-words` | 公開してはいけない語のリスト（1 行 1 語）。`make check-private` が読む | `make check-private` が警告して失敗する。ほかには影響しない |
| `~/.dotfiles-private-words-allow` | 公開してよいと確かめた箇所（`<パス><TAB><語>`）。そのファイルでだけその語を数えない | 除外なしで数える |
| `~/.config/spotlight-priority-files` | スキル spotlight-reindex-fix で優先して索引させるファイル（1 行 1 パス） | 優先取り込みを何もしない |
| `~/.gitconfig.local` | マシン固有の git の設定。仕事の private リポジトリを ssh で取る、org に絞った `insteadOf`（例: `[url "git@github.com:<org>/"] insteadOf = https://github.com/<org>/`）を置く。`.gitconfig` の末尾で `[include]` する | 取得はすべて https、push は ssh になる。https の URL で private リポジトリを取る道具（go の private モジュールなど）は認証で落ちることがある |
| `~/dotfiles/Brewfile.local` | 公開したくない tap・formula・mas のアプリ（仕事用の mas のアプリもここに置く） | `make brew-bundle-work` が飛ばす |
| `~/.claude` の下に実体のまま置いた仕事用のスキル・rules・hooks | 仕事用の Claude Code のスキルなど。名前を公開できないので、`link.sh` ではリンクせず、ここにも名前を書かない | 何も読まない。`make doctor` も確かめない |

`zsh/local.zsh` と `Brewfile.local` はリポジトリの中にあるが、`.gitignore` で除外している。

## Claude Code の settings.json は生成物なので、画面で変えた設定は次の生成で消える

`~/.claude/settings.json` は、公開側の `claude/settings.base.json` とローカルの `~/.claude/settings.company.json` を `make claude-settings` がマージして書き出す実体ファイル。`/config`・`/model`・プラグインの有効化などを画面から変えると、この生成済みファイルに直接書き込まれ、次に `make claude-settings` を流したときに消える。

消えた版は `~/.claude-backup-YYYYMMDD/settings.json` に退避されるが、そこから拾い直すより、先に差分を見るほうが早い。

1. `make claude-settings-diff` で、今の `settings.json` と生成結果の差分を見る
2. 残したい変更を、汎用なら `claude/settings.base.json`、仕事用なら `~/.claude/settings.company.json` に移す
3. もう一度 `make claude-settings-diff` で差分が消えたのを確かめてから `make claude-settings` を流す

マージは、オブジェクトをキーごとに再帰、配列を base の後ろに company を連結（重複は除く）、それ以外の値は company を優先する。

## 公開する前に make check-private で仕事固有語を探す

push の前に `make check-private` を流し、0 件で終わることを確かめる。git 管理下のファイルと、ignore されていない未追跡ファイルのテキストから、`~/.dotfiles-private-words` の語を探す。語のリスト自体は公開しない。

## 残っている手作業は make doctor が一覧で出す

`make doctor`（`scripts/doctor.sh`）は次を確かめ、残っているものだけを案内つきで出す。何も残っていなければ「完了」とだけ出る。確かめるだけで設定は書き換えず（`ssh -T` は setup.sh と同じく `StrictHostKeyChecking=accept-new` で流すので、github.com に初めて繋ぐときだけ `~/.ssh/known_hosts` に鍵が書かれる）、残っているものがあっても終了コードは 0 なので、setup.sh や CI を止めない。setup.sh も最後にこれを流す。

- SSH 鍵が GitHub に登録されているか（`ssh -T git@github.com` が通るか）
- プロファイルが work のとき、仕事用のローカルファイル（「仕事固有の設定」の表のもの）がそろっているか
- SKK の辞書 `SKK-JISYO.L` が、macSKK の辞書フォルダ（`~/Library/Containers/net.mtgto.inputmethod.macSKK/Data/Documents/Dictionaries/`）にあるか。SKK は、仕事用 PC でも使っている macSKK だけを入れ、AquaSKK は外した。Alacritty で q や C-j がそのまま入るのは macSKK でも同じで、次の Karabiner の規則と `alacritty.toml` で防ぐ。vim の eskk もこの辞書を使う（`vim/.vimrc` の `g:eskk#large_dictionary`）。置き方は「macSKK の辞書は Finder で置き、設定画面で有効にする」の節
- Karabiner の規則「macSKK for Alacritty」が有効か。Alacritty 0.17 が使う winit 0.30 は、キーの前後で IME の状態が変わったときだけキーを IME が処理したとみなす。macSKK の「空文字挿入」は前後の状態が同じになるので効かず、SKK の q・l・C-j がそのまま端末に入る。そこで q・l は Karabiner の規則（`config/karabiner/assets/complex_modifications/macskk-alacritty.json`。link.sh が張る）で macSKK の入力ソースの切り替えに置き換え、C-j は `config/alacritty/alacritty.toml` で端末に送らないようにした。代わりに、Alacritty では C-j の改行（zsh・Claude Code）が使えない。Claude Code の改行は Shift+Enter で行う（`alacritty.toml` で CSI u の `\e[13;2u` を送り、tmux が拡張キーを求めた pane にだけ Shift+Enter として渡す）。また、▽モードで q を押してカタカナにする操作も効かない。規則は Karabiner の Complex Modifications の「Add predefined rule」から手で有効にする
- `alacritty --version` が 0.14.0 以上か。`config/alacritty/alacritty.toml` は `[general]` の `import` と `[terminal.shell]` を使う書式で、[Alacritty の CHANGELOG](https://github.com/alacritty/alacritty/blob/master/CHANGELOG.md) では 0.14.0 でこの書式に移った
- `brew bundle check --no-upgrade` で、Brewfile のうち入っていないもの（work なら `Brewfile.work`・`Brewfile.local` も）

プロファイルは setup.sh と同じく `DOTFILES_PROFILE` → `~/.config/dotfiles/profile` → personal の順に決める。仕事用のローカルファイルのうち、`~/.claude` に実体のまま置いた仕事用のスキル・rules・hooks は名前を公開できないので、`make doctor` では確かめない。

## macSKK の辞書は Finder で置き、設定画面で有効にする

macSKK には SKK の辞書が付いてこない。Homebrew で入るのも本体だけなので、[skk-dev/dict](https://github.com/skk-dev/dict) の `SKK-JISYO.L` を自分で辞書フォルダに置く（[macSKK の導入ガイド](https://mtgto.github.io/macSKK/guide/install)）。AquaSKK を使っていた Mac なら、`~/Library/Application Support/AquaSKK/SKK-JISYO.L` が残っているのでそれを使える。

辞書フォルダは macSKK のアプリのコンテナ（`~/Library/Containers/net.mtgto.inputmethod.macSKK/Data/Documents/Dictionaries/`）の中にあり、macOS がほかのアプリのデータとして守っている。ターミナルからの `cp` は `sudo` を付けても `Operation not permitted` で止まる。この保護は操作したアプリ（Alacritty など）で許否を決め、Unix のユーザーが root かどうかは見ないためだ。macSKK の設定画面の「辞書」にある「辞書フォルダを Finder で表示」でフォルダを開き、Finder でドラッグして置く。ターミナルにフルディスクアクセスを与えれば `cp` でも置けるが、そのターミナルで動くすべてのプログラムにディスク全体を読み書きさせることになる。

置いたあと、次の 2 つを設定画面の「辞書」で済ませないと漢字に変換できない。

- 「ファイル辞書」に出る `SKK-JISYO.L` のスイッチを入れる。置いただけでは無効のまま。文字コードは既定の EUC-JP のままでよい
- 「SKKServ」（`127.0.0.1:1178`）のスイッチを切る。AquaSKK の skkserv 機能と同じ番号で、AquaSKK を外した Mac ではこの番号で何も待ち受けていない

`make doctor` が見るのはファイルがあるかだけで、有効にしたかは見ない。

## CI は setup.sh を 2 回流し、2 回目に何も変わらないことを確かめる

GitHub Actions（`.github/workflows/macos.yml`、macOS 15）は、`DOTFILES_PROFILE=personal`・`DOTFILES_NO_UPDATE=true` で setup.sh を流したあと、`scripts/check-second-run.sh` で 2 回目を流す。2 回目に次のどれかが外れれば失敗にする: link.sh が「変更 0 件」、brew の新規インストールが 0 件、`killall` が走らない、`~/dotfiles` の `git status --porcelain` が空、setup.sh が exit 0 で終わる。master への push で流れたときは、2 回目だけ `DOTFILES_NO_UPDATE=false` にして既存の PC と同じく更新（git fetch と rebase）を通し、それが止まらずに流れたかも確かめる。`make doctor` の結果はログに出すだけで、合否には使わない。同じスクリプトは手元でも流せる（setup.sh をもう一度流すことになる）。

## 新しい Mac で setup.sh を最後まで流したことはまだ無い

Claude Code の外部スキル（mattpocock/skills と coji/natural-japanese）は、公式のプラグインのマーケットプレイスから入れる。仕事用 PC の一時 HOME で `claude plugin marketplace add` と `claude plugin install` を ssh が使えない状態で 2 回流し、1 回目に入り、2 回目は「already」で何も変わらないことを確かめた（2026-11-28、Claude Code 2.1.332）。スキルは `/mattpocock-skills:tdd` のように、プラグイン名を付けて呼ぶ。新しい Mac で setup.sh を最後まで流したことはまだ無い。

## よく使う操作は make のターゲットにまとめてある

| ターゲット | すること |
|---|---|
| `make setup` | `setup.sh` を流す。どのディレクトリからでも打てる zsh の関数 `dotfiles-sync` も同じものを流す |
| `make deploy` | `link.sh` でシンボリックリンクを張る。何度流しても同じ結果になる |
| `make deploy-dry-run` | `make deploy` で何が起きるかだけを表示する |
| `make brew-bundle` | 共通の `Brewfile` のうち足りないものを入れる（更新はしない） |
| `make brew-bundle-work` | 共通＋`Brewfile.work`＋（あれば）`Brewfile.local` のうち足りないものを入れる |
| `make brew-upgrade` | Brewfile のものを更新する。プロファイルが work なら仕事用も |
| `make claude-settings` | `~/.claude/settings.json` を生成する。中身が変わるときだけ書き、元のファイルは退避する |
| `make claude-settings-diff` | 今の `settings.json` と生成結果の差分を表示する |
| `make doctor` | 手作業が残っているものだけを一覧で出す（何も残っていなければ「完了」）。終了コードは常に 0 |
| `make check-private` | 公開側のファイルに仕事固有語が無いかを探す |
| `make sync-vscode` | VSCode の拡張を同期し、入っている拡張の一覧を `vscode/extensions` に書き戻す（setup.sh は書き戻さない。設定ファイルのリンクは `make deploy`） |
