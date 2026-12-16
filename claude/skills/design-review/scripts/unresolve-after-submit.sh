#!/bin/bash
# 保留中のレビューが送信されるまで待ち、送信されたら返信先の解決済みスレッドを未解決に戻す。
# 送信前に戻すと、返信の本文が見えないまま未解決だけが作者に見えるため、送信を待ってから戻す。
#
# 使い方: unresolve-after-submit.sh <owner/repo> <PR 番号> <レビューの databaseId> <スレッドの id（PRRT_…）>...
set -u

repo=$1
pr=$2
review_id=$3
shift 3
threads=("$@")

while true; do
  out=$(gh api "repos/${repo}/pulls/${pr}/reviews/${review_id}" --jq .state 2>&1)
  status=$?
  if [ $status -ne 0 ]; then
    if [[ $out == *"Not Found"* ]]; then
      echo "レビュー ${review_id} が見つからない（削除された）。未解決には戻さずに終える"
      exit 0
    fi
    sleep 60
    continue
  fi

  case $out in
    PENDING)
      sleep 60
      ;;
    COMMENTED | APPROVED | CHANGES_REQUESTED)
      for t in "${threads[@]}"; do
        gh api graphql -f query='mutation($t:ID!){unresolveReviewThread(input:{threadId:$t}){thread{id isResolved}}}' -f t="$t" \
          --jq '.data.unresolveReviewThread.thread | "\(.id) isResolved=\(.isResolved)"'
      done
      echo "レビュー ${review_id} は ${out} で送信された。上のスレッドを未解決に戻した"
      exit 0
      ;;
    *)
      echo "レビュー ${review_id} の状態が ${out}。未解決には戻さずに終える"
      exit 0
      ;;
  esac
done
