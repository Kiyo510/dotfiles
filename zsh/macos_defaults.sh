# setup.sh から source される。何度流しても、値が違う項目だけを書き、1 つでも書いたときだけ killall する

# ========== Keybord modifier ==========
#defaults -currentHost read  -g
#keyboard_vid=$(ioreg -n 'Apple Internal Keyboard' -r | grep -E 'idVendor' | awk '{ print $4 }'); echo ${keyboard_vid}
#keyboard_pid=$(ioreg -n 'Apple Internal Keyboard' -r | grep -E 'idProduct' | awk '{ print $4 }')
#keyboardid="${keyboard_vid}-${keyboard_pid}-0"
## Capls Lock キーを control キーにする．
#defaults -currentHost write -g com.apple.keyboard.modifiermapping.${keyboardid} -array-add '<dict><key>HIDKeyboardModifierMappingDst</key><integer>30064771300</integer><key>HIDKeyboardModifierMappingSrc</key><integer>30064771129</integer></dict>'
# osascript  fix_control_key.scpt
# read -p "システム環境設定>セキュリティとプライバシ>プライバシー>アクセシビリティ にて、ターミナルからのアプリケーションの制御を許可してください"
# osascript  fix_control_key.scpt

MACOS_DEFAULTS_CHANGED=0

# set_default <domain> <key> <-bool|-int|-float|-string> <value>
# defaults read は bool を 1／0 で、float を 0.1 のように表す。型（defaults read-type）と値の両方が同じなら書かない。
# 型が違えば（-int のつもりが float で入っている等）値が同じでも書き直す
set_default() {
    local domain="$1" key="$2" type="$3" value="$4"
    local want_type cur_type cur want
    case "$type" in
        -bool|-boolean) want_type="boolean"
            case "$value" in true|TRUE|yes|YES|1) want=1 ;; *) want=0 ;; esac ;;
        -int|-integer) want_type="integer"; want="$value" ;;
        -float) want_type="float"; want="$value" ;;
        -string) want_type="string"; want="$value" ;;
        *) echo "set_default: 型 $type には対応していません（$domain ${key}）" >&2; return 1 ;;
    esac
    cur_type="$(defaults read-type "$domain" "$key" 2>/dev/null | sed 's/^Type is //' || true)"
    cur="$(defaults read "$domain" "$key" 2>/dev/null || true)"
    if [ "$cur_type" = "$want_type" ]; then
        if [ "$want_type" = "float" ] || [ "$want_type" = "integer" ]; then
            if awk -v a="$cur" -v b="$want" 'BEGIN { exit !(a + 0 == b + 0) }'; then
                return 0
            fi
        elif [ "$cur" = "$want" ]; then
            return 0
        fi
    fi
    echo "defaults write $domain $key $type ${value}（今は ${cur_type:-未設定} ${cur}）"
    defaults write "$domain" "$key" "$type" "$value"
    MACOS_DEFAULTS_CHANGED=1
}

# ========== General ==========
set_default -g com.apple.mouse.scaling -string 3
set_default -g KeyRepeat -int 1
set_default -g InitialKeyRepeat -int 15
set_default -g NSDocumentRevisionsWindowTransformAnimation -bool false
# 以前は -float 0 を書いてから 0.10 で上書きしていた。2 回書くと毎回差分が出るので、最後の値だけにした
set_default -g QLPanelAnimationDuration -float 0.10

if [ ! -e "$HOME/Documents/Screen_Shot" ]; then
    mkdir -p "$HOME/Documents/Screen_Shot"
fi
set_default com.apple.screencapture location -string "$HOME/Documents/Screen_Shot"

# ========== Dock ==========
## size
set_default com.apple.dock tilesize -int 32
## position
set_default com.apple.dock orientation -string "left"

## autohide
set_default com.apple.dock autohide -bool true

## animate opening application
set_default com.apple.dock launchanim -bool false

## autohide time
set_default com.apple.dock autohide-time-modifier -int 0

## autohide delay
set_default com.apple.dock autohide-delay -float 0

## Show indicators for open applications
set_default com.apple.dock show-process-indicators -bool true

##  Minimize windows into application icon
set_default com.apple.dock minimize-to-application -bool true

## disabble drop shadow（以前から文字列の "true" で書いている）
set_default com.apple.screencapture disable-shadow -string true

## change default filename
set_default com.apple.screencapture name -string "Screen Shot"

set_default com.apple.dock position-immutable -bool true

# ========== Finder ==========
set_default com.apple.finder DisableAllAnimations -bool true
set_default com.apple.finder _FXShowPosixPathInTitle -bool true
set_default com.apple.finder PathBarRootAtHome -bool yes

# ========== Siri ==========

## Siri icon on menu ber
set_default com.apple.Siri StatusMenuVisible -bool false

# ========== 既定のブラウザ ==========
if ! "$PROJECT_ROOT/scripts/default-browser.sh"; then
    echo "既定のブラウザを Chrome にできませんでした。止めずに進めます（$PROJECT_ROOT/scripts/default-browser.sh で流し直す）" >&2
fi

# ========== killall ==========
# 書いたときだけ再起動する。動いていないプロセスで killall が失敗しても止めない
if [ "$MACOS_DEFAULTS_CHANGED" = 1 ]; then
    for proc in Dock Finder cfprefsd SystemUIServer; do
        killall "$proc" || true
    done
else
    echo "macOS の設定は変更なし"
fi
