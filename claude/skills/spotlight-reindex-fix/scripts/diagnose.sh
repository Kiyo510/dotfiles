#!/bin/bash
# Spotlight/Alfred file search 不調の診断。読み取りのみ・sudo不要。
# 使い方: bash diagnose.sh [確認したいファイル名 ...]
# 例:     bash diagnose.sh Daily_Task.scpt

set -u
VOL="/System/Volumes/Data"

echo "==== Spotlight 診断 $(date '+%F %T') ===="
echo "-- 索引状態 --"
mdutil -s "$VOL" 2>&1 | tail -1 | xargs

echo "-- mds/mds_stores --"
ps -o pid=,lstart=,%cpu= -p "$(pgrep -x mds 2>/dev/null)" 2>/dev/null | sed 's/^/mds:        /'
ps -o pid=,lstart=,%cpu= -p "$(pgrep -x mds_stores 2>/dev/null)" 2>/dev/null | sed 's/^/mds_stores: /'
echo "mdworker数: $(ps aux | grep -c '[m]dworker_shared')"

echo "-- ストア --"
ls -lad "$VOL/.Spotlight-V100" 2>&1

echo "-- 直近の mds_stores クラッシュ/スピン(劣化サイン) --"
ls -lt /Library/Logs/DiagnosticReports/ 2>/dev/null | grep -i mds_stores | head -5
echo "(↑に当日/近日の .ips があれば破損・クラッシュの証拠)"

echo "-- 指定ファイルが索引に載っているか --"
if [ "$#" -eq 0 ]; then
  set -- Safari.app $(bash "$(dirname "$0")/prioritize.sh" --list)   # 引数なしなら Safari と優先ファイルを確認
fi
for f in "$@"; do
  r=$(mdfind "kMDItemFSName == '$f'" 2>/dev/null | head -1)
  echo "  $f: ${r:-<NOT INDEXED>}"
done

echo "==== 判定の目安 ===="
echo "・索引 enabled なのに対象ファイルが NOT INDEXED、かつ当日の mds_stores-*.ips がある"
echo "  → インデックスストア破損。SKILL.md 手順2の -E 再構築を実行:"
echo "    sudo mdutil -i on /System/Volumes/Data && sudo mdutil -E /System/Volumes/Data"
