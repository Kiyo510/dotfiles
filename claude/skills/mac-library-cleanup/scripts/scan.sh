#!/bin/bash
# ~/Library・~/.cache・~/.local の容量を読み取り専用で洗い出す。削除は一切しない。
# 使い方: bash scan.sh
L="$HOME/Library"

section() { printf '\n===== %s =====\n' "$1"; }

section "ディスク空き（Data ボリューム）"
df -h /System/Volumes/Data | tail -1
diskutil info /System/Volumes/Data 2>/dev/null | grep -i 'Container Free Space'

section "~/Library 直下（上位20）"
du -d1 -h "$L" 2>/dev/null | sort -rh | head -20

for d in Containers Caches "Application Support" Logs Developer; do
  section "${d}（上位20）"
  du -d1 -h "$L/$d" 2>/dev/null | sort -rh | head -20
done

section "Docker"
if command -v docker >/dev/null && docker info >/dev/null 2>&1; then
  du -sh "$L/Containers/com.docker.docker/Data/vms/0/data/Docker.raw" 2>/dev/null
  docker system df
  echo "--- ボリューム（サイズ順・LINKS=0 は未使用）"
  docker system df -v 2>/dev/null | sed -n '/^Local Volumes space usage/,/^Build cache usage/p' | grep -vE '^(Local Volumes|Build cache|VOLUME NAME|$)' | sort -k3 -rh | head -15
  echo "--- 使用中コンテナのイメージ"
  docker ps -a --format '{{.Image}}' | sort -u
else
  echo "Docker が起動していない（docker system df を取れない）"
fi

section "JetBrains: 入っている IDE のバージョン"
for app in /Applications/*.app "$HOME"/Applications/*.app; do
  case "$app" in
    *PhpStorm*|*GoLand*|*DataGrip*|*IntelliJ*|*WebStorm*|*PyCharm*|*RubyMine*|*CLion*|*Rider*|*"Android Studio"*)
      echo "$(basename "$app"): $(defaults read "$app/Contents/Info" CFBundleShortVersionString 2>/dev/null)" ;;
  esac
done
echo "--- バージョン別フォルダ"
du -sh "$L"/Caches/JetBrains/* "$L/Application Support/JetBrains"/* "$L"/Logs/JetBrains/* \
       "$L"/Caches/Google/AndroidStudio* "$L/Application Support/Google"/AndroidStudio* 2>/dev/null | sort -rh

section "Application Support / Caches のうち 50MB 超（アプリ残骸の候補）"
du -sh "$L/Application Support"/* "$L"/Caches/* 2>/dev/null | awk '$1 ~ /G$/ || ($1 ~ /M$/ && $1+0 >= 50)' | sort -rh
echo "--- インストール済みアプリ（照合用）"
ls /Applications "$HOME/Applications" 2>/dev/null | grep '\.app$' | sed 's/\.app$//' | tr '\n' ',' ; echo

section "パッケージマネージャ"
command -v brew >/dev/null && { du -sh "$(brew --cache)" 2>/dev/null; brew cleanup -n --prune=all 2>/dev/null | tail -1; }
command -v pnpm >/dev/null && { echo "pnpm $(pnpm --version) store: $(pnpm store path 2>/dev/null)"; du -sh "$L"/pnpm/store/* 2>/dev/null; }
du -sh "$L"/Caches/ms-playwright/* 2>/dev/null

section "起動中のアプリ（キャッシュ削除前に終了が必要）"
for p in "Google Chrome" Slack Discord PhpStorm GoLand DataGrip "Android Studio" Simulator "Visual Studio Code"; do
  pgrep -xq "$p" && echo "RUNNING: $p"
done
echo "(以上)"

section "~/.cache（上位15）"
du -d1 -h "$HOME/.cache" 2>/dev/null | sort -rh | head -15

section "~/.local（上位15）"
du -d2 -h "$HOME/.local" 2>/dev/null | sort -rh | head -15
echo "--- ゴミ箱（trash-cli）: rm が trash-put の別名なら、rm で消したものはここに溜まる"
type rm 2>/dev/null
du -sh "$HOME/.local/share/Trash" "$HOME/.Trash" 2>/dev/null
command -v mise >/dev/null && { echo "--- mise（config に書かれたバージョン以外が旧バージョンの候補）"; mise ls 2>/dev/null; }

section "その他のキャッシュ・旧ツール"
du -sh "$HOME/.npm" "$HOME/go/pkg/mod" "$HOME/.gradle/caches" "$HOME/.docker/scout" \
       "$HOME/.nodebrew" "$HOME/.nvm" "$HOME/.asdf" "$HOME/.pyenv" 2>/dev/null | sort -rh
echo "--- uvx で動いているプロセス（uv cache clean を待たせる）"
pgrep -fl 'uv tool uvx' | head -5

section "Time Machine ローカルスナップショット"
tmutil listlocalsnapshots / 2>/dev/null
