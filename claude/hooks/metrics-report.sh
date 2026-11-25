#!/bin/bash
# 品質の運用指標を集計する。月に 1 回ほど、または設定を変えた前後で流して比べる。
#   ~/.claude/hooks/metrics-report.sh [開始日 YYYY-MM-DD]
# 記録元: guard-edits.sh / stop-verify.sh（hooks.jsonl）、logical-commits の照合（spec-verifier.jsonl）
set -u
since=${1:-1970-01-01}
D="$HOME/.claude/metrics"

echo "# 期間: $since 〜"
echo
echo "## spec-verifier の判定（照合 1 回目で FAIL が多いほど、実装が仕様からずれている）"
if [ -s "$D/spec-verifier.jsonl" ]; then
  jq -rs --arg s "$since" 'map(select(.ts >= $s)) | group_by(.verdict) | map("\(.[0].verdict)\t\(length)") | .[]' "$D/spec-verifier.jsonl"
else
  echo "(記録なし)"
fi
echo
echo "## フック"
if [ -s "$D/hooks.jsonl" ]; then
  jq -rs --arg s "$since" 'map(select(.ts >= $s)) | group_by(.hook + " " + .result) | map("\(.[0].hook)\t\(.[0].result)\t\(length)") | .[]' "$D/hooks.jsonl"
  echo
  echo "### guard-edits が拒否した理由（上位）"
  jq -rs --arg s "$since" 'map(select(.ts >= $s and .hook=="guard-edits")) | group_by(.detail[0:30]) | map("\(length)\t\(.[0].detail[0:60])") | sort_by(-(.|split("\t")[0]|tonumber)) | .[:5][]' "$D/hooks.jsonl"
  echo
  echo "### stop-verify が 3 回で諦めたセッション（直せない失敗が残った可能性）"
  jq -rs --arg s "$since" 'map(select(.ts >= $s and .hook=="stop-verify" and .result=="gave_up")) | .[] | "\(.ts)\t\(.repo)\t\(.session)"' "$D/hooks.jsonl"
else
  echo "(記録なし)"
fi
