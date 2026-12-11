#!/bin/bash
# Stop: ターンを終える前に、変更した app の PHP を、リポジトリの app サービスのコンテナで PHPStan にかける。
# 失敗したら exit 2 で作業に戻す（stderr が Claude に渡る）。
#
# 環境ごとの設定は ~/.claude/stop-verify.local.sh（git 管理外。無くてもよい）に書き、ここで読み込む。
#  - STOP_VERIFY_WORKTREE_MARKER: worktree の根にこのファイルがあれば、その worktree 専用のコンテナで流す
#  - STOP_VERIFY_WORKTREE_CONTAINER: そのコンテナ名の printf 書式（%s に worktree のディレクトリ名が入る）
#  - STOP_VERIFY_EXTRA: 追加で流す PHPStan の設定と対象ディレクトリ。"設定ファイル:ディレクトリ ディレクトリ" の配列。
#    設定ファイルがリポジトリにあるときだけ、その対象ディレクトリの変更したファイルを `-c 設定ファイル` で流す。
#    既定の設定の paths に無いディレクトリ（tests など）に、特定のルールだけをかけるときに使う。
#    渡したファイルがすべて excludePaths に入っていても PHPStan 1.x は 0 で終わる（2.0 で非ゼロになる予定）。
#
# テストはここでは流さない。差分も実装段階のフラグも作業ディレクトリ単位なので、同じディレクトリで動く
# 別のセッションのフックまで他人の変更に対してテストを流し、共有のテスト用 DB で同時実行になって
# メタデータロックで詰まったり、止めたときの truncate の暗黙コミットで行が残ったりした。
# 時間切れでフックを打ち切っても docker exec の先の phpunit は残る。テストを流したかは
# logical-commits の手順で spec-verifier が実行結果から確かめる。
#
# worktree（STOP_VERIFY_WORKTREE_MARKER を持つもの）では、その worktree 専用の app コンテナ
# （STOP_VERIFY_WORKTREE_CONTAINER）で流す。フックのパスと CLAUDE_PROJECT_DIR は主ツリーのままで、
# worktree を指すのは入力の cwd だけなので、cwd で判定する。
# worktree のコンテナが動いていないときは、黙って通すと検証したように見えるので、「未検証」と systemMessage で知らせて通す。
#
# 走らせないとき（すぐ exit 0）:
#  - 主ツリー（と STOP_VERIFY_WORKTREE_MARKER の無い worktree）で、リポジトリの app サービスの docker compose コンテナが動いていない
#  - app/（と STOP_VERIFY_EXTRA の対象ディレクトリ）の PHP に変更がない、または前回通った差分と同じ
#  - 裏で動いているタスクがある（終わってから確かめる）
#  - 同じセッションで連続 3 回止めた（直せない失敗で回り続けないため。ユーザーに知らせて通す）
set -u
STOP_VERIFY_WORKTREE_MARKER=""
STOP_VERIFY_WORKTREE_CONTAINER=""
STOP_VERIFY_EXTRA=()
[ -f "$HOME/.claude/stop-verify.local.sh" ] && . "$HOME/.claude/stop-verify.local.sh"
input=$(cat)
session=$(jq -r '.session_id // "none"' <<<"$input")
cwd=$(jq -r '.cwd // empty' <<<"$input")
bg=$(jq -r '(.background_tasks // []) | length' <<<"$input")
[ "$bg" -gt 0 ] && exit 0
cd "${cwd:-$PWD}" 2>/dev/null || exit 0
root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$root"

main=$(dirname "$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)")
worktree=0
if [ -n "$STOP_VERIFY_WORKTREE_MARKER" ] && [ -n "$STOP_VERIFY_WORKTREE_CONTAINER" ] && [ "$root" != "$main" ] && [ -f "$root/$STOP_VERIFY_WORKTREE_MARKER" ]; then
  worktree=1
  # shellcheck disable=SC2059
  C=$(printf "$STOP_VERIFY_WORKTREE_CONTAINER" "$(basename "$root")")
else
  C=$(docker ps --filter "label=com.docker.compose.project.working_dir=$root" --filter "label=com.docker.compose.service=app" --format '{{.Names}}' 2>/dev/null | head -1)
  [ -n "$C" ] || exit 0
fi

METRICS="$HOME/.claude/metrics/hooks.jsonl"
mkdir -p "$(dirname "$METRICS")"
log() { jq -nc --arg hook stop-verify --arg s "$session" --arg r "$1" --arg d "$2" --arg repo "$root" '{ts:(now|todate),hook:$hook,session:$s,repo:$repo,result:$r,detail:$d}' >>"$METRICS"; }

