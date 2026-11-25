#!/bin/sh
input=$(cat)
# 週の使用率をセッション外から読めるよう、受け取った JSON を残す
printf "%s" "$input" > "$HOME/.cache/claude-statusline-input.json" 2>/dev/null

model=$(echo "$input" | jq -r '.model.display_name // "Unknown"')
used=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
tokens=$(echo "$input" | jq -r '.context_window.total_input_tokens // empty')

# 1M の窓では割合が小さく見えるので、品質が落ち始める長さを実トークン数で知らせる。
# 15万で黄、25万で赤（CLAUDE_CODE_AUTO_COMPACT_WINDOW=300000 で 30万に達すると自動で圧縮される）
WARN=150000
ALERT=250000

if [ -n "$used" ]; then
  used_int=$(printf "%.0f" "$used")
  filled=$(( used_int / 5 ))
  [ $filled -gt 20 ] && filled=20
  empty=$(( 20 - filled ))

  bar=""
  i=0
  while [ $i -lt $filled ]; do
    bar="${bar}█"
    i=$(( i + 1 ))
  done
  i=0
  while [ $i -lt $empty ]; do
    bar="${bar}░"
    i=$(( i + 1 ))
  done

  if [ -n "$tokens" ]; then
    tok_k=$(( tokens / 1000 ))
    if [ "$tokens" -ge $ALERT ]; then
      color='\033[31m'; note=' 区切り時'
    elif [ "$tokens" -ge $WARN ]; then
      color='\033[33m'; note=''
    else
      color=''; note=''
    fi
    reset='\033[0m'
    [ -z "$color" ] && reset=''
    printf "%s [%s] %d%% ${color}%dk%s${reset}" "$model" "$bar" "$used_int" "$tok_k" "$note"
  else
    printf "%s [%s] %d%%" "$model" "$bar" "$used_int"
  fi
else
  printf "%s" "$model"
fi
