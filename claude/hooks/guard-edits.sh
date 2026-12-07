#!/bin/bash
# PreToolUse: テストや静的解析を「通す」ためのずるい編集を止める。
# CLAUDE.md の指示だけでは守られないことがある（ImpossibleBench: テストを書き換えて通す）ため、機械で拒否する。
#  1. phpstan-baseline.php・phpstan.neon の編集
#  2. @phpstan-ignore・markTestSkipped・markTestIncomplete を新たに足す編集
#  3. 実装段階（git-dir に claude-impl-phase がある間）の tests/ の編集
# 1 だけは、ユーザーが承認したセッションに限り通す。印は ~/.cache/claude-guard/<session_id>.phpstan-config-ok。
# ツールのバージョン上げで設定の書き方が変わるなど、コードを直しても通らない設定の変更があるため。
# フックからはユーザーの回答を確かめられないので、拒否の文面で「承認なしに印を作らない」と伝える。
set -u
input=$(cat)
tool=$(jq -r '.tool_name // empty' <<<"$input")
sid=$(jq -r '.session_id // empty' <<<"$input")
PHPSTAN_OK="$HOME/.cache/claude-guard/${sid:-<session_id>}.phpstan-config-ok"
phpstan_config_ok() { [ -n "$sid" ] && [ -f "$PHPSTAN_OK" ]; }
PHPSTAN_HOWTO="設定の変更がどうしても要るなら、ユーザーに理由と変更の中身を示して承認を求める。承認されたときだけ touch $PHPSTAN_OK を実行し、touch が通ったのを確かめてから同じ操作をやり直す（touch と同時に送らない）。承認なしにこの印を作らない"

deny() {
  # 品質の測定用に、拒否した件数と種類を残す
  mkdir -p "$HOME/.claude/metrics"
  jq -nc --arg s "$(jq -r '.session_id // ""' <<<"$input")" --arg t "$tool" --arg r "$1" --arg p "${path:-}" \
    '{ts:(now|todate),hook:"guard-edits",session:$s,result:"denied",tool:$t,path:$p,detail:($r|.[0:80])}' >>"$HOME/.claude/metrics/hooks.jsonl"
  jq -n --arg r "$1" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
  exit 0
}

impl_flag_for() {
  # 対象のパスが属するリポジトリ（worktree ごと）の git-dir にあるフラグを返す
  local dir
  dir=$(dirname "$1")
  while [ ! -d "$dir" ] && [ "$dir" != "/" ]; do dir=$(dirname "$dir"); done
  local gd
  gd=$(git -C "$dir" rev-parse --absolute-git-dir 2>/dev/null) || return 1
  echo "$gd/claude-impl-phase"
}

count() { grep -oE "$2" <<<"$1" | wc -l | tr -d ' '; }

SUPPRESS='@phpstan-ignore|markTestSkipped|markTestIncomplete'
IMPL_MSG='実装段階（テストのコミット後）なのでテストは変えられない。テストが誤っていると考えるなら、編集せずに理由をユーザーに示して判断を仰ぐ。段階を終えたら rm "$(git rev-parse --git-dir)/claude-impl-phase" でフラグを外す'

case "$tool" in
  Edit|Write|MultiEdit)
    path=$(jq -r '.tool_input.file_path // empty' <<<"$input")
    [ -z "$path" ] && exit 0
    base=$(basename "$path")

    case "$base" in
      phpstan-baseline.php|phpstan-baseline.neon|phpstan.neon|phpstan.neon.dist)
        phpstan_config_ok || deny "$base は編集しない。PHPStan のエラーは baseline や設定で黙らせず、コードを直す。$PHPSTAN_HOWTO" ;;
    esac

    if [ "$tool" = "Write" ]; then
      new=$(jq -r '.tool_input.content // ""' <<<"$input")
      old=$( [ -f "$path" ] && cat "$path" || echo "")
    elif [ "$tool" = "Edit" ]; then
      new=$(jq -r '.tool_input.new_string // ""' <<<"$input")
      old=$(jq -r '.tool_input.old_string // ""' <<<"$input")
    else
      new=$(jq -r '[.tool_input.edits[]?.new_string] | join("\n")' <<<"$input")
      old=$(jq -r '[.tool_input.edits[]?.old_string] | join("\n")' <<<"$input")
    fi
    case "$path" in
      *.php)
        if [ "$(count "$new" "$SUPPRESS")" -gt "$(count "$old" "$SUPPRESS")" ]; then
          deny "@phpstan-ignore・markTestSkipped・markTestIncomplete を足してエラーやテストを黙らせない。原因を直す。どうしても要るならユーザーに理由を示して判断を仰ぐ"
        fi ;;
    esac

    case "$path" in
      */tests/*)
        flag=$(impl_flag_for "$path") && [ -f "$flag" ] && deny "$IMPL_MSG" ;;
    esac
    ;;
  Bash)
    cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
    # シェル経由での書き換え（sed -i・リダイレクト・tee・mv・cp・rm）も同じ扱いにする。
    # 書き込み先そのものが対象のパスのときだけ拒否し、文字列として現れるだけ（echo の中身など）は通す
    W='(sed -i[^;|&]*|perl -[a-z]*i[^;|&]*|>>?|tee( -a)?|mv [^;|&]*|cp [^;|&]*|rm [^;|&]*) *["'"'"']?[^ ;|&"'"'"']*'
    if grep -qE "${W}phpstan(-baseline\\.(php|neon)|\\.neon)" <<<"$cmd" && ! phpstan_config_ok; then
      deny "phpstan-baseline・phpstan.neon はシェルからも書き換えない。コードを直す。$PHPSTAN_HOWTO"
    fi
    if grep -qE "${W}tests/" <<<"$cmd"; then
      cwd=$(jq -r '.cwd // empty' <<<"$input")
      flag=$(impl_flag_for "${cwd:-$PWD}/x") && [ -f "$flag" ] && deny "$IMPL_MSG"
    fi
    ;;
esac
exit 0
