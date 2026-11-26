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

echo "start setup..."
if [ ! -d "$PROJECT_ROOT" ]; then
    git clone https://github.com/Kiyo510/dotfiles.git "$PROJECT_ROOT"
elif [ "${DOTFILES_NO_UPDATE:-}" = "true" ]; then
    # CI では checkout した版をそのまま試すので、master に切り替えて pull しない
    echo "$PROJECT_ROOT already downloaded. DOTFILES_NO_UPDATE=true なので更新しません"
else
    echo "$PROJECT_ROOT already downloaded. Updating..."
    cd "$PROJECT_ROOT"
    git stash
    git checkout master
    git pull origin master
fi

cd "$PROJECT_ROOT"
source "$PROJECT_ROOT/link.sh"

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

if ! command -v brew >/dev/null 2>&1 && ! load_brew; then
    # Install homebrew: https://brew.sh/
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    load_brew || { echo "Homebrew を入れたが brew が見つからない" >&2; exit 1; }
fi

# 前回のコミットと比較してBrewfileに差分が無ければskipする
if [ "${SKIP_BREW_BUNDLE:-}" != "true" ]; then
    # 仕事用 PC では DOTFILES_PROFILE=work で流し、共通＋仕事用を入れる
    if [ "${DOTFILES_PROFILE:-}" = "work" ]; then
        make -C "$PROJECT_ROOT" brew-bundle-work
    else
        make -C "$PROJECT_ROOT" brew-bundle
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

# Claude Code の外部スキル（~/.agents/skills に入り、~/.claude/skills からリンクされる）は dotfiles に入れず、ここで入れ直す
# https://github.com/vercel-labs/skills
if command -v npx >/dev/null 2>&1; then
    npx -y skills add mattpocock/skills -g -a claude-code -y \
        --skill caveman diagnose grill-me grill-with-docs handoff improve-codebase-architecture prototype \
                setup-matt-pocock-skills tdd to-issues to-prd triage write-a-skill zoom-out
    npx -y skills add coji/natural-japanese -g -a claude-code -y --skill natural-japanese
else
    echo "npx がないので Claude Code の外部スキルを入れていません（Node を入れてから setup.sh を流し直す）" >&2
fi

cd "$PROJECT_ROOT"
# source すると $0 が setup.sh になり、sync.sh が自分の場所を取り違えるので、別のプロセスで流す
"$PROJECT_ROOT/vscode/sync.sh"
# Alfred は dotfiles で管理しない。Alfred の設定画面（Advanced → Syncing）で Sync folder を指定する
source "$PROJECT_ROOT/zsh/macos_defaults.sh"
# Go のツールは asdf の go で入れる。source すると $0 が setup.sh になり sync.sh が go_tool.txt を見失うので、別のプロセスで流す。
# 新しい Mac では asdf に go がまだ無いので飛ばす
if command -v asdf >/dev/null 2>&1 && asdf which go >/dev/null 2>&1; then
    bash "$PROJECT_ROOT/asdf/go/sync.sh"
else
    echo "asdf の go が無いので Go のツールを入れていません（asdf で go を入れてから bash asdf/go/sync.sh を流す）" >&2
fi

# install z
if ! command -v z >/dev/null 2>&1; then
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