changed_php() { { git diff --name-only HEAD -- "$@"; git ls-files -o --exclude-standard -- "$@"; } | grep -E '\.php$' | sort -u | while read -r f; do [ -f "$f" ] && echo "$f"; done; }
changed=$(changed_php app)
dirs=(app)
extra_confs=()
extra_changed=()
for e in ${STOP_VERIFY_EXTRA[@]+"${STOP_VERIFY_EXTRA[@]}"}; do
  conf=${e%%:*}
  [ -f "$conf" ] || continue
  read -r -a edirs <<<"${e#*:}"
  extra_confs+=("$conf")
  extra_changed+=("$(changed_php "${edirs[@]}")")
  dirs+=("${edirs[@]}")
done
dirs=($(printf '%s\n' "${dirs[@]}" | sort -u))
[ -n "$changed$(printf '%s' ${extra_changed[@]+"${extra_changed[@]}"})" ] || exit 0

state="$HOME/.cache/claude-stop-verify"
mkdir -p "$state"
hash=$( { git diff HEAD -- "${dirs[@]}"; for f in $(git ls-files -o --exclude-standard -- "${dirs[@]}"); do cat "$f"; done; } | shasum | cut -c1-16)
[ "$(cat "$state/$session.ok" 2>/dev/null)" = "$hash" ] && exit 0

if [ "$worktree" -eq 1 ] && [ -z "$(docker ps --filter "name=^${C}\$" --filter status=running --format '{{.Names}}' 2>/dev/null)" ]; then
  # 同じ差分で毎ターン知らせないよう、知らせた差分を覚えておく。ok には書かないので、コンテナが戻れば流す
  if [ "$(cat "$state/$session.unverified" 2>/dev/null)" != "$hash" ]; then
    echo "$hash" >"$state/$session.unverified"
    log unverified "$C not running"
    jq -n --arg c "$C" '{systemMessage:("stop-verify: 未検証。worktree の app コンテナ " + $c + " が動いていないので、変更したファイルを PHPStan にかけていません。コンテナを起動すると次のターンの終わりに流します。")}'
  fi
  exit 0
fi

count=$(cat "$state/$session.count" 2>/dev/null || echo 0)
if [ "$count" -ge 3 ]; then
  log gave_up "$hash"
  echo "0" >"$state/$session.count"
  echo "$hash" >"$state/$session.ok"
  jq -n '{systemMessage:"stop-verify: 3 回続けて PHPStan が通らなかったので、止めずに終えました。失敗が残っている可能性があります。"}'
  exit 0
fi

out=""
fail=0

if [ -n "$changed" ]; then
  res=$(docker exec "$C" sh -c "XDEBUG_MODE=off vendor/bin/phpstan analyse --no-progress --error-format=raw --memory-limit 2G $(echo $changed)" 2>&1)
  if [ $? -ne 0 ]; then
    fail=1
    out+="## PHPStan（変更した app のファイル）が失敗した"$'\n'"$(grep -v '^Note: ' <<<"$res" | head -40)"$'\n\n'
  fi
fi

for i in ${extra_confs[@]+"${!extra_confs[@]}"}; do
  files=${extra_changed[$i]}
  [ -n "$files" ] || continue
  res=$(docker exec "$C" sh -c "XDEBUG_MODE=off vendor/bin/phpstan analyse -c ${extra_confs[$i]} --no-progress --error-format=raw --memory-limit 2G $(echo $files)" 2>&1)
  if [ $? -ne 0 ]; then
    fail=1
    out+="## PHPStan（${extra_confs[$i]}、変更したファイル）が失敗した"$'\n'"$(grep -v '^Note: ' <<<"$res" | head -40)"$'\n\n'
  fi
done

if [ "$fail" -eq 1 ]; then
  echo $((count + 1)) >"$state/$session.count"
  log blocked "$(head -c 300 <<<"$out")"
  {
    echo "stop-verify: ターンを終える前の PHPStan が失敗した。原因を直してから終える（@phpstan-ignore や baseline の書き換えで通さない）。"
    echo
    printf '%s' "$out" | head -c 6000
  } >&2
  exit 2
fi

echo 0 >"$state/$session.count"
echo "$hash" >"$state/$session.ok"
log passed "$(printf '%s\n' "$changed" ${extra_changed[@]+"${extra_changed[@]}"} | grep -v '^$' | sort -u | wc -l | tr -d ' ') files"
exit 0
