#!/bin/bash
cat <<'EOF'

  __          __       ___      ___
 /\ \        /\ \__  /'___\ __ /\_ \
 \_\ \    ___\ \ ,_\/\ \__//\_\\//\ \      __    ____
 /'_` \  / __`\ \ \/\ \ ,__\/\ \ \ \ \   /'__`\ /',__\
/\ \L\ \/\ \L\ \ \ \_\ \ \_/\ \ \ \_\ \_/\  __//\__, `\
\ \___,_\ \____/\ \__\\ \_\  \ \_\/\____\ \____\/\____/
 \/__,_ /\/___/  \/__/ \/_/   \/_/\/____/\/____/\/___/


EOF

set -eu

PROJECT_ROOT="$HOME/dotfiles"
ALFRED_DIR="$HOME/Library/Application Support/Alfred"

echo "start setup..."

# Homebrew のインストーラは今のシェルの PATH を通さないので、ここで shellenv を読む。
# ログインシェルでは zsh/.zprofile が読む。~/.zprofile はそこへのリンクなので追記しない（追記するとリポジトリのファイルが変わる）
load_brew() {
    for brew_bin in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        if [ -x "$brew_bin" ]; then
            eval "$("$brew_bin" shellenv)"
            return 0
        fi
    done
    return 1
}

# Homebrew を clone より先に入れる。まっさらな Mac には git が無く、Homebrew のインストーラが
# Command Line Tools（Apple の git を含む）を入れるため。ここより前で git を使わない
if ! command -v brew >/dev/null 2>&1 && ! load_brew; then
    # Install homebrew: https://brew.sh/
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    load_brew || { echo "Homebrew を入れたが brew が見つからない" >&2; exit 1; }
fi

# 以前の setup.sh は Alfred の設定フォルダを ~/dotfiles/alfred に置いていた。alfred/ は git 管理から外したので、
# 古い版から pull すると ~/dotfiles/alfred が消え、Alfred の設定を失う。prefs.json の current と
# 設定フォルダのリンク先のどちらかが ~/dotfiles/alfred を指していれば、写しを取って止まる
alfred_uses_dotfiles() {
    local current="" link=""
    if [ -f "$ALFRED_DIR/prefs.json" ]; then
        current="$(plutil -extract current raw -o - "$ALFRED_DIR/prefs.json" 2>/dev/null || true)"
    fi
    if [ -L "$ALFRED_DIR/Alfred.alfredpreferences" ]; then
        link="$(readlink "$ALFRED_DIR/Alfred.alfredpreferences")"
    fi
    case "$current" in "$PROJECT_ROOT/alfred"|"$PROJECT_ROOT/alfred/"*) return 0 ;; esac
    case "$link" in "$PROJECT_ROOT/alfred"|"$PROJECT_ROOT/alfred/"*) return 0 ;; esac
    return 1
}

stop_for_alfred() {
    local backup="$HOME/alfred-backup-$(date +%Y%m%d)"
    if [ -e "$backup" ]; then
        backup="$backup-$(date +%H%M%S)"
    fi
    echo "Alfred の設定フォルダが $PROJECT_ROOT/alfred を指しています。" >&2
    if [ -d "$PROJECT_ROOT/alfred" ]; then
        cp -R "$PROJECT_ROOT/alfred" "$backup"
        echo "写しを $backup に取りました。" >&2
    fi
    echo "Alfred の設定画面（Advanced → Syncing の Set preferences folder）で Sync folder を Google Drive に移してから、もう一度流してください。" >&2
    exit 1
}

# 未コミットの変更があれば止める（stash すると戻し忘れて見えなくなるので、しない）。
# master 以外のブランチでは作業中とみなして pull しない。push していないコミットは --rebase で載せ直す
update_dotfiles() {
    cd "$PROJECT_ROOT"
    if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
        echo "$PROJECT_ROOT に未コミットの変更があるので止めます。コミットするか捨ててから、もう一度流してください。" >&2
        git status --short --untracked-files=no >&2
        exit 1
    fi
    if alfred_uses_dotfiles; then
        stop_for_alfred
    fi
    local branch
    branch="$(git symbolic-ref --short -q HEAD || true)"
    if [ "$branch" != "master" ]; then
        echo "master 以外（${branch:-detached HEAD}）にいるので pull しません"
        return 0
    fi
    if ! git pull --rebase origin master; then
        if [ -d "$(git rev-parse --git-path rebase-merge)" ] || [ -d "$(git rev-parse --git-path rebase-apply)" ]; then
            git rebase --abort
        fi
        echo "git pull --rebase origin master が失敗したので止めます（pull の前の状態に戻しました）。$PROJECT_ROOT で手で pull し、衝突を直してから、もう一度流してください。" >&2
        exit 1
    fi
}

