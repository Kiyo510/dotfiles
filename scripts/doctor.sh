#!/bin/bash
# setup.sh で済ませられず、手作業が残っているものだけを一覧で出す。何も残っていなければ「完了」とだけ出す。
# 確かめるだけで設定は書き換えない（ssh -T の accept-new が、初めて繋ぐときだけ ~/.ssh/known_hosts に github.com の鍵を書く）。setup.sh の最後と make doctor から流す。終了コードは常に 0
# （残っている手作業は失敗ではなく、setup.sh や CI を止める理由にしないため）
set -u

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROFILE_FILE="$HOME/.config/dotfiles/profile"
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

# SKK の辞書（vim/.vimrc の g:eskk#large_dictionary が見る macSKK の場所）
if [ ! -f "$HOME/Library/Containers/net.mtgto.inputmethod.macSKK/Data/Documents/Dictionaries/SKK-JISYO.L" ]; then
    todo "SKK の辞書 SKK-JISYO.L が無い。macSKK の辞書フォルダ ~/Library/Containers/net.mtgto.inputmethod.macSKK/Data/Documents/Dictionaries/ に置く"
fi

# Karabiner の規則「macSKK for Alacritty」が有効か。Alacritty（winit 0.30）では macSKK の空文字挿入が効かず、q・l がそのまま入るので、
# Karabiner で入力ソースの切り替えに置き換える。規則のファイルは link.sh が張るが、有効にするのは Karabiner の画面で行う
karabiner_json="$HOME/.config/karabiner/karabiner.json"
if ! { [ -f "$karabiner_json" ] && grep -q 'macSKK for Alacritty' "$karabiner_json"; }; then
    todo "Karabiner の規則「macSKK for Alacritty」が有効になっていない（Alacritty で SKK の q・l がそのまま入る）。Karabiner-Elements の Complex Modifications →「Add predefined rule」から有効にする"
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

# macOS が Homebrew の Tier 1 か。2026-09 から Apple シリコンの Sonoma 14 以下は Tier 3 で、新しい版の bottle が作られず、
# ソースからのビルドが失敗して入らないものが出る。mas 7.0.0 も macOS 15 から入っている /usr/bin/jq を探し、brew bundle は
# PATH から /opt/homebrew/bin を外して mas を呼ぶので、14 では mas のアプリをすべて確かめられない（mas-cli/mas#1274）
macos_version="$(sw_vers -productVersion 2>/dev/null || true)"
if [ -n "$macos_version" ] && ! version_ge "$macos_version" 15; then
    todo "macOS が ${macos_version} で、Homebrew の対象外（Tier 3）。bottle が無くビルドに失敗するものや、mas の確かめ（jq が見つからない）が失敗する。macOS 15 以上に上げてから setup.sh を流し直す"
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
            # 出力の頭は「==> Downloading Homebrew API data」のような進み具合の行のことがあるので、それを除いた行を見せる
            reason="$(printf '%s\n' "$out" | grep -v '^==> ' | grep -v '^[[:space:]]*$' | head -3 | paste -sd ' ' -)"
            todo "brew bundle check --file=$name が失敗した（出力: ${reason:-$(printf '%s' "$out" | head -1)}）。brew bundle check --verbose --no-upgrade --file=$bf で全体を見る"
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
