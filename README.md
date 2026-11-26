# kiyo_dotfiles [![macos](https://github.com/Kiyo510/dotfiles/actions/workflows/macos.yml/badge.svg)](https://github.com/Kiyo510/dotfiles/actions/workflows/macos.yml)

仕事用と個人用の 2 台の Mac で同じ設定を使うための dotfiles。リポジトリは公開なので、仕事固有の設定は git 管理外のローカルファイルに置き、ここには汎用の設定だけを入れる。

## 新しい Mac は setup.sh を 1 回流し、残りを手で仕上げる

ここでいう「新しい Mac」は `~/dotfiles` がまだ無い Mac のこと。setup.sh は `~/dotfiles` の有無で動きを変え、無ければ clone から始める。

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Kiyo510/dotfiles/master/setup.sh)"
```

仕事用 PC では、初回の確認「personal にしますか？」に `n` と答えるか、`DOTFILES_PROFILE=work` を付けて流す。プロファイルが work だと、Homebrew が `make brew-bundle` ではなく `make brew-bundle-work`（共通＋仕事用）になる。

```bash
DOTFILES_PROFILE=work /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Kiyo510/dotfiles/master/setup.sh)"
```

決まったプロファイルは `~/.config/dotfiles/profile` に保存されるので、2 回目以降は `DOTFILES_PROFILE` を付けなくてよい。プロファイルは `DOTFILES_PROFILE` → `~/.config/dotfiles/profile` → 確認の順で決まり、環境変数を付けるとファイルも書き換わる。端末でない（CI など）ときは確認せず personal にし、ファイルには書かない。

setup.sh は上から順に、clone、シンボリックリンク（`link.sh`。VSCode の `settings.json`・`keybindings.json` もここで張る）、Homebrew と `brew bundle`、Claude Code の `~/.claude/settings.json` の生成、`mise install` で Node を入れてからの Claude Code の外部スキルの導入（`mise exec -- npx -y skills add ...`）、asdf で go を入れてからの Go のツールの導入（`asdf plugin add golang`・`asdf install`・`asdf/go/sync.sh`）、VSCode の拡張、Alfred の Sync folder を Google Drive に向けること、macOS の設定、z の導入を行う。go の版は `asdf/.tool-versions`（golang の 1 行。`~/.tool-versions` にリンクする）で決まる。python は mise の担当なので、ここには書かず `config/mise/config.toml` に書く。`settings.json` は無いときだけ生成し、既にあれば差分を表示するだけにしている（理由は「Claude Code の settings.json は生成物」の節）。

2 回目以降に流しても、変える必要が無いものには触らない。`brew bundle` は足りないものだけを入れて更新はしない（更新は `make brew-upgrade`）。失敗しても止まらず、標準エラーに出して先へ進む。`mise install` と `asdf install` は入っている版を入れ直さない。外部スキルは `~/.claude/skills/<名前>` があれば飛ばす。Go のツールは `go install <ツール>@latest` を毎回流す。macOS の設定は今の値と違う項目だけを書き、書いたときだけ Dock や Finder を再起動する。

2 回目以降は、どのディレクトリからでも zsh の関数 `dotfiles-sync` で流せる。中身は `bash ~/dotfiles/setup.sh` で、`make setup` と同じ setup.sh を流す。引数はそのまま setup.sh に渡り、`DOTFILES_PROFILE=work dotfiles-sync` のように前に付けた環境変数も引き継がれる。

setup.sh は最後に `make doctor` を流し、手作業が残っているものだけを一覧で出す（後述の「make doctor」の節）。何も残っていなければ「完了」とだけ出る。一覧に出たものを、次の手順で片づける。

1. setup.sh が SSH 鍵の登録に失敗した（「SSH 鍵を GitHub に登録できませんでした」と出た）ときは、setup.sh を端末で流し直す。setup.sh は `ssh -T git@github.com` が通らなければ、端末のときだけ `~/.ssh/id_ed25519`（ed25519・パスフレーズ付き）を作り、`ssh-add --apple-use-keychain` でキーチェーンに入れ、`~/.ssh/config` の `Host github.com` に足りない行を書き足し、`gh`（ブラウザで認証）で公開鍵を GitHub に登録する。submodule（Alacritty のテーマと tmux-resurrect）は、SSH が通らなければ `.gitconfig` の https→ssh の書き換えを外して https で取るので、登録に失敗しても空にはならない

2. setup.sh が「Alfred の設定画面（Advanced → Syncing の Set preferences folder）で…指定してください」と出したときは、その画面で Google Drive の `Alfred.alfredpreferences` を Sync folder に指定する。Alfred の設定は dotfiles では管理せず、Google Drive に置く。setup.sh は `~/.config/dotfiles/alfred-sync-folder` にパスがあればそれを、無ければ `~/Library/CloudStorage/*/` の下（4 階層まで）で見つかった `Alfred.alfredpreferences` を使い、Alfred の `prefs.json` の `current` をそこへ向ける（Alfred が動いていれば止めて書き換え、起動し直す）。見つからない・2 個以上見つかったときと、`current` がまだ `~/dotfiles/alfred` を指しているときは、向け直さずに上の案内を出す。2 個以上あるときは、使うパスを `~/.config/dotfiles/alfred-sync-folder` に 1 行で書いて流し直してもよい
3. 仕事用 PC なら、ローカルファイル（後述）を置いて `make claude-settings` を流し直す
4. SKK の辞書・Alacritty の版・入らなかった brew のものは、`make doctor` の一覧に出た案内に従う

## 既存の個人 PC は自分の変更をコミットしてから取り込む

既存の PC では、次の順に手で進める。setup.sh は `~/dotfiles` に未コミットの変更があると止まり、Alfred の設定フォルダが `~/dotfiles/alfred` を指していると写し（`~/alfred-backup-YYYYMMDD`）を取って止まる。master 以外のブランチでは pull しない。

pull の前に Alfred の設定を dotfiles の外へ移す。以前の setup.sh は Alfred の設定フォルダを `~/dotfiles/alfred` へのリンクにしていた。今は `alfred/` を git 管理から外したので、pull すると `~/dotfiles/alfred` のファイルが消え、Alfred の設定を失う。

```bash
ls -l ~/Library/Application\ Support/Alfred/      # Alfred.alfredpreferences が ~/dotfiles/alfred を指していないか
cat ~/Library/Application\ Support/Alfred/prefs.json 2>/dev/null   # Sync folder を使っていれば current にパスがある
```

どちらかが `~/dotfiles/alfred` を指していたら、先に `cp -R ~/dotfiles/alfred ~/alfred-backup` で写しを取る。そのうえで Alfred の設定画面（Advanced → Syncing の Set preferences folder）で、Sync folder を dotfiles の外（写しの `~/alfred-backup` や iCloud Drive など）に移す。

```bash
cd ~/dotfiles
git status                  # 未コミットの変更を確かめる
git add -p && git commit    # 残したい変更は先にコミットする（要らなければ git restore で捨てる）
git pull --rebase           # 衝突したら直して git rebase --continue
git submodule update --init

make deploy-dry-run         # 何が退避・リンクされるかを先に見る
make deploy                 # リンク先に実体があれば <リンク先>.bak-YYYYMMDD に退避してから張る

make claude-settings-diff   # 今の ~/.claude/settings.json と生成結果の差分を見る
make claude-settings        # 残したい差分を base か company に移してから流す

make brew-bundle            # 仕事用 PC なら make brew-bundle-work
```

`make brew-bundle` は足りないものだけを入れ、入っているものは更新しない（`--no-upgrade`）。更新したいときは `make brew-upgrade` を流す。Brewfile に無いものは消さない（`brew bundle cleanup` はどこからも呼んでいない）。

Homebrew は公式でない tap の formula を、信頼を登録するまで読まない（`brew trust`）。Brewfile の `tap` の行に `trusted: true` を付けてあるので、`brew bundle` が tap の行を処理するときに信頼を登録する。手で `brew trust` を流す必要はない（入れ済みの formula では確かめた。新しい Mac で未導入の formula を入れる場面は試していない）。

取り込んだあと、`make doctor` で残っている手作業を確かめる。

## 仕事固有の設定は git 管理外のローカルファイルに置く

公開側のファイルは、次のローカルファイルを「あれば読む」だけにしている。どれも無くても動くので、個人 PC では作らなくてよい。

| ファイル | 役割 | 無いとき |
|---|---|---|
| `~/dotfiles/zsh/local.zsh` | マシン固有の zsh の関数・環境変数。`zsh/config.zsh` の末尾で読む | 何も読まない |
| `~/.claude/CLAUDE.company.md` | 仕事用の Claude Code への指示。`claude/CLAUDE.md` の末尾から `@` で読み込む | import が空振りするだけで、エラーは出ない |
| `~/.claude/settings.company.json` | 仕事用の Claude Code の設定（権限・フック・プラグインなど）。`make claude-settings` が base とマージする | base だけで生成する |
| `~/.dotfiles-private-words` | 公開してはいけない語のリスト（1 行 1 語）。`make check-private` が読む | `make check-private` が警告して失敗する。ほかには影響しない |
| `~/.config/spotlight-priority-files` | スキル spotlight-reindex-fix で優先して索引させるファイル（1 行 1 パス） | 優先取り込みを何もしない |
| `~/dotfiles/Brewfile.local` | 公開したくない tap・formula・mas のアプリ（仕事用の mas のアプリもここに置く） | `make brew-bundle-work` が飛ばす |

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
- Alfred の Sync folder（`prefs.json` の `current`）が Google Drive（`~/Library/CloudStorage/GoogleDrive-*`）を向いているか
- プロファイルが work のとき、仕事用のローカルファイル（「仕事固有の設定」の表のもの）がそろっているか
- SKK の辞書 `SKK-JISYO.L` が、macSKK（`~/Library/Containers/net.mtgto.inputmethod.macSKK/Data/Documents/Dictionaries/`）か AquaSKK（`~/Library/Application Support/AquaSKK/`）にあるか。vim の eskk はこの 2 か所を見る（`vim/.vimrc` の `g:eskk#large_dictionary`）。別の場所にあるなら `vim/.vimrc` の `s:skk_dict_aquaskk` を直す
- `alacritty --version` が 0.14.0 以上か。`config/alacritty/alacritty.toml` は `[general]` の `import` と `[terminal.shell]` を使う書式で、[Alacritty の CHANGELOG](https://github.com/alacritty/alacritty/blob/master/CHANGELOG.md) では 0.14.0 でこの書式に移った
- `brew bundle check --no-upgrade` で、Brewfile のうち入っていないもの（work なら `Brewfile.work`・`Brewfile.local` も）

プロファイルは setup.sh と同じく `DOTFILES_PROFILE` → `~/.config/dotfiles/profile` → personal の順に決める。仕事用のローカルファイルのうち、`~/.claude` に実体のまま置いた仕事用のスキル・rules・hooks は名前を公開できないので、`make doctor` では確かめない。

## 新しい Mac で setup.sh を最後まで流したことはまだ無い

Claude Code の外部スキルは、仕事用 PC の一時 HOME で `mise exec -- npx -y skills add coji/natural-japanese -g -a claude-code -y --skill natural-japanese` を流し、`~/.claude/skills/natural-japanese` に入ることを確かめた（2026-11-26、skills 1.9.0）。新しい Mac で setup.sh を最後まで流したことはまだ無い。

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
