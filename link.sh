#!/bin/bash
#
# dotfiles のシンボリックリンクを張る。何度流しても同じ結果になる。
#
#   ./link.sh            リンクを張る
#   ./link.sh --dry-run  何が起きるかだけ表示する（ファイルは触らない）
#
# リンク先に実体（ファイル・ディレクトリ）があれば <リンク先>.bak-YYYYMMDD に退避してから張る。
# 既に正しいリンクなら何もしない。

set -eu

DOTFILES="$(cd "$(dirname "$0")" && pwd)"

# リンク元（dotfiles からの相対パス） → リンク先
# ~/.zcompdump は zsh の生成物なので入れない
LINKS=(
    ".zshrc                    $HOME/.zshrc"
    "zsh/.zshenv               $HOME/.zshenv"
    "zsh/.zprofile             $HOME/.zprofile"
    "zsh/.manurc               $HOME/.manurc"
    "vim/.vimrc                $HOME/.vimrc"
    "vim/.gitcommit.vim        $HOME/.gitcommit.vim"
    "tmux/.tmux.conf           $HOME/.tmux.conf"
    "phpstorm/.ideavimrc       $HOME/.ideavimrc"
    ".gitconfig                $HOME/.gitconfig"
    ".commit_template          $HOME/.commit_template"
    ".git-templates            $HOME/.git-templates"
    "git/ignore                $HOME/.config/git/ignore"
    "alacritty/themes          $HOME/.config/alacritty/themes"
    "config/alacritty/alacritty.toml  $HOME/.config/alacritty/alacritty.toml"
    "config/mise/config.toml   $HOME/.config/mise/config.toml"
    # Karabiner の規則はファイルだけ張る。karabiner.json は Karabiner が書き換えるので管理しない（有効にするのは手作業。make doctor が案内する）
    "config/karabiner/assets/complex_modifications/macskk-alacritty.json  $HOME/.config/karabiner/assets/complex_modifications/macskk-alacritty.json"
    # VSCode の設定
    "vscode/settings.json      $HOME/Library/Application Support/Code/User/settings.json"
    "vscode/keybindings.json   $HOME/Library/Application Support/Code/User/keybindings.json"
    # Claude Code。agents・hooks・rules・skills は下の glob で足す
    "claude/CLAUDE.md                          $HOME/.claude/CLAUDE.md"
    "claude/statusline-command.sh              $HOME/.claude/statusline-command.sh"
)

# Claude Code の汎用のスキル・agent・hook・rule は、claude/ の下を glob で集めて ~/.claude の同じ相対パスへ 1 つずつ張る
# （スキルはディレクトリごと、ほかはファイルごと）。足すたびに表を直さずに済む。
# ~/.claude/skills などのディレクトリ自体はリンクにしない。仕事用（CLAUDE.company.md・仕事用スキル等）を ~/.claude に実体のまま置くため
for src in "$DOTFILES"/claude/skills/*/; do
    [[ -d "${src}" ]] || continue
    rel="${src#"$DOTFILES"/}"
    rel="${rel%/}"
    LINKS+=("${rel} $HOME/.claude/${rel#claude/}")
done
for src in "$DOTFILES"/claude/agents/* "$DOTFILES"/claude/hooks/* "$DOTFILES"/claude/rules/*; do
    [[ -f "${src}" ]] || continue
    rel="${src#"$DOTFILES"/}"
    LINKS+=("${rel} $HOME/.claude/${rel#claude/}")
done

DRY_RUN=0
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=1

TODAY="$(date +%Y%m%d)"
changed=0
backed_up=0

run() {
    if (( DRY_RUN )); then
        echo "  (dry-run) $*"
    else
        "$@"
    fi
}

backup_path() {
    local dst="$1" bak="$1.bak-$TODAY" n=1
    while [[ -e "${bak}" || -L "${bak}" ]]; do
        bak="${dst}.bak-$TODAY.$n"
        n=$((n + 1))
    done
    echo "${bak}"
}

for entry in "${LINKS[@]}"; do
    read -r rel dst <<<"$entry"
    src="$DOTFILES/${rel}"

    if [[ ! -e "${src}" ]]; then
        echo "skip     ${dst}（リンク元 ${rel} がありません）" >&2
        continue
    fi

    if [[ -L "${dst}" && "$(readlink "${dst}")" == "${src}" ]]; then
        continue
    fi

    if [[ -L "${dst}" ]]; then
        echo "relink   ${dst}（$(readlink "${dst}") → ${src}）"
        run rm "${dst}"
    elif [[ -e "${dst}" ]]; then
        bak="$(backup_path "${dst}")"
        echo "backup   ${dst} → ${bak}"
        run mv "${dst}" "${bak}"
        backed_up=$((backed_up + 1))
    else
        echo "link     ${dst} → ${src}"
        run mkdir -p "$(dirname "${dst}")"
    fi

    run ln -s "${src}" "${dst}"
    changed=$((changed + 1))
done

echo "変更 ${changed} 件・退避 ${backed_up} 件$( (( DRY_RUN )) && echo '（dry-run）')"
