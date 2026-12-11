#!/bin/bash
#
# 公開リポジトリに仕事固有語が入っていないかを調べる。
# 語のリストは git 管理外の ~/.dotfiles-private-words（1 行 1 語）に置き、ここには書かない。
#
# 公開してよいと確かめた箇所は、git 管理外の ~/.dotfiles-private-words-allow（無くてもよい）に
# 「<リポジトリからのパス><TAB><語>」の 1 行で書くと、そのファイルでだけその語を数えない。
# 公開の技術ブログの記事を出典に引くときのように、語が仕事と結びつかない箇所に使う。ほかの語は同じファイルでも数える。
#
# 対象は公開される側のテキストだけ: git の追跡ファイルと、ignore されていない未追跡ファイル。
# ファイル名は -z で受け取る（日本語名がエスケープされて漏れないように）。バイナリは grep -I で除く。Claude Code のシェルでは grep が ugrep に置き換わるので command grep を使う。
#
# 終了コード: 0 = 該当なし / 1 = 該当あり、または語のリストが無い

set -eu

WORDS="${DOTFILES_PRIVATE_WORDS:-$HOME/.dotfiles-private-words}"
ALLOW="${DOTFILES_PRIVATE_WORDS_ALLOW:-$HOME/.dotfiles-private-words-allow}"

cd "$(dirname "$0")/.."

if [[ ! -f "$WORDS" ]]; then
    echo "警告: $WORDS がありません。仕事固有語のリスト（1 行 1 語）を作ってから流してください。" >&2
    exit 1
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# 空行が混ざると全行に当たるので除く
command grep -v '^[[:space:]]*$' "$WORDS" >"$tmp/patterns" || true

# 除外を持つファイルの一覧（パスの重複なし）
: >"$tmp/allow"
if [[ -f "$ALLOW" ]]; then
    command grep -v '^[[:space:]]*$' "$ALLOW" | command grep -v '^#' >"$tmp/allow" || true
fi
cut -f1 "$tmp/allow" | sort -u >"$tmp/allow-files"

# 除外を持たないファイルはまとめて、持つファイルはそのファイルで除く語を抜いた語のリストで 1 つずつ調べる
{ git ls-files -z; git ls-files -z --others --exclude-standard; } \
    | while IFS= read -r -d '' f; do [[ -f "$f" ]] && printf '%s\0' "$f"; done >"$tmp/files"

hits="$(
    while IFS= read -r -d '' f; do
        command grep -qxF -- "$f" "$tmp/allow-files" || printf '%s\0' "$f"
    done <"$tmp/files" | xargs -0 command grep -IniFf "$tmp/patterns" || true

    while IFS= read -r f; do
        [[ -f "$f" ]] || continue
        awk -F'\t' -v f="$f" '$1 == f { print tolower($2) }' "$tmp/allow" >"$tmp/skip"
        awk 'NR == FNR { skip[$0] = 1; next } !(tolower($0) in skip)' "$tmp/skip" "$tmp/patterns" >"$tmp/patterns-f"
        [[ -s "$tmp/patterns-f" ]] || continue
        command grep -IniFf "$tmp/patterns-f" -- "$f" | sed "s|^|$f:|" || true
    done <"$tmp/allow-files"
)"

if [[ -n "$hits" ]]; then
    echo "$hits"
    echo "仕事固有語が $(printf '%s\n' "$hits" | wc -l | tr -d ' ') 件あります。" >&2
    exit 1
fi

echo "仕事固有語は 0 件です。"
