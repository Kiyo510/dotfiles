# dotfiles の導入を、新しい Mac でも既存 PC でもコマンド一発で済ませる

新しい Mac の初回導入と、既存 PC で最新を取り込む作業を、同じ setup.sh 1 本で済ませる。何度流しても安全な作り（変える必要が無ければ何もしない）にし、どうしても手作業が残るものは最後に一覧で知らせる。2026-11-26 に `/grill-me` でユーザーと決めた。前の作業（`docs/sync-TODO.md` の Step 1〜8）が終わった状態から始める。

## 決定事項: 導入も更新も同じ setup.sh 1 本で済ませる

| # | 決めたこと |
|---|---|
| 1 | 新しい Mac も既存 PC も、同じ setup.sh を流す。setup.sh は何度流しても安全にする |
| 2 | 初回は curl のワンライナー、2 回目以降は `make setup` か zsh の関数 `dotfiles-sync`（どこからでも打てる）。どれも同じ setup.sh を流す |
| 3 | プロファイル（work／personal）は `~/.config/dotfiles/profile` に保存する。環境変数 `DOTFILES_PROFILE` があればそれを使い、ファイルに書く。どちらも無ければ「personal でよいか」を対話で聞く。端末でない（`[ -t 0 ]` が偽）ときは聞かずに personal。対話で決めたときもファイルに書き、端末でないときの personal は書かない（次に端末で流したときに聞くため）。`DOTFILES_PROFILE` が work／personal 以外なら止まり、ファイルの中身が不正なら決め直す（Step 2 の実装で決めた） |
| 4 | SSH 鍵は setup.sh が作り、gh で GitHub に登録する |
| 5 | 鍵は ed25519・パスフレーズ付き。パスフレーズは対話で入れ、`ssh-add --apple-use-keychain` でキーチェーンに保存する。`~/.ssh/config` に `Host github.com` の `UseKeychain yes`・`AddKeysToAgent yes`・`IdentityFile` が無ければ書き足す（`~/.ssh` は dotfiles で管理しない方針のまま。リンクにはしない） |
| 6 | 鍵の登録に失敗しても止めない。submodule は `.gitconfig` の https→ssh の書き換えを一時的に外して https で取り、最後に「未登録」と知らせる |
| 7 | brew bundle のあとに `mise install` を流し、Claude Code の外部スキルを `mise exec -- npx -y skills add ...` で入れる |
| 8 | `~/.tool-versions` を dotfiles に入れてリンクする（中身は golang の 1 行。python は mise の担当なので入れない）。setup.sh は `asdf plugin add golang`・`asdf install` のあとに `asdf/go/sync.sh` を流す。python の版（3.12.5）は `config/mise/config.toml` の `[tools]` に書く（実機の mise が `~/.tool-versions` の python の行を読んでいたため。2026-11-26 の Step 5 でユーザーが選んだ） |
| 9・10 | Alfred の Sync folder は Google Drive に置く。setup.sh は `~/.config/dotfiles/alfred-sync-folder` にパスがあればそれを使い、無ければ `~/Library/CloudStorage/*/` の下で `Alfred.alfredpreferences` を探す。ちょうど 1 つ見つかれば `prefs.json` の `current` を向け直し、パスをファイルに書く。見つからない、または複数あれば、Alfred の設定画面で指定する手順を案内して進む |
| 11 | `prefs.json` の `current` か Alfred の設定フォルダのリンクが `~/dotfiles/alfred` を指していたら、pull の前に `~/alfred-backup-YYYYMMDD` へ写し、「Sync folder を Google Drive に移してから、もう一度流す」と表示して止まる。自動では移さない。同じ日の写しが既にあれば、名前の末尾に `-HHMMSS` を足す |
| 12 | 仕事用のローカルファイル（`zsh/local.zsh`・`~/.claude/CLAUDE.company.md`・`~/.claude/settings.company.json`・`~/.dotfiles-private-words`・`~/.config/spotlight-priority-files`・`Brewfile.local`、`~/.claude` に実体のまま置いた仕事用のスキル・rules・hooks）は手作業のまま。README に一覧と置き場所を書く |
| 13 | setup.sh の最後に、残っている手作業だけを一覧で出す。単体では `make doctor` で流せる。終了コードは常に 0 |
| 14 | 2 回目以降は、変える必要が無ければ何もしない。macOS の設定は値が違うものだけを書き、変えたときだけ `killall` する。VSCode の設定は正しいリンクなら何もしない。brew bundle は `--no-upgrade` を既定にし、更新は `make brew-upgrade` に分ける。外部スキルは入っていれば飛ばす。Go のツール（`asdf/go/sync.sh` の `go install <ツール>@latest`）は対象外で、毎回流して更新も兼ねる（2026-11-26 の Step 5 でユーザーが選んだ） |
| 15 | `~/dotfiles` に未コミットの変更があれば、ファイルを表示して止まる（`git stash` はやめる）。master 以外のブランチにいれば pull せずに進む。push していないコミットは `git pull --rebase` で載せ直し、衝突したら `git rebase --abort` で pull の前の状態に戻して止まる。追跡していないファイル（`git add` していないもの）は未コミットの変更に数えない（pull で上書きされず、同じパスのファイルが入ってくるときは pull が失敗して止まるため。2026-11-26 にユーザーが選んだ） |
| 16 | brew bundle が失敗しても止めない。入らなかったものは `make doctor` が `brew bundle check` で出す |
| 17 | CI は対話を飛ばし（`DOTFILES_PROFILE=personal`、鍵は作らない）、setup.sh を 2 回流して 2 回目に変化が無いことを確かめる |
| 18 | 順番は Homebrew → clone → link → … にする。まっさらな Mac には git が無いが、Homebrew のインストーラーが Command Line Tools（Apple の git を含む）を入れる。普段使う git は brew bundle で入る Homebrew の git（`Brewfile:119`）で、`brew shellenv` が PATH の先頭に置く |