if [ ! -d "$PROJECT_ROOT" ]; then
    git clone https://github.com/Kiyo510/dotfiles.git "$PROJECT_ROOT"
elif [ "${DOTFILES_NO_UPDATE:-}" = "true" ]; then
    # CI では checkout した版をそのまま試すので pull しない
    echo "$PROJECT_ROOT already downloaded. DOTFILES_NO_UPDATE=true なので更新しません"
else
    echo "$PROJECT_ROOT already downloaded. Updating..."
    update_dotfiles
fi

# プロファイル（work／personal）は DOTFILES_PROFILE → ~/.config/dotfiles/profile → 対話 → personal の順で決める。
# 環境変数か対話で決めたときはファイルに書き、2 回目以降は付けずに流せるようにする。
# 端末でない（CI や stdin を塞いだ実行）ときは聞かずに personal にし、ファイルには書かない（次に端末で流したときに聞くため）
PROFILE_FILE="$HOME/.config/dotfiles/profile"

save_profile() {
    mkdir -p "$(dirname "$PROFILE_FILE")"
    printf '%s\n' "$1" > "$PROFILE_FILE"
    echo "プロファイル $1 を $PROFILE_FILE に書きました"
}

decide_profile() {
    local saved="" answer=""
    if [ -n "${DOTFILES_PROFILE:-}" ]; then
        case "$DOTFILES_PROFILE" in
            work|personal) ;;
            *) echo "DOTFILES_PROFILE は work か personal にしてください（今は ${DOTFILES_PROFILE}）" >&2; exit 1 ;;
        esac
        PROFILE="$DOTFILES_PROFILE"
        if [ ! -f "$PROFILE_FILE" ] || [ "$(cat "$PROFILE_FILE")" != "$PROFILE" ]; then
            save_profile "$PROFILE"
        fi
        return 0
    fi
    if [ -f "$PROFILE_FILE" ]; then
        saved="$(cat "$PROFILE_FILE")"
        case "$saved" in
            work|personal) PROFILE="$saved"; return 0 ;;
            *) echo "$PROFILE_FILE の中身（${saved}）が work でも personal でもないので、決め直します" >&2 ;;
        esac
    fi
    if [ -t 0 ]; then
        printf 'プロファイルを personal（個人用）にしますか？ いいえなら work（仕事用）にします [Y/n]: '
        read -r answer || answer=""
        case "$answer" in
            [Nn]|[Nn][Oo]|いいえ) PROFILE="work" ;;
            *) PROFILE="personal" ;;
        esac
        save_profile "$PROFILE"
    else
        PROFILE="personal"
        echo "端末でないので、プロファイルを聞かずに personal にします（${PROFILE_FILE} には書きません）"
    fi
}

decide_profile
echo "プロファイル: $PROFILE"

cd "$PROJECT_ROOT"
source "$PROJECT_ROOT/link.sh"

# CI は Brewfile が前回と同じなら SKIP_BREW_BUNDLE=true で飛ばす。
# 入っているものは更新しない（--no-upgrade。更新は make brew-upgrade）。
# 1 つ入らなくても残りの設定は進めたいので、失敗しても止めずに標準エラーに出す。入らなかったものは brew bundle check で分かる
if [ "${SKIP_BREW_BUNDLE:-}" != "true" ]; then
    if ! make -C "$PROJECT_ROOT" brew-bundle; then
        echo "make brew-bundle が失敗しました。止めずに進めます（入らなかったものは brew bundle check --file=$PROJECT_ROOT/Brewfile で確かめる）" >&2
    fi
    # work なら仕事用も入れる。共通が失敗しても流す
    if [ "$PROFILE" = "work" ] && ! make -C "$PROJECT_ROOT" brew-bundle-work-only; then
        echo "make brew-bundle-work-only が失敗しました。止めずに進めます（brew bundle check --file=$PROJECT_ROOT/Brewfile.work で確かめる）" >&2
    fi
fi

# Claude Code の ~/.claude/settings.json は、無いとき（新しい Mac）だけ生成する。
# 既にあれば /config などで画面から変えた設定を消さないよう、差分を見せるだけにする
if ! command -v jq >/dev/null 2>&1; then
    echo "jq がないので ~/.claude/settings.json を生成していません（jq を入れてから make claude-settings を流す）" >&2
elif [ ! -e "$HOME/.claude/settings.json" ]; then
    make -C "$PROJECT_ROOT" claude-settings
else
    make -C "$PROJECT_ROOT" claude-settings-diff
    echo "~/.claude/settings.json が既にあるので生成していません。上の差分を確かめ、残したい変更を base か company に移してから make claude-settings を流す" >&2
fi

