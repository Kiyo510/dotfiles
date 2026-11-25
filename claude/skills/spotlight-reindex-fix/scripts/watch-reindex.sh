#!/bin/bash
# -E 再構築の進行を監視。読み取りのみ・sudo不要。
# 使い方: bash watch-reindex.sh [確認したいファイル名 ...] [--minutes N]
# 既定は最大60分、30秒間隔。対象ファイルが全て索引に載ったら早期終了。
set -u
VOL="/System/Volumes/Data"
MINUTES=60
FILES=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --minutes) MINUTES="$2"; shift 2;;
    *) FILES+=("$1"); shift;;
  esac
done
[ "${#FILES[@]}" -eq 0 ] && FILES=(Safari.app $(bash "$(dirname "$0")/prioritize.sh" --list))

END=$(( $(date +%s) + MINUTES*60 ))
while [ "$(date +%s)" -lt "$END" ]; do
  worker=$(ps aux | grep -c '[m]dworker_shared')
  cpu=$(ps aux | grep '[m]ds_stores' | awk '{print $3}' | head -1)
  hit=0
  for f in "${FILES[@]}"; do
    [ -n "$(mdfind "kMDItemFSName == '$f'" 2>/dev/null | head -1)" ] && hit=$((hit+1))
  done
  echo "[$(date +%H:%M:%S)] worker:$worker mds_stores:${cpu:-0}% 索引済み:$hit/${#FILES[@]}"
  if [ "$hit" -eq "${#FILES[@]}" ]; then
    echo "全対象が索引に載りました。再構築成功。"
    exit 0
  fi
  sleep 30
done
echo "タイムアウト。まだ揃っていなければ REFERENCE の次善策(リカバリー物理削除)を検討。"