setup.sh の流れ（目標）:

1. Homebrew が無ければ入れ、今のシェルで `brew shellenv` を読む（パスワードの入力が 1 回ある）
2. `~/dotfiles` が無ければ https で clone する。あれば、未コミットの変更と Alfred の場所を確かめてから pull する（`DOTFILES_NO_UPDATE=true` なら pull しない）
3. プロファイルを決める
4. link.sh
5. brew bundle（`--no-upgrade`。work なら仕事用も。失敗しても進む）
6. Claude Code の settings.json（無いときだけ生成）
7. SSH 鍵の作成と GitHub への登録（端末のときだけ）
8. submodule（SSH が通ればそのまま、通らなければ https）
9. `mise install` と外部スキル
10. asdf の go と Go のツール
11. Alfred の Sync folder
12. macOS の設定、z
13. `make doctor`

## どの段階も一時 HOME とスタブで 2 回流して確かめる

- 実際の Mac の設定を書き換えないよう、一時 HOME とスタブ（`defaults`・`killall`・`npx`・`code`・`asdf`・`gh`・`ssh-keygen` など）で試す。`docs/sync-TODO.md` の Step 8 で使った方法（コマンドと出力をスクラッチパッドの `evidence/` に残す）に従う
- 各段階で「2 回続けて流し、2 回目に変化が出ない」ことを、その段階で足した処理について確かめる
- コミットの前に `make check-private` が 0 件、`bash -n setup.sh` が通る
- push はユーザーの指示があるまでしない

## Step 1: setup.sh の土台を、順番の入れ替えと安全な更新にする

**完了条件**

- setup.sh の冒頭で Homebrew を入れてから clone する（決定 18）。clone の前に git を使う処理が無い
- `~/dotfiles` があるときの更新から `git stash`・`git checkout master` を消した。追跡済みのファイルに未コミットの変更があれば、`git status --short`（追跡していないファイルは除く）を表示して終了コード 1 で止まる。master 以外のブランチなら pull せずに進む。master なら `git pull --rebase`、衝突したら pull の前の状態に戻して止まる（決定 15）
- README の「setup.sh は `git stash` してから pull する」という説明を、新しい止まり方に合わせて直した（README 全体の書き直しは Step 10）
- pull の前に Alfred の場所を確かめ、`~/dotfiles/alfred` を指していれば写しを取って止まる（決定 11）。判定に使う `prefs.json` の `current` とリンク先の両方を試した
- `DOTFILES_NO_UPDATE=true` のときは今までどおり pull しない
- 一時 clone で、変更なし／未コミットの変更あり／master 以外のブランチ／Alfred が `~/dotfiles/alfred` を指す、の 4 通りを試した

**進み具合**: 完了（9f1718f・48fd994）

申し送り:

- 試験は一時 HOME とローカルの bare リポジトリ（`.gitconfig` の `insteadOf` で https の URL を向ける）で、setup.sh の link.sh を source する行以降を切った写しを流した。link.sh より後は Step 1 の範囲外なので通していない
- 実機の Alfred（`prefs.json` の `current` と設定フォルダのリンク）は今も `~/dotfiles/alfred` を指す（読むだけで確かめた）。この Mac で setup.sh を流すと、写しを取って止まる。Step 7 を実機で試す前に、Sync folder を Google Drive に移す
- Alfred の確かめはブランチの判定より前にあるので、master 以外のブランチ（pull しない）でも止まる
- 既存の不具合（Step 1 では直していない）: `~/z` が既にあると、`command -v z` は bash では偽になる（z はシェル関数）ので、`git clone rupa/z` が失敗して `set -e` で止まる。2 回目以降を安全にする Step 3 か Step 9 で扱う

