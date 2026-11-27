#!/bin/bash
# 優先ファイルを、全体の再インデックスを待たずに個別に索引へ取り込む。読み取り＋mdimportのみ・sudo不要。
# 使い方: bash prioritize.sh            # PRIORITY_FILES を取り込む
#         bash prioritize.sh --list     # PRIORITY_FILES のファイル名だけを1行ずつ出す（他スクリプトの既定値用）
# -E 直後は全体の取り込みに数十分〜1時間かかるため、毎日使うファイルだけ先に載せる。
# 優先ファイルの一覧は環境ごとに違うので、ローカルの ${SPOTLIGHT_PRIORITY_FILES}（既定 ~/.config/spotlight-priority-files、
# 1 行 1 パス・# で始まる行と空行は無視）から読む。ファイルが無ければ一覧は空。
set -u

LIST="${SPOTLIGHT_PRIORITY_FILES:-$HOME/.config/spotlight-priority-files}"
PRIORITY_FILES=()
if [ -f "$LIST" ]; then
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in ''|'#'*) continue ;; esac
    PRIORITY_FILES+=("${line/#\~/$HOME}")
  done < "$LIST"
fi
if [ "${#PRIORITY_FILES[@]}" -eq 0 ]; then
  [ "${1:-}" = "--list" ] && exit 0
  echo "優先ファイルの一覧（${LIST}）が無いか空なので、何もしません"
  exit 0
fi

if [ "${1:-}" = "--list" ]; then
  for p in "${PRIORITY_FILES[@]}"; do basename "$p"; done
  exit 0
fi

for p in "${PRIORITY_FILES[@]}"; do
  if [ -e "$p" ]; then
    mdimport "$p" 2>&1
  else
    echo "見つからない（スキップ）: $p"
  fi
done

# mdimport の反映は数十秒遅れるため、最大2分待って確かめる
for i in $(seq 1 12); do
  missing=0
  for p in "${PRIORITY_FILES[@]}"; do
    [ -e "$p" ] || continue
    [ -n "$(mdfind "kMDItemFSName == '$(basename "$p")'" 2>/dev/null | head -1)" ] || missing=$((missing+1))
  done
  if [ "$missing" -eq 0 ]; then
    echo "優先ファイルがすべて索引に載りました（約$((i*10))秒）"
    exit 0
  fi
  sleep 10
done

echo "2分待っても載らなかった優先ファイル:"
for p in "${PRIORITY_FILES[@]}"; do
  [ -e "$p" ] || continue
  [ -n "$(mdfind "kMDItemFSName == '$(basename "$p")'" 2>/dev/null | head -1)" ] || echo "  $p"
done
exit 1
