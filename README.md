# kiyo_dotfiles [![macos](https://github.com/Kiyo510/dotfiles/actions/workflows/macos.yml/badge.svg)](https://github.com/Kiyo510/dotfiles/actions/workflows/macos.yml)

仕事用と個人用の 2 台の Mac で同じ設定を使うための dotfiles。リポジトリは公開なので、仕事固有の設定は git 管理外のローカルファイルに置き、ここには汎用の設定だけを入れる。

## 導入も更新も setup.sh を流すだけで済む

新しい Mac（`~/dotfiles` がまだ無い Mac）は、次の 1 行を流す。setup.sh が Homebrew を入れてから `~/dotfiles` を clone し、残りの設定まで進める。

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Kiyo510/dotfiles/master/setup.sh)"
```

流す前に、App Store へのサインインと、Google ドライブのアプリの導入とサインインを済ませておく。Brewfile の `mas` の行（Keynote・Numbers・Pages・QREncoder・Xcode）は、App Store にサインインしていないと入らない。Alfred の Sync folder は Google ドライブの中にあるが、Google ドライブのアプリは Brewfile に入れていないので、手で入れる。どちらも後からでよく、済ませてから `dotfiles-sync` を流し直せば続きから入る。

個人 PC ではプロファイルの確認に `y`（personal）と答える。SSH 鍵は gh が作って登録するので、「Generate a new SSH key」に Yes と答え、ブラウザで GitHub にログインする（「対話で聞かれるのは 4 種類」の節）。新しい Mac では、最後の `make doctor` に SKK の辞書・Alfred の Sync folder（Google ドライブと Alfred の Powerpack が要る）・`brew bundle check` で入っていないものが残りやすい。案内に従って直し、`dotfiles-sync` を流し直す。

既存の PC は、どのディレクトリからでも `dotfiles-sync` を打つ（`~/dotfiles` で `make setup` を打っても同じ）。setup.sh が `git pull --rebase` で最新を取り込み、足りないものだけを入れる。

`dotfiles-sync` が無い PC（2026-11-26 より前の setup.sh で入れた PC）は、1 回目だけ上のワンライナーを流す。`make setup` は手元の古い setup.sh を流し、古い版は確かめ無しに `git stash` してから pull するので、Alfred の設定を写し無しで失うことがある。ワンライナーなら最新の setup.sh が、pull の前に Alfred の写しを取る

```bash
dotfiles-sync
```

`dotfiles-sync` は `zsh/config.zsh` で定義した zsh の関数で、中身は `bash ~/dotfiles/setup.sh`。引数はそのまま setup.sh に渡り、`DOTFILES_PROFILE=work dotfiles-sync` のように前に付けた環境変数も引き継がれる。

2026-11-29 より前の setup.sh で入れた PC は、最新を取り込んだあとに asdf の残りを手で消す。今の setup.sh は go と Go のツールを mise で入れ、Brewfile から asdf と vegeta（mise の go バックエンドで入れる）を外した。ただし `brew bundle` は Brewfile に無いものを消さず、`link.sh` も表から外したリンクを消さないので、asdf・Homebrew の vegeta・`~/.asdf`（古い go の本体とモジュールのキャッシュ）・`~/.tool-versions`（消えた `asdf/.tool-versions` を指すリンク）が残る。mise は `~/.tool-versions` も読むので、次の 3 行で消す。消したあと、新しいシェルで `which go` が `~/.local/share/mise/installs/go/` の下を指せば済んでいる。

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
| Alfred の設定が `~/dotfiles/alfred` を指している（以前の setup.sh で導入した PC） | setup.sh が `~/alfred-backup-YYYYMMDD` に写しを取ってある。Alfred の設定画面（Advanced → Syncing の Set preferences folder）で、Sync folder を Google Drive に移してから流し直す。`alfred/` は git 管理から外したので、そのまま pull すると Alfred の設定を失う。Sync folder の変更には Powerpack が要る。無い Mac では、Alfred を終了し、`~/Library/Application Support/Alfred/Alfred.alfredpreferences`（`~/dotfiles/alfred` へのリンク）を消して `~/dotfiles/alfred/Alfred.alfredpreferences` を同じ場所に `cp -Rp` で写し、`prefs.json` の `current` をその場所に向け（`plutil -replace current -string <そのパス> prefs.json`）、`echo local > ~/.config/dotfiles/alfred-sync-folder` を書いてから流し直す |
| `git pull --rebase origin master` が衝突した | setup.sh が `git rebase --abort` で pull の前の状態に戻してある。`~/dotfiles` で手で pull し、衝突を直してから流し直す |
| Homebrew を入れたのに `brew` が見つからない（`/opt/homebrew/bin/brew` も `/usr/local/bin/brew` も無い） | Homebrew のインストーラーの出力を見て入れ直してから流し直す |
| `DOTFILES_PROFILE` が work でも personal でもない | 正しい値にして流し直す |

master 以外のブランチにいるときは、作業中とみなして pull せずに先へ進む。push していないコミットは `--rebase` で載せ直す。

止まらずに先へ進むものもある。`brew bundle` で入らないもの、SSH 鍵の登録の失敗、`mise install`（Go のツールを含む）・外部スキルの失敗、VSCode の拡張が入らないとき、Alfred の Sync folder を決められないときで、どれも標準エラーに出して次へ進む。SSH 鍵の登録に失敗しても、`.gitconfig` は取得を https のまま行い push だけを ssh にするので、submodule（Alacritty のテーマと tmux-resurrect）や tap の clone は落ちない。登録は、端末で setup.sh を流し直すと続きから行う。

## setup.sh は次の 13 の手順を上から順に流す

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
11. Alfred の Sync folder を Google Drive に向ける。`~/.config/dotfiles/alfred-sync-folder` にパスがあればそれを、無ければ `~/Library/CloudStorage/*/` の下（4 階層まで）で見つかった `Alfred.alfredpreferences` を使い、`prefs.json` の `current` をそこへ向ける（Alfred が動いていれば止めて書き換え、起動し直す）。見つからない・2 個以上あるときは、Alfred の設定画面で指定する手順を出して進む。2 個以上あるときは、使うパスを `~/.config/dotfiles/alfred-sync-folder` に 1 行で書いて流し直してもよい。Powerpack が無く同期しない Mac では、このファイルに `local` と書くと何もしない
12. macOS の設定を、今の値と違う項目だけ書く。書いたときだけ Dock や Finder を再起動する。z を入れる
13. `make doctor`

Homebrew は公式でない tap の formula を、信頼を登録するまで読まない（`brew trust`）。Brewfile の `tap` の行に `trusted: true` を付けてあるので、`brew bundle` が tap の行を処理するときに信頼を登録する。手で `brew trust` を流す必要はない（入れ済みの formula では確かめた。新しい Mac で未導入の formula を入れる場面は試していない）。

## 仕事固有の設定は git 管理外のローカルファイルに置く

仕事用 PC では、setup.sh を流したあとに次のローカルファイルを手で置き、`make claude-settings` を流し直す。公開側のファイルはこれらを「あれば読む」だけにしている。どれも無くても動くので、個人 PC では作らなくてよい。

| ファイル | 役割 | 無いとき |
|---|---|---|
| `~/dotfiles/zsh/local.zsh` | マシン固有の zsh の関数・環境変数。`zsh/config.zsh` の末尾で読む | 何も読まない |
| `~/.claude/CLAUDE.company.md` | 仕事用の Claude Code への指示。`claude/CLAUDE.md` の末尾から `@` で読み込む | import が空振りするだけで、エラーは出ない |
| `~/.claude/settings.company.json` | 仕事用の Claude Code の設定（権限・フック・プラグインなど）。`make claude-settings` が base とマージする | base だけで生成する |
| `~/.dotfiles-private-words` | 公開してはいけない語のリスト（1 行 1 語）。`make check-private` が読む | `make check-private` が警告して失敗する。ほかには影響しない |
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
- Alfred の Sync folder（`prefs.json` の `current`）が Google Drive（`~/Library/CloudStorage/GoogleDrive-*`）を向いているか（`alfred-sync-folder` が `local` なら確かめない）
- プロファイルが work のとき、仕事用のローカルファイル（「仕事固有の設定」の表のもの）がそろっているか
- SKK の辞書 `SKK-JISYO.L` が、macSKK（`~/Library/Containers/net.mtgto.inputmethod.macSKK/Data/Documents/Dictionaries/`）か AquaSKK（`~/Library/Application Support/AquaSKK/`）にあるか。vim の eskk はこの 2 か所を見る（`vim/.vimrc` の `g:eskk#large_dictionary`）。別の場所にあるなら `vim/.vimrc` の `s:skk_dict_aquaskk` を直す
- `alacritty --version` が 0.14.0 以上か。`config/alacritty/alacritty.toml` は `[general]` の `import` と `[terminal.shell]` を使う書式で、[Alacritty の CHANGELOG](https://github.com/alacritty/alacritty/blob/master/CHANGELOG.md) では 0.14.0 でこの書式に移った
- `brew bundle check --no-upgrade` で、Brewfile のうち入っていないもの（work なら `Brewfile.work`・`Brewfile.local` も）

プロファイルは setup.sh と同じく `DOTFILES_PROFILE` → `~/.config/dotfiles/profile` → personal の順に決める。仕事用のローカルファイルのうち、`~/.claude` に実体のまま置いた仕事用のスキル・rules・hooks は名前を公開できないので、`make doctor` では確かめない。

## CI は setup.sh を 2 回流し、2 回目に何も変わらないことを確かめる

GitHub Actions（`.github/workflows/macos.yml`、macOS 15）は、`DOTFILES_PROFILE=personal`・`DOTFILES_NO_UPDATE=true` で setup.sh を流したあと、`scripts/check-second-run.sh` で 2 回目を流す。2 回目に次のどれかが外れれば失敗にする: link.sh が「変更 0 件」、brew の新規インストールが 0 件、`killall` が走らない、`~/dotfiles` の `git status --porcelain` が空、setup.sh が exit 0 で終わる。`make doctor` の結果はログに出すだけで、合否には使わない。同じスクリプトは手元でも流せる（setup.sh をもう一度流すことになる）。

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