## Step 2: プロファイルを専用ファイルに保存する

**完了条件**

- 決定 3 のとおり、`DOTFILES_PROFILE` → `~/.config/dotfiles/profile` → 対話（端末のときだけ）→ personal の順に決まる。環境変数で決まったときはファイルに書く
- `brew-bundle-work` を流すかどうかが、決まったプロファイルに従う
- 環境変数あり／ファイルだけ／どちらも無く端末（「はい」「いいえ」の両方）／どちらも無く端末でない、を試した
- README の `DOTFILES_PROFILE=work` の説明が、2 回目以降は付けなくてよいことを含む

**進み具合**: 完了（7a7ae21）

申し送り:

- 試験は一時 HOME で、setup.sh の Claude Code の settings.json より前を、link.sh をスタブにし、make をスタブにして流した（`DOTFILES_NO_UPDATE=true`）。端末ありは `script -q /dev/null` で擬似端末を作った。macOS の `script` は入力のパイプが閉じると ^D を送るので、`(sleep 2; printf 'n\n'; sleep 3) | script ...` のように子が read するまでパイプを開けておく。Step 6 の鍵のパスフレーズなど、ほかの対話を試すときも同じ
- bash の文字列で、変数の直後に全角の文字（「（」など）を置くと、変数名の一部と読まれて `unbound variable` で止まる。`${VAR}（` のように波括弧で囲む
- 実機の `~/.config/dotfiles/profile` はまだ無い。この Mac で次に setup.sh を端末で流すと確認が出る

## Step 3: 2 回目以降の副作用を無くす

**完了条件**

- `zsh/macos_defaults.sh` は、`defaults read` の値と違う項目だけを書き、1 つでも書いたときだけ `killall` する。`-bool` と `-int` で `defaults read` の表し方が違う（true が `1` になる）ことを踏まえて比べる。2 回目は `defaults write` も `killall` も走らない（スタブの呼び出し記録で確かめる）
- VSCode の settings.json・keybindings.json は link.sh の対応表に移し、`vscode/sync.sh` は拡張の同期だけにする。2 回目に退避ファイル（`settings_<時刻>.json`）が増えない
- `make brew-bundle`・`brew-bundle-work` は `--no-upgrade` で流す。更新は新しい `make brew-upgrade` で行う
- setup.sh は brew bundle が失敗しても止まらない（決定 16）。失敗したことは標準エラーに出す
- 外部スキルは `~/.agents/skills/<名前>` があれば飛ばす（この段階では npx の呼び出し方は今のまま。mise 経由は Step 5）

**進み具合**: 完了（441b580・2549f70・6e7d475・79dbcac・35a617b・e926be4）

申し送り:

- 試験は一時 HOME に作業ツリーを写し（vscode/sync.sh が `extensions` を書き戻すので本物を使わない）、`defaults`（型と値をファイルに持つ）・`killall`・`brew`・`code`・`npx`・`asdf`・`git`・`zsh` をスタブにして、`env -i` で setup.sh を最後まで 2 回流した。2 回目は defaults write・killall・npx・`code --install-extension` が 0 件、link.sh が「変更 0 件」、VSCode の退避ファイルが 0 件。brew を失敗させた work プロファイルの実行でも、共通と仕事用の両方が呼ばれて最後まで進んだ。Step 9 の CI の判定を作るときに、この試験スクリプトの作りが流用できる
- Step 1 の申し送りにあった z の不具合（2 回目に `git clone rupa/z` が失敗して止まる）は、`~/z` の有無で判定するように直した（35a617b）
- 仕様に無いが入れたもの: `vscode/sync.sh` は入っている拡張を入れ直さない（`set -x` も外した）。Makefile に仕事用だけを流す `brew-bundle-work-only` を作り、setup.sh は work のとき `brew-bundle` と別々に流す（共通の失敗で仕事用が飛ばないように）。README:13 の「work だと `make brew-bundle-work` になる」は結果が同じなので残した。Step 10 で直す
- この Mac の `defaults read-type -g KeyRepeat` は float なので、実機で次に流すと KeyRepeat は `-int` で書き直され、killall が 1 回走る。3 回目からは走らない
- `com.apple.mouse.scaling` は以前どおり文字列の "3" で書く。システム設定が float で書き戻すと毎回書き直しになる。実機で 2 回目に書かれるようなら型を見直す（【未検証】）

