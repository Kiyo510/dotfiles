#!/bin/sh
# VSCode の拡張を extensions の一覧に合わせて入れ、入っている拡張の一覧を書き戻す。
# settings.json・keybindings.json のリンクは link.sh が張る（何度流しても退避ファイルを作らないため）
set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "start sync vscode extensions.."
if [ -x "$(command -v code)" ]; then
    installed="$(code --list-extensions </dev/null | tr '[:upper:]' '[:lower:]')"
    while read -r line; do
        [ -n "$line" ] || continue
        lower="$(printf '%s' "$line" | tr '[:upper:]' '[:lower:]')"
        if printf '%s\n' "$installed" | grep -qxF "$lower"; then
            continue
        fi
        code --install-extension "$line" </dev/null
    done <"${SCRIPT_DIR}/extensions"

    code --list-extensions >"${SCRIPT_DIR}/extensions"
else
    echo "VSCode is not installed."
fi
echo "success!"
