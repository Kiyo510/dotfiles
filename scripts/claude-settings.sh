#!/bin/bash
#
# ~/.claude/settings.json を、公開側の claude/settings.base.json と
# ローカルの ~/.claude/settings.company.json（git 管理外。無くてもよい）のマージで生成する。
#
#   ./scripts/claude-settings.sh          生成して書き出す（中身が変わるときだけ。元のファイルは退避する）
#   ./scripts/claude-settings.sh --diff   今の settings.json と生成結果の差分を表示するだけ
#
# ユーザー単位の ~/.claude/settings.local.json は、ホームディレクトリで起動したセッションでしか
# 読まれない（local scope）ので、分割には使えない。そのため実体を生成する。
#
# マージ: オブジェクトはキーごとに再帰、配列は base の後ろに company を連結（重複は除く）、
# それ以外は company が勝つ。jq の * は配列を上書きするので使わない。
#
# 書き出し先が別の内容の実体なら、~/.claude の外（既定 ~/.claude-backup-YYYYMMDD/）に退避してから置き換える。
# ~/.claude の中に退避すると、Claude Code が読む場所に古い設定が残るため。
#
# 終了コード: 0 = 成功（差分なしを含む） / 1 = 失敗。--diff は差分があっても 0

set -eu

DOTFILES="$(cd "$(dirname "$0")/.." && pwd)"
BASE="${CLAUDE_SETTINGS_BASE:-$DOTFILES/claude/settings.base.json}"
COMPANY="${CLAUDE_SETTINGS_COMPANY:-$HOME/.claude/settings.company.json}"
OUT="${CLAUDE_SETTINGS_OUT:-$HOME/.claude/settings.json}"
BACKUP_DIR="${CLAUDE_SETTINGS_BACKUP_DIR:-$HOME/.claude-backup-$(date +%Y%m%d)}"

MODE=write
[[ "${1:-}" == "--diff" ]] && MODE=diff

generated="$(mktemp)"
trap 'rm -f "$generated"' EXIT

if [[ -f "$COMPANY" ]]; then
    jq -n --slurpfile a "$BASE" --slurpfile b "$COMPANY" '
        def merge(a; b):
            if (a | type) == "object" and (b | type) == "object" then
                reduce (b | keys_unsorted[]) as $k (a; .[$k] = (if has($k) then merge(.[$k]; b[$k]) else b[$k] end))
            elif (a | type) == "array" and (b | type) == "array" then
                reduce b[] as $x (a; if index([$x]) then . else . + [$x] end)
            else b end;
        merge($a[0]; $b[0])
    ' >"$generated"
else
    echo "メモ: $COMPANY が無いので base だけで生成します。" >&2
    jq . "$BASE" >"$generated"
fi

if [[ "$MODE" == diff ]]; then
    if [[ -f "$OUT" ]]; then
        # キーの順序の違いは無視し、値の違いだけを見る
        diff -u --label "${OUT}（今）" --label "生成結果" <(jq -S . "$OUT") <(jq -S . "$generated") || true
    else
        echo "$OUT はまだありません。生成結果:"
        cat "$generated"
    fi
    exit 0
fi

if [[ -f "$OUT" ]] && cmp -s "$OUT" "$generated"; then
    echo "変更なし: $OUT"
    exit 0
fi

if [[ -e "$OUT" || -L "$OUT" ]]; then
    mkdir -p "$BACKUP_DIR"
    bak="$BACKUP_DIR/$(basename "$OUT")"
    n=1
    while [[ -e "$bak" || -L "$bak" ]]; do
        bak="$BACKUP_DIR/$(basename "$OUT").$n"
        n=$((n + 1))
    done
    mv "$OUT" "$bak"
    echo "退避: $OUT → $bak"
fi

mkdir -p "$(dirname "$OUT")"
# cp だと mktemp の 600 を引き継ぐので、新しいファイルとして書く（umask に従い 644 になる）
cat "$generated" >"$OUT"
echo "生成: $OUT"