## Step 4: どこからでも流せる zsh の関数 dotfiles-sync を置く

**完了条件**

- `zsh/config.zsh` に `dotfiles-sync` があり、`~/dotfiles/setup.sh` を流す（どのディレクトリからでも）
- 引数や環境変数（`DOTFILES_PROFILE` など）がそのまま setup.sh に渡る
- `make setup` と同じものを流していることを README に書いた

**進み具合**: 完了（5e19314・173117c）

申し送り:

- 関数は `bash "$HOME/dotfiles/setup.sh" "$@"`。パスは setup.sh の `PROJECT_ROOT` に合わせ、実行ビットに頼らないよう bash で起こす。setup.sh は git や make を使う前に自分で `cd "$PROJECT_ROOT"` するので、どこから流しても同じに動く
- 試験は一時 HOME の `~/dotfiles/setup.sh` を、受け取った引数・`$PWD`・`DOTFILES_PROFILE` を書き出すスタブにし、リポジトリの `zsh/config.zsh` を読んだ zsh（`zinit`・`compinit` は空の関数、`~/z/z.sh` は空ファイル）から、別のディレクトリで打った。空白入り・空文字の引数、前に付けた `DOTFILES_PROFILE=work`、export した環境変数がそのまま届き、前に付けた代入は呼び出し元に残らなかった。本物の setup.sh は通していない（2 回目の振る舞いは Step 3 と Step 9 の範囲）

## Step 5: Node・外部スキル・Go を setup.sh の中で入れる

**完了条件**

- brew bundle のあとに `mise install` を流す。外部スキルは `mise exec -- npx -y skills add ...` で入れる（決定 7）
- `~/.tool-versions`（golang の 1 行）が dotfiles にあり、link.sh の対応表から `~/.tool-versions` にリンクされる。今の `~/.tool-versions` にある python の行は入れない（決定 8）
- setup.sh は `asdf plugin add golang`（入っていれば何もしない）と `asdf install` を流してから `asdf/go/sync.sh` を流す
- 2 回目は `mise install`・`asdf install` が何も入れず、外部スキルも飛ばされる
- README の「`mise install` のあと npx を手で流す」手順と、外部スキルの【未確認】を、この段階の結果に合わせて直した

**進み具合**: 完了（0b892aa・78d17f5・1ea7d53・377ddbc・25e0afb。決定 8・14 の追記は 0cc30d7）

申し送り:

- 試験は Step 3 の run.sh を流用し、mise（`config.toml` の `[tools]` を読んで入れた版をファイルに持つ）・asdf（`~/.tool-versions` を読む）・npx（mise exec から起こされたかを記録）をスタブにして、一時 HOME で setup.sh を 2 回流した。2 回目は mise・asdf が入れた版 0、npx 0 回、link.sh「変更 0 件」。実機の mise 2026.11.2・asdf 0.20.2 でも、入っている版は入れ直さず、`asdf plugin add golang` は入っていれば exit 0 で何もしないことを確かめた。asdf は今いるディレクトリに関わらず `~/.tool-versions` も読む
- 外部スキルが入っているかの判定先を `~/.agents/skills` から `~/.claude/skills` に変えた（0b892aa。Step 3 の完了条件の文面とは違う）。skills 1.9.0 は `-a claude-code` だけだと `~/.claude/skills` に直接コピーし、`~/.agents/skills` を作らないため（一時 HOME で本物の `mise exec -- npx -y skills add` を流して確かめた）。古い版で入れたもの（この Mac）は `~/.claude/skills` から `~/.agents/skills` へのリンクなので、どちらも飛ばせる
- 仕様に無いが入れたもの: `mise install`・`skills add`・asdf・`asdf/go/sync.sh` が失敗しても、標準エラーに出して先へ進む（決定 6・16 と同じ方針）。Go の処理は macOS の設定より前に移し（流れの目標の 9→10→12）、`asdf which go` での判定は外した
- ユーザーの判断（2026-11-26）: Go のツールは決定 14 の対象外で、2 回目以降も `go install <ツール>@latest` を毎回流す。Step 9 の CI の判定に Go のツールを入れない。python 3.12.5 は `config/mise/config.toml` に移した（実機の mise が `~/.tool-versions` の python の行を読んでいたため）
- 実機の `~/.tool-versions` はまだ python の行を含む実体のファイル。次に setup.sh を流すと、link.sh が `~/.tool-versions.bak-YYYYMMDD` に退避してリンクに置き換える。asdf の python 3.12.5 は残るが、`~/.tool-versions` からは参照されなくなる

