#!/bin/bash
# setup.sh で済ませられず、手作業が残っているものだけを一覧で出す。何も残っていなければ「完了」とだけ出す。
# 確かめるだけで設定は書き換えない（ssh -T の accept-new が、初めて繋ぐときだけ ~/.ssh/known_hosts に github.com の鍵を書く）。setup.sh の最後と make doctor から流す。終了コードは常に 0
# （残っている手作業は失敗ではなく、setup.sh や CI を止める理由にしないため）
set -u

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROFILE_FILE="$HOME/.config/dotfiles/profile"
ALFRED_PREFS="$HOME/Library/Application Support/Alfred/prefs.json"
ALACRITTY_MIN="0.14.0"

TODO=()
todo() { TODO+=("$1"); }

# プロファイルは setup.sh と同じく DOTFILES_PROFILE → ~/.config/dotfiles/profile → personal の順に決める
profile="${DOTFILES_PROFILE:-}"
if [ -z "$profile" ] && [ -f "$PROFILE_FILE" ]; then
    profile="$(cat "$PROFILE_FILE")"
fi
case "$profile" in work|personal) ;; *) profile=personal ;; esac

# SSH 鍵が GitHub に登録されているか。ssh -T は成功しても終了コード 1 なので、出力の文言で判定する
if ! ssh -T -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 git@github.com 2>&1 \
        | grep -q 'successfully authenticated'; then
    todo "SSH 鍵が GitHub に登録されていない（ssh -T git@github.com が通らない）。setup.sh を端末で流し直す"
fi

# Alfred の Sync folder が Google Drive（~/Library/CloudStorage/GoogleDrive-*）を向いているか。
# alfred-sync-folder が local（Powerpack が無く同期しない Mac）なら確かめない
alfred_current=""
if [ "$(cat "$HOME/.config/dotfiles/alfred-sync-folder" 2>/dev/null)" = local ]; then
    alfred_current=local
elif [ -f "$ALFRED_PREFS" ]; then
    alfred_current="$(plutil -extract current raw -o - "$ALFRED_PREFS" 2>/dev/null || true)"
fi
case "$alfred_current" in
    "$HOME/Library/CloudStorage/GoogleDrive-"* | local) ;;
    "") todo "Alfred の Sync folder が決まっていない。Alfred の設定画面（Advanced → Syncing の Set preferences folder）で Google Drive の Alfred.alfredpreferences を指定する" ;;
    *) todo "Alfred の Sync folder が Google Drive でない（今は ${alfred_current}）。Alfred の設定画面（Advanced → Syncing の Set preferences folder）で Google Drive の Alfred.alfredpreferences を指定する" ;;
esac

# work のとき、git 管理外の仕事用のローカルファイルがそろっているか（README の「仕事固有の設定」の表）
if [ "$profile" = work ]; then
    for f in \
        "$PROJECT_ROOT/zsh/local.zsh" \
        "$HOME/.claude/CLAUDE.company.md" \
        "$HOME/.claude/settings.company.json" \
        "$HOME/.gitconfig.local" \
        "$HOME/.dotfiles-private-words" \
        "$HOME/.config/spotlight-priority-files" \
        "$PROJECT_ROOT/Brewfile.local"; do
        if [ ! -e "$f" ]; then
            hint="README の「仕事固有の設定は git 管理外のローカルファイルに置く」の表を見て置く"
            case "$f" in *settings.company.json) hint="${hint}。置いたら make claude-settings を流し直す" ;; esac
            todo "仕事用のローカルファイル ${f/#$HOME/~} が無い。$hint"
        fi
    done
fi

# SKK の辞書（vim/.vimrc の g:eskk#large_dictionary が見る 2 か所のどちらか）
if [ ! -f "$HOME/Library/Containers/net.mtgto.inputmethod.macSKK/Data/Documents/Dictionaries/SKK-JISYO.L" ] \
    && [ ! -f "$HOME/Library/Application Support/AquaSKK/SKK-JISYO.L" ]; then
    todo "SKK の辞書 SKK-JISYO.L が macSKK にも AquaSKK にも無い。macSKK か AquaSKK で辞書を入れる（別の場所にあるなら vim/.vimrc の s:skk_dict_aquaskk を直す）"
fi

# Alacritty が 0.14.0 以上か。config/alacritty/alacritty.toml は 0.14.0 からの書式（[general] の import・[terminal.shell]）
# 版の比べ方: 点で区切った数を左から比べる。$1 が $2 以上なら 0
version_ge() {
    awk -v a="$1" -v b="$2" 'BEGIN {
        na = split(a, x, "."); nb = split(b, y, "."); n = (na > nb) ? na : nb
        for (i = 1; i <= n; i++) { if (x[i] + 0 > y[i] + 0) exit 0; if (x[i] + 0 < y[i] + 0) exit 1 }
        exit 0 }'
}
if ! command -v alacritty >/dev/null 2>&1; then
    todo "alacritty が見つからない。brew install --cask kiyo510/tap/alacritty で入れる（公式の cask は無効化されたので、自分の tap から入れる）"
else
    # 出力は「alacritty 0.15.1 (xxxxxxx)」
    alacritty_version="$(alacritty --version 2>/dev/null | awk '{ print $2 }')"
    if ! printf '%s' "$alacritty_version" | grep -qE '^[0-9]+(\.[0-9]+)*$'; then
        todo "alacritty --version から版を読めなかった（出力: $(alacritty --version 2>&1 | head -1)）。${ALACRITTY_MIN} 以上かを手で確かめる"
    elif ! version_ge "$alacritty_version" "$ALACRITTY_MIN"; then
        todo "Alacritty が ${alacritty_version} で、${ALACRITTY_MIN} より古い（設定ファイルを読めない）。brew upgrade --cask kiyo510/tap/alacritty で上げる"
    fi
fi

# Brewfile のうち入っていないもの（work なら仕事用も）。brew bundle check --verbose は足りないものを
# 標準エラーに「→ Formula x needs to be installed.」の形で出し、終了コード 1 を返す
brewfiles=("$PROJECT_ROOT/Brewfile")
bundle_target=brew-bundle
if [ "$profile" = work ]; then
    bundle_target=brew-bundle-work
    brewfiles+=("$PROJECT_ROOT/Brewfile.work")
    [ -f "$PROJECT_ROOT/Brewfile.local" ] && brewfiles+=("$PROJECT_ROOT/Brewfile.local")
fi
if ! command -v brew >/dev/null 2>&1; then
    todo "brew が見つからないので、Brewfile のものが入っているかを確かめられない。setup.sh を流し直す"
else
    for bf in "${brewfiles[@]}"; do
        name="$(basename "$bf")"
        if out="$(brew bundle check --verbose --no-upgrade --file="$bf" 2>&1)"; then
            continue
        fi
        missing="$(printf '%s\n' "$out" | sed -n 's/^→ //p')"
        if [ -z "$missing" ]; then
            todo "brew bundle check --file=$name が失敗した（出力: $(printf '%s' "$out" | head -1)）"
            continue
        fi
        while IFS= read -r line; do
            todo "${name}: ${line}（make ${bundle_target} を流し直す。失敗するなら brew の出力を見る）"
        done <<< "$missing"
    done
fi

if [ "${#TODO[@]}" -eq 0 ]; then
    echo "完了"
else
    echo "残っている手作業（${#TODO[@]} 件。プロファイル: ${profile}）:"
    printf -- '- %s\n' "${TODO[@]}"
fi
exit 0
