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
    # Karabiner-Elements は親ディレクトリを監視して設定を再読込するので、karabiner.json ではなく
    # ディレクトリごとリンクする（https://karabiner-elements.pqrs.org/docs/manual/misc/configuration-file-path/）
    "config/karabiner          $HOME/.config/karabiner"
)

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