## Step 6: SSH 鍵を作って GitHub に登録し、submodule を取る

**完了条件**

- `ssh -T git@github.com` で認証が通るなら何もしない。判定は出力の「successfully authenticated」で行う（このコマンドは成功しても終了コード 1 を返す）
- 通らず、端末のときは、`~/.ssh/id_ed25519` が無ければ `ssh-keygen -t ed25519` でパスフレーズ付きの鍵を作り、`ssh-add --apple-use-keychain` で登録する。`~/.ssh/config` に足りない行だけを書き足す（決定 5）
- gh が未ログインなら `gh auth login --web -s admin:public_key`、ログイン済みで権限が足りなければ `gh auth refresh -s admin:public_key` のあと、`gh ssh-key add` で公開鍵を登録する
- どこかで失敗しても止めずに進む（決定 6）。端末でないときは鍵の処理を飛ばす
- submodule は、SSH が通れば `git submodule update --init`、通らなければ `.gitconfig` の書き換えを外して https で取る
- スタブ（`ssh`・`ssh-keygen`・`ssh-add`・`gh`）で、登録済み／新規／gh の認証を途中でやめた／端末でない、を試した。実際の鍵の作成と登録は、ユーザーの手元で 1 回確かめる（【未検証】として残す）

**進み具合**: 完了（c783602・7f30f0b）

申し送り:

- 試験は Step 5 の run.sh を縮めて流用し、一時 HOME で `ssh`（状態ファイルがあれば「successfully authenticated」と終了コード 1）・`ssh-keygen`（標準入力からパスフレーズを 1 行読む）・`ssh-add`・`gh`（未ログイン／権限なし／ログイン済み、login を途中でやめる、`ssh-key add` で登録済みにする）・`git`（`GIT_CONFIG_GLOBAL` の値を記録）をスタブにし、場面ごとに setup.sh を 2 回流した。端末ありは `script -q /dev/null`。完了条件の 4 通りに加えて、ログイン済みで `admin:public_key` が無い場面（refresh を通る）も試した。`~/.ssh/config` は、別の Host の塊がある既存の config に足りない 2 行だけが足され、どの場面でも 2 回目に重複しなかった
- `GIT_CONFIG_GLOBAL=/dev/null` で https→ssh の書き換えが外れることは、本物の git 2.56.0 で、このリポジトリの `.gitconfig` を読む一時 HOME から submodule を取って確かめた（`GIT_SSH_COMMAND=false` でも取れ、付けない対照は ssh に行って失敗した）
- 【未検証】本物の `ssh-keygen` のパスフレーズの対話（/dev/tty から 2 回読む）、本物の `gh auth status` の出力に `admin:public_key` が出るか、`gh ssh-key add` の直後に `ssh -T` が通るか。ユーザーの手元で次に setup.sh を流すときに確かめる。【推論: この Mac は ssh -T が通る】鍵の処理は飛ばされる
- 仕様に無いが入れたもの: `ssh -T` に `BatchMode=yes`・`StrictHostKeyChecking=accept-new`・`ConnectTimeout=10` を付けた。accept-new なので、端末でないとき（CI）も `~/.ssh/known_hosts` に github.com が書かれうる。Step 9 の「2 回目に変化が無い」の判定を作るときに意識する。`gh auth login` には `-h github.com -p ssh --skip-ssh-key` を付けた（`-p ssh` は gh の git_protocol を ssh にする。`--skip-ssh-key` は gh 自身の鍵のアップロードの問いを飛ばす）。`gh ssh-key add` の題名は `hostname -s`。submodule の取得が失敗しても標準エラーに出して進む
- 未登録のまま流し直すと、`ssh-add` と gh の login はもう一度呼ばれる（続きからやり直すため）。鍵が既にあれば作り直さない。ユーザーが ssh-keygen で空のパスフレーズを入れると、パスフレーズ無しの鍵になる（拒んではいない）
- 決定 6 の「最後に『未登録』と知らせる」は、今は失敗したその場で標準エラーに出すだけ。最後にまとめて出すのは Step 8 の `make doctor`
- README は、手作業 1 番目の「submodule を手で取る」を「登録に失敗したら端末で流し直す」に直しただけ。「既存の個人 PC」の節にある `git submodule update --init` の行は Step 10 で消す

## Step 7: Alfred の Sync folder を Google Drive に向け直す

**完了条件**

