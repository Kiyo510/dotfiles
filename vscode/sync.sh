#!/bin/sh
# VSCode の拡張のうち、extensions の一覧にあって入っていないものを入れる。
# --dump を付けたときだけ、入れたあとに入っている拡張の一覧を extensions に書き戻す（make sync-vscode）。
# setup.sh からは付けずに流す。今の VSCode は ID を小文字で返し、拡張パックが引き込んだ拡張も一覧に出るので、
# 毎回書き戻すと流すたびに extensions が変わり、次の setup.sh が「未コミットの変更」で止まるため
# settings.json・keybindings.json のリンクは link.sh が張る（何度流しても退避ファイルを作らないため）
set -eu

DUMP=false
[ "${1:-}" = "--dump" ] && DUMP=true

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "start sync vscode extensions.."
if [ -x "$(command -v code)" ]; then
    installed="$(code --list-extensions </dev/null | tr '[:upper:]' '[:lower:]')"
    # 入っていない拡張を集め、1 回の code でまとめて入れる（1 つずつ code を起動すると、まっさらな Mac で 140 個に 2 分半かかる）
    set --
    while read -r line; do
        [ -n "$line" ] || continue
        lower="$(printf '%s' "$line" | tr '[:upper:]' '[:lower:]')"
        if printf '%s\n' "$installed" | grep -qxF "$lower"; then
            continue
        fi
        set -- "$@" --install-extension "$line"
    done <"${SCRIPT_DIR}/extensions"
    # マーケットプレイスから消えた拡張（bung87.rails など）があると、残りは入れたうえで exit 1 になる
    # （入らなかったものは「Failed Installing Extensions:」の行に出る）。setup.sh は止めない
    if [ "$#" -gt 0 ] && ! code "$@" </dev/null; then
        echo "VSCode の拡張のうち入れられなかったものがあります（上の Failed Installing Extensions の行）。止めずに進めます" >&2
    fi

    if [ "$DUMP" = true ]; then
        code --list-extensions </dev/null >"${SCRIPT_DIR}/extensions"
        echo "入っている拡張の一覧を ${SCRIPT_DIR}/extensions に書き戻しました"
    fi
else
    echo "VSCode is not installed."
fi
echo "success!"