# Claude Code の外部スキルは dotfiles に入れず、ここで入れ直す
# https://github.com/vercel-labs/skills
# ~/.claude/skills/<名前> が既にあるものは飛ばし、足りないものだけを入れる。skills の古い版は ~/.agents/skills に入れて
# ~/.claude/skills からリンクし、今の版（1.9.0）は -a claude-code だけだと ~/.claude/skills に直接コピーする。どちらでも ~/.claude/skills にある
# （以前は ~/.agents/skills で判定していたので、今の版で入れたものを毎回入れ直していた）
missing_skills() {
    local name
    for name in "$@"; do
        if [ ! -e "$HOME/.claude/skills/$name" ]; then
            printf '%s\n' "$name"
        fi
    done
}

add_skills() {
    local repo="$1" missing
    shift
    missing=()
    while IFS= read -r name; do
        missing+=("$name")
    done < <(missing_skills "$@")
    if [ "${#missing[@]}" -eq 0 ]; then
        echo "$repo の外部スキルは入っているので飛ばします"
        return 0
    fi
    # 1 つのリポジトリで失敗しても、残りのリポジトリと後の設定は進める
    if ! mise exec -- npx -y skills add "$repo" -g -a claude-code -y --skill "${missing[@]}"; then
        echo "$repo の外部スキルを入れられませんでした。止めずに進めます（setup.sh を流し直すと、足りないものだけを入れ直す）" >&2
    fi
}

# Node は mise で入れる（config/mise/config.toml を link.sh が ~/.config/mise/config.toml にリンクしている）。
# mise install は入っている版を入れ直さないので、2 回目以降は何もしない。
# npx は PATH の Node でなく mise exec で mise の Node から起こす。新しい Mac では、このシェルにまだ mise の PATH が通っていないため
if command -v mise >/dev/null 2>&1; then
    if mise install; then
        add_skills mattpocock/skills \
            caveman diagnose grill-me grill-with-docs handoff improve-codebase-architecture prototype \
            setup-matt-pocock-skills tdd to-issues to-prd triage write-a-skill zoom-out
        add_skills coji/natural-japanese natural-japanese
    else
        echo "mise install が失敗したので、Claude Code の外部スキルを入れていません（mise install を直してから setup.sh を流し直す）" >&2
    fi
else
    echo "mise がないので Node と Claude Code の外部スキルを入れていません（brew bundle で mise を入れてから setup.sh を流し直す）" >&2
fi

# Go は asdf で入れる。版は ~/.tool-versions（asdf/.tool-versions へのリンク）の golang の 1 行で決まる。
# asdf plugin add は入っていれば何もせず、asdf install も入っている版を入れ直さない。
# asdf install は今いるディレクトリから上へ .tool-versions を探すので、~ で流す。
# sync.sh は source すると $0 が setup.sh になり go_tool.txt を見失うので、別のプロセスで流す
if command -v asdf >/dev/null 2>&1; then
    if asdf plugin add golang && (cd "$HOME" && asdf install); then
        if ! bash "$PROJECT_ROOT/asdf/go/sync.sh"; then
            echo "asdf/go/sync.sh が失敗しました。止めずに進めます（bash $PROJECT_ROOT/asdf/go/sync.sh で流し直す）" >&2
        fi
    else
        echo "asdf で go を入れられなかったので、Go のツールを入れていません（cd ~ && asdf install を直してから setup.sh を流し直す）" >&2
    fi
else
    echo "asdf がないので Go と Go のツールを入れていません（brew bundle で asdf を入れてから setup.sh を流し直す）" >&2
fi

cd "$PROJECT_ROOT"
# VSCode の settings.json・keybindings.json は link.sh がリンクする。ここでは拡張だけを同期する。
# source すると $0 が setup.sh になり、sync.sh が自分の場所を取り違えるので、別のプロセスで流す
"$PROJECT_ROOT/vscode/sync.sh"
# Alfred は dotfiles で管理しない。Alfred の設定画面（Advanced → Syncing）で Sync folder を指定する
source "$PROJECT_ROOT/zsh/macos_defaults.sh"

# install z。z は zsh の関数なので bash の command -v では見えない。~/z の有無で判定する
# （以前は command -v z で判定していたので、2 回目に git clone が「既にある」で失敗し、set -e で止まっていた）
if [ ! -d "$HOME/z" ]; then
    echo 'install z..'
    cd "$HOME"
    git clone https://github.com/rupa/z.git "$HOME/z"
else
    echo 'z already installed.'
fi

# source "$PROJECT_ROOT/vim/skk.sh"

# install zinit
# ref: https://github.com/zdharma-continuum/zinit?tab=readme-ov-file#manual
exec zsh

cat <<END
**************************************************
DOTFILES SETUP FINISHED! 
**************************************************
END