- 決定 9・10 のとおりに探し、ちょうど 1 つ見つかれば `prefs.json` の `current` を向け直す。向け直す前に Alfred が動いていれば止め、終わったら起動し直す
- `current` が既にそのパスなら何もしない
- 見つからない、または複数見つかったら、GUI で指定する手順（Advanced → Syncing の Set preferences folder）を表示して進む
- 一時 HOME で、設定ファイルあり／見つかった 1 つ／0 個／2 個、を試した。実際の Alfred で `prefs.json` を書き換えて読み込まれるかは、ユーザーの手元で 1 回確かめる（【未検証】として残す）

**進み具合**: 完了（9916b8a・310c62f）

申し送り:

- 試験は Step 6 の run.sh を縮めて流用し、一時 HOME で `pgrep`（状態ファイルがあれば Alfred が動いている）・`osascript`（quit で止まる。止まらない場面も作れる）・`open`（起動した時点の `current` を記録）・`sleep` をスタブにし、`plutil` は本物を一時 HOME の中のファイルにだけ使って、場面ごとに setup.sh を 2 回流した。完了条件の 4 通りに加え、設定ファイルのパスの末尾に `/` がある、`current` が既にそのパス、`prefs.json` が無い（新しい Mac）、Alfred が止まらない、`current` が `~/dotfiles/alfred` のまま、を試した。どの場面も 2 回目に `prefs.json` と `alfred-sync-folder` の shasum が変わらず、Alfred の停止・起動も呼ばれなかった。実機の Alfred と `~/Library` には触っていない
- 【未検証】実際の Alfred 5 が、止めている間に書き換えた `prefs.json` の `current` を起動時に読み込むか。setup.sh が作った `prefs.json`（新しい Mac で Alfred を一度も起動していないとき）を読むか。プロセス名 `Alfred` とバンドル ID `com.runningwithcrayons.Alfred` は、この Mac の `/Applications/Alfred 5.app` の Info.plist と `pgrep -lx Alfred` で読んで確かめた。Sync folder を Google Drive に移したあと、ユーザーの手元で setup.sh を流して確かめる
- 仕様に無いが入れたもの: 探すのは `~/Library/CloudStorage/*/` から 4 階層まで（Drive 全体を辿ると遅いため。5 階層より深いと「見つからない」の案内になる）。設定ファイルのパスが無いディレクトリなら CloudStorage を探し直す。末尾の `/` は外して比べ、ファイルにも外して書き直す。Alfred が 10 秒で止まらなければ書き換えずに案内を出す。`prefs.json` が無ければ作る（空の `{}` には `plutil -replace` が効かないので、XML で作ってから JSON にする）。`current` が `~/dotfiles/alfred` のままなら、`DOTFILES_NO_UPDATE=true` で pull の前の確かめを通らなくても向け直さない（決定 11）。2 個以上見つかったときの案内に、使うパスを `alfred-sync-folder` に書けば決まることを添えた
- `current` が既にそのパスでも、`alfred-sync-folder` が無ければ書く（決定 10。`prefs.json` と Alfred には触らない）
- 実機は今も `current` が `~/dotfiles/alfred` を指す。この Mac で流すと、pull の前の確かめ（Step 1）で写しを取って止まる。`DOTFILES_NO_UPDATE=true` なら案内だけを出して進む
- README は手作業 2 番目を「setup.sh が向け直せなかったときだけ設定画面で指定する」に直した。全体の書き直しは Step 10

## Step 8: 残りの手作業を確かめる make doctor を作り、setup.sh の最後で流す

**完了条件**

- `make doctor`（`scripts/doctor.sh`）が次を確かめ、残っているものだけを表示する。何も無ければ「完了」とだけ出す。終了コードは常に 0
  - SSH 鍵が GitHub に登録されているか
  - Alfred の Sync folder が Google Drive を向いているか
  - （work のとき）決定 12 のローカルファイルがそろっているか。ただし `~/.claude` に実体のまま置いた仕事用のスキル・rules・hooks は確かめない（名前を公開できず、外部スキルも `~/.claude/skills` に実体で入るので、名前を出さない判定では欠けているかを見分けられないため。2026-11-26 にユーザーが選んだ）。README にその旨を書く
  - SKK の辞書（macSKK か AquaSKK の `SKK-JISYO.L`）があるか
  - `alacritty --version` が 0.14.0 以上か
  - `brew bundle check --no-upgrade` で入っていないもの（work なら仕事用も）
- setup.sh の最後で `make doctor` を流す
- README の「AquaSKK の辞書パスを確かめる」と「未確認のこと（Alacritty）」の節を、`make doctor` の説明に置き換えた

**進み具合**: 完了（d6cbdb2・87ca1f2・ea5d64c・baaecd8）

申し送り:

