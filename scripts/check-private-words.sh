#!/bin/bash
#
# 公開リポジトリに仕事固有語が入っていないかを調べる。
# 語のリストは git 管理外の ~/.dotfiles-private-words（1 行 1 語）に置き、ここには書かない。
#
# 対象は公開される側のテキストだけ: git の追跡ファイルと、ignore されていない未追跡ファイル。
# ファイル名は -z で受け取る（日本語名がエスケープされて漏れないように）。バイナリは grep -I で除く。Claude Code のシェルでは grep が ugrep に置き換わるので command grep を使う。
#
# 終了コード: 0 = 該当なし / 1 = 該当あり、または語のリストが無い

set -eu

WORDS="${DOTFILES_PRIVATE_WORDS:-$HOME/.dotfiles-private-words}"

cd "$(dirname "$0")/.."

if [[ ! -f "$WORDS" ]]; then
    echo "警告: $WORDS がありません。仕事固有語のリスト（1 行 1 語）を作ってから流してください。" >&2
    exit 1
fi

# 空行が混ざると全行に当たるので除く
patterns="$(mktemp)"
trap 'rm -f "$patterns"' EXIT
command grep -v '^[[:space:]]*$' "$WORDS" >"$patterns" || true

hits="$(
    { git ls-files -z; git ls-files -z --others --exclude-standard; } \
        | while IFS= read -r -d '' f; do [[ -f "$f" ]] && printf '%s\0' "$f"; done \
        | xargs -0 command grep -IniFf "$patterns" || true
)"

if [[ -n "$hits" ]]; then
    echo "$hits"
    echo "仕事固有語が $(printf '%s\n' "$hits" | wc -l | tr -d ' ') 件あります。" >&2
    exit 1
fi

echo "仕事固有語は 0 件です。"
