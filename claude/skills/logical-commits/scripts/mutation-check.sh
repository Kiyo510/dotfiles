#!/bin/bash
# 変更したクラスに Infection（ミューテーションテスト）をかけ、テストが見逃す改変を一覧にする。
# テストも実装も同じエージェントが書く TDD の穴（判別力の弱いテスト）を機械で見つけるため。
#
#   ~/.claude/skills/logical-commits/scripts/mutation-check.sh [--diff] <app のファイル> [テストファイル ...]
#     --diff       生き残った変異体を、origin/master との分岐点からの差分の行（作業ツリー・ステージを含む）に絞る
#                  （Infection 0.27 の --git-diff-lines は --filter を無視して差分の全ファイルにかけるので使わない）
#     テスト省略時  tests/ から <クラス名>Test.php を探す
#   結果: 標準出力に要約と生き残った変異体。全文は /tmp/claude-mutation-<クラス名>.txt
#
# 前提と制約（2026-11-18 に PHPUnit 9 のプロジェクトで確かめた）
#  - Infection 0.27.11 の PHAR（~/.claude/tools、公式の GPG 署名を確認済み）。0.28 以降は php-parser v5 が要り、
#    PHPUnit 9 が固定する v4 とぶつかって動かない。PHPUnit 11 以上に上げたら composer の最新版に替える
#  - tests/bootstrap.php が Infection の IncludeInterceptor を外すことがあるので、自前の bootstrap で有効にし直す
#  - テストが DB を共有していても落ちないよう threads=1。1 クラス・15 テストで約 2 分
set -u
diff_mode=0
[ "${1:-}" = "--diff" ] && { diff_mode=1; shift; }
src=${1:?app のファイルを指定する}; shift
root=$(git rev-parse --show-toplevel) || exit 1
cd "$root"
[ -f "$src" ] || { echo "見つからない: $src" >&2; exit 1; }
tests=("$@")
if [ ${#tests[@]} -eq 0 ]; then
  while IFS= read -r t; do tests+=("$t"); done < <(find tests -name "$(basename "$src" .php)Test.php")
fi
[ ${#tests[@]} -gt 0 ] || { echo "対応するテストが見つからない。テストファイルを引数で渡す" >&2; exit 1; }

C=$(docker ps --filter "label=com.docker.compose.project.working_dir=$root" --filter "label=com.docker.compose.service=app" --format '{{.Names}}' | head -1)
[ -n "$C" ] || { echo "app コンテナが動いていない（${root}）" >&2; exit 1; }
# Infection は最初にテストが全部通ることを求め、落ちると理由の分かりにくいエラーで止まる。
# テスト用 DB はセッション間で共有され、同時に流すと落ちるテストもあるので、先に普通に流して切り分ける
for t in "${tests[@]}"; do
  if ! r=$(docker exec "$C" sh -c "cd /var/www/html && XDEBUG_MODE=off vendor/bin/phpunit $t 2>&1"); then
    echo "対象のテストが変異をかける前から落ちている（${t}）。ほかのセッションが同じテスト用 DB でテストを流していないか、テスト用 DB に残ったデータがないかを確かめる" >&2
    tail -30 <<<"$r" >&2
    exit 1
  fi
done
PHAR="$HOME/.claude/tools/infection-0.27.11.phar"
shasum -a 256 -c "$PHAR.sha256" >/dev/null || { echo "PHAR のハッシュが記録と違う" >&2; exit 1; }

W=/tmp/claude-infection
docker exec "$C" sh -c "rm -rf $W && mkdir -p $W/tmp && ln -s /var/www/html/vendor $W/vendor"
docker exec -i "$C" sh -c "cat > $W/infection.phar" <"$PHAR"

files=""
for t in "${tests[@]}"; do files+="<file>/var/www/html/$t</file>"; done
docker exec -i "$C" sh -c "cat > $W/bootstrap.php" <<'EOF'
<?php
require_once '/var/www/html/tests/bootstrap.php';
if (class_exists(\Infected\Infection\StreamWrapper\IncludeInterceptor::class, false)) {
    \Infected\Infection\StreamWrapper\IncludeInterceptor::enable();
}
EOF
docker exec "$C" sh -c "sed -e 's#bootstrap=\"tests/bootstrap.php\"#bootstrap=\"$W/bootstrap.php\"#' -e 's#\./app#/var/www/html/app#g' /var/www/html/phpunit.xml \
  | awk '/<testsuites>/{print; print \"<testsuite name=\\\"Target\\\">$files</testsuite>\"; skip=1; next} /<\\/testsuites>/{skip=0} !skip{print}' > $W/phpunit.xml"
docker exec -i "$C" sh -c "cat > $W/infection.json5" <<EOF
{
  "source": { "directories": ["/var/www/html/app"] },
  "phpUnit": { "configDir": "$W" },
  "tmpDir": "$W/tmp",
  "logs": { "text": "$W/infection.log" },
  "mutators": {
    "@default": true,
    // 表示・ログ・設定だけの呼び出しは、消してもテストで捉える価値が低い（雑音になる）
    "global-ignoreSourceCodeByRegex": [
      "\\\\\$this->(info|error|line|warn|comment|newLine|table|alert)\\\\(.*",
      "Log::(debug|info|notice|warning|error|withContext)\\\\(.*",
      "microtime\\\\(.*",
      "ini_set\\\\(.*"
    ]
  }
}
EOF

name=$(basename "$src" .php)
out="/tmp/claude-mutation-$name.txt"
docker exec "$C" sh -c "cd /var/www/html && XDEBUG_MODE=coverage php -d memory_limit=-1 $W/infection.phar --configuration=$W/infection.json5 --filter=$src --threads=1 --no-interaction --no-progress 2>&1; echo; cat $W/infection.log" >"$out"
grep -E "mutations were generated|were killed|not covered|not detected|errors were|time outs|MSI|Time:" "$out"
echo
escaped=$(awk '/^Escaped mutants:/{f=1;next} /^(Timed Out|Skipped|Errors|Not Covered|Killed|Ignored)/{f=0} f' "$out" | grep -vE '^\$ |^  |^PHPUnit|^\s*$')
if [ "$diff_mode" = 1 ]; then
  # 差分の追加・変更行（+側）の行番号。削除だけの hunk は直後の行を対象にする
  base=$(git merge-base origin/master HEAD)
  lines=$(git diff -U0 "$base" -- "$src" | sed -nE 's/^@@ -[0-9,]+ \+([0-9]+)(,([0-9]+))? @@.*/\1 \3/p' \
    | awk '{n=($2=="")?1:$2; if(n==0){print $1; next} for(i=0;i<n;i++) print $1+i}' | tr '\n' ' ')
  echo "## 生き残った変異体のうち、差分の行にあるもの（差分の行: ${lines:-なし}）"
  escaped=$(awk -v L=" $lines " '/^[0-9]+\) /{split($2,a,":"); keep=index(L," " a[length(a)] " ")>0} keep' <<<"$escaped")
else
  echo "## 生き残った変異体（テストが見逃した改変）"
fi
[ -n "$escaped" ] && head -200 <<<"$escaped" || echo "(なし)"
echo
echo "全文: $out"