- 試験は一時 HOME に作業ツリーを写し（`zsh/local.zsh`・`Brewfile.local` は持ち込まない）、`ssh`（状態ファイルがあれば「successfully authenticated」と終了コード 1）・`brew`（`bundle check` に、状態ファイルの行を本物と同じ「→ …」の形で標準エラーに出して終了コード 1）・`alacritty`（状態ファイルの版を出す）をスタブにし、`plutil` は本物を一時 HOME の中のファイルにだけ使って、`env -i` で `make doctor` を場面ごとに 2 回流した。項目ごとに「残っている／そろっている」の両方を流し（20 場面）、どの場面も 2 回とも exit=0、そろっている場面は「完了」の 1 行だけだった。setup.sh を最後まで流す試験（Step 7 の run.sh を縮めたもの）でも、末尾で doctor が走り、`~/.config/dotfiles/profile` の work が渡り、そのあと `exec zsh` に進んで exit=0。実機の `~/Library`・`~/.ssh`・Homebrew には触っていない。`brew bundle check --verbose` の出力の形は、この Mac の Homebrew 7.0.16 のソース（`Library/Homebrew/bundle/subcommand/check.rb`）を読んで合わせた。本物の brew では流していない（【未検証】。形が違っても「brew bundle check が失敗した」として 1 件出るので、「完了」にはならない）
- 仕様に無いが入れたもの: alacritty が無い・`alacritty --version` から版を読めない・brew が無い・`prefs.json` が無い、をそれぞれ 1 件として出す（黙って「完了」にしないため）。案内の make のターゲットはプロファイルで変える（work なら `make brew-bundle-work`）。README の make のターゲット表に `make doctor` を足した（Step 10 の完了条件の 1 つを先に済ませた）
- doctor は `ssh -T` を setup.sh と同じ `StrictHostKeyChecking=accept-new` で流すので、github.com に初めて繋ぐ HOME では `~/.ssh/known_hosts` に書く。setup.sh から流すときは setup.sh の `ssh -T` が先に書いている。Step 9 の「2 回目に変化が無い」の判定を作るときに意識する
- Alfred の判定は `current` が `~/Library/CloudStorage/GoogleDrive-` で始まるかだけ。setup.sh（Step 7）は `alfred-sync-folder` のパスか `~/Library/CloudStorage/*/` の下（Dropbox なども含む）を使うので、Google Drive 以外へ向け直すと doctor は残っていると出す（決定 9 に合わせた）。【未検証】本物の Alfred 5 が `current` を `$HOME` から始まる絶対パスで書くか（`~` で書くと doctor が誤って出す）
- doctor は `DOTFILES_PROFILE` が work／personal 以外なら personal として扱い、止まらない（setup.sh は止まる）。setup.sh からは決まった値を渡すので、ずれるのは単体の `make doctor` だけ

## Step 9: CI で setup.sh を 2 回流し、2 回目に変化が無いことを確かめる

**完了条件**

- CI は `DOTFILES_PROFILE=personal` と `DOTFILES_NO_UPDATE=true` で setup.sh を流す。対話の処理（プロファイルの確認・鍵の作成・gh の認証）は端末でないので飛ばされる
- 同じジョブで 2 回目を流し、次をすべて満たさなければ失敗にする: link.sh が「変更 0 件」、brew の新規インストールが 0 件、`killall` が走らない、`git status --porcelain` が空
- `make doctor` の結果はログに出すだけで、CI の合否には使わない
- ローカルでは一時 HOME とスタブで、2 回流す手順を同じ判定で試した。GitHub Actions での実行は push のあとに確かめる（push はユーザーの指示を待つ）

**進み具合**: 完了（26bc6e1・f91ac0d・255f238・6373530・81f7c58）。GitHub Actions での実行も 2026-11-28 に確かめた（run 46110135013 で 2 回目の判定がすべて OK）

申し送り:

- 判定は `scripts/check-second-run.sh`。setup.sh を流し終えた HOME で 2 回目を流し、完了条件の 4 つに加えて「2 回目が exit 0 で終わる」を見る。brew は、brew bundle の節（make が出す `brew bundle ... --file=` の行から「`brew bundle` complete!／failed!」まで）にある Installing・Upgrading・Reinstalling・Tapping の行と、前後の `brew list --versions` の差の両方で判定する。節の外を見ると、本物の `code` が出す「Installing extensions...」まで数えてしまう。killall は PATH の先頭に置いた記録用の包みで数える。2 回目は `env -u SKIP_BREW_BUNDLE` で brew bundle を必ず流し、流れていなければ外れにする（空振りを防ぐ）。Go のツール・make doctor・`~/.ssh/known_hosts` は判定に入れない
- `exec zsh` は stdin を読む。`</dev/null` なら即 exit 0、読める stdin があるとそれを実行する。CI の 1 回目と判定スクリプトの 2 回目は `</dev/null` で流す
- 試験は Step 3〜8 の run.sh の作りで、一時 HOME とスタブを使って流した。場面は、通る ok・cache-hit と、落ちる ng-link・ng-killall・ng-brew・ng-git・ng-brewlist・ng-vscode-old・ng-vscode-dump・ng-cache-nounset、それに絞る前の判定で ok が誤って落ちる old-judge-ok。どれも想定どおりだった。`code` のスタブは今の VSCode に合わせ、小文字の一覧・拡張パックの依存・入れられない拡張（exit 1）・「Installing extensions...」を出す
- 試験で実機の Homebrew に触れた（2026-11-26 21:17）。brew のスタブを消した場面で、setup.sh の `load_brew` が `/opt/homebrew/bin/brew` を直に見つけ、本物の brew bundle が流れた。npm のグローバル 2 件と dagger の tap の rebase は、ユーザーの指示で戻した。tap の更新と `/opt/homebrew/opt/terraform` のリンク（向き先は前からある Cellar の版）は残っている。formula・cask の新規インストールは 0 件だった。今後の試験では brew のスタブを消さない（`load_brew` が PATH の外を探すため）
- 仕様に無いが入れたもの（ユーザーが選んだ）: vscode/sync.sh は拡張を入れられなくても止めない。一覧の書き戻しは `make sync-vscode`（`--dump`）のときだけにした。Step 3 の申し送りの「VSCode の退避ファイルが 0 件」とは別に、setup.sh から毎回書き戻すと `vscode/extensions` が流すたびに変わり、2 回目の setup.sh が「未コミットの変更」で止まっていたため。`vscode/extensions` は、この Mac の今の一覧（小文字。bung87.rails・GitHub.copilot が消え、5 件増えた）に入れ替えた。bung87.rails はこの Mac の VSCode からも外した
- 仕様に無いが入れたもの（実装者が決めた。ユーザーの確認待ち）: CI はキャッシュが当たっても `SKIP_BREW_BUNDLE` を立てない。tap と npm はキャッシュに入らないので、1 回目を飛ばすと 2 回目に初めて入り、判定が外れるため。キャッシュ（Cellar・Caskroom）は 2026-11-27 にやめた（7f4abb8）。キャッシュは /opt/homebrew/bin のリンクを戻さないので、当たると node などのコマンドが無く npm の行が落ちていたため
- 【未検証】本物の runner で 2 回目が通るか。→ 2026-11-28 に確認済み。本物の runner で 2 回目の判定がすべて OK になった（run 46110135013 など）。actionlint は入っていないので流していない（ruby で YAML を読めることだけ確かめた）

## Step 10: README を「コマンド一発」の手順に書き直す

**完了条件**

- 新しい Mac は curl のワンライナー、既存 PC は `dotfiles-sync`（または `make setup`）だけで済むことが冒頭にある
- 既存 PC の 8 手順の節を消し、setup.sh が止まる場面（未コミットの変更・Alfred の移行・pull の衝突）と、そのときにすることを書いた
- 対話で聞かれること（Homebrew のパスワード、プロファイル、鍵のパスフレーズ、gh のブラウザ認証）を書いた
- 仕事用のローカルファイルの一覧と置き場所がある（決定 12）
- `make doctor`・`make brew-upgrade` が make のターゲット表にある
- 社名・社内ホスト・社内スキル名を書いていない。`make check-private` が 0 件

**進み具合**: 完了（9b89399）。`make check-private` は「仕事固有語は 0 件です。」。ドキュメントだけのコミットなので spec-verifier の照合は省いた

申し送り:

- 止まる場面は完了条件の 3 つに、setup.sh が実際に止まる「Homebrew を入れたのに brew が見つからない」「DOTFILES_PROFILE が不正」を足して 5 つにした。止まらずに進むもの（VSCode の拡張が入らない等）も同じ節に書いた
- 鍵のパスフレーズの行には「本物の鍵の作成と登録は、まだ手元で通していない」と注記した（Step 9 の【未検証】と同じ）
- 仕事用のローカルファイルの表に「`~/.claude` の下に実体のまま置いた仕事用のスキル・rules・hooks」の行を足し、置いたあとに `make claude-settings` を流し直すと書いた
- 「setup.sh がすること」（14 手順）と「CI は setup.sh を 2 回流す」の節を足した。CI の結果は 2026-11-28 に確かめた（Step 9 の進み具合）
- Step 9 の「CI はキャッシュが当たっても SKIP_BREW_BUNDLE を立てない」は、まだユーザーの確認待ち
