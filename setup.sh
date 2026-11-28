#!/bin/bash
cat <<'EOF'

  __          __       ___      ___
 /\ \        /\ \__  /'___\ __ /\_ \
 \_\ \    ___\ \ ,_\/\ \__//\_\\//\ \      __    ____
 /'_` \  / __`\ \ \/\ \ ,__\/\ \ \ \ \   /'__`\ /',__\
/\ \L\ \/\ \L\ \ \ \_\ \ \_/\ \ \ \_\ \_/\  __//\__, `\
\ \___,_\ \____/\ \__\\ \_\  \ \_\/\____\ \____\/\____/
 \/__,_ /\/___/  \/__/ \/_/   \/_/\/____/\/____/\/___/


EOF

set -eu

PROJECT_ROOT="$HOME/dotfiles"
ALFRED_DIR="$HOME/Library/Application Support/Alfred"

echo "start setup..."

# Homebrew のインストーラは今のシェルの PATH を通さないので、ここで shellenv を読む。
# ログインシェルでは zsh/.zprofile が読む。~/.zprofile はそこへのリンクなので追記しない（追記するとリポジトリのファイルが変わる）
load_brew() {
    for brew_bin in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        if [ -x "$brew_bin" ]; then
            eval "$("$brew_bin" shellenv)"
            return 0
        fi
    done
    return 1
}

# Homebrew を clone より先に入れる。まっさらな Mac には git が無く、Homebrew のインストーラが
# Command Line Tools（Apple の git を含む）を入れるため。ここより前で git を使わない
if ! command -v brew >/dev/null 2>&1 && ! load_brew; then
    # Install homebrew: https://brew.sh/
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    load_brew || { echo "Homebrew を入れたが brew が見つからない" >&2; exit 1; }
fi

# 以前の setup.sh は Alfred の設定フォルダを ~/dotfiles/alfred に置いていた。alfred/ は git 管理から外したので、
# 古い版から pull すると ~/dotfiles/alfred が消え、Alfred の設定を失う。prefs.json の current と
# 設定フォルダのリンク先のどちらかが ~/dotfiles/alfred を指していれば、写しを取って止まる
alfred_uses_dotfiles() {
    local current="" link=""
    if [ -f "$ALFRED_DIR/prefs.json" ]; then
        current="$(plutil -extract current raw -o - "$ALFRED_DIR/prefs.json" 2>/dev/null || true)"
    fi
    if [ -L "$ALFRED_DIR/Alfred.alfredpreferences" ]; then
        link="$(readlink "$ALFRED_DIR/Alfred.alfredpreferences")"
    fi
    case "$current" in "$PROJECT_ROOT/alfred"|"$PROJECT_ROOT/alfred/"*) return 0 ;; esac
    case "$link" in "$PROJECT_ROOT/alfred"|"$PROJECT_ROOT/alfred/"*) return 0 ;; esac
    return 1
}

stop_for_alfred() {
    local backup="$HOME/alfred-backup-$(date +%Y%m%d)"
    if [ -e "$backup" ]; then
        backup="$backup-$(date +%H%M%S)"
    fi
    echo "Alfred の設定フォルダが $PROJECT_ROOT/alfred を指しています。" >&2
    if [ -d "$PROJECT_ROOT/alfred" ]; then
        cp -R "$PROJECT_ROOT/alfred" "$backup"
        echo "写しを $backup に取りました。" >&2
    fi
    echo "Alfred の設定画面（Advanced → Syncing の Set preferences folder）で Sync folder を Google Drive に移してから、もう一度流してください。" >&2
    echo "Powerpack が無く Sync folder を変えられないときは、README の「止まる場面」の表にある手順で標準の場所へ写してから流してください。" >&2
    exit 1
}

# 未コミットの変更があれば止める（stash すると戻し忘れて見えなくなるので、しない）。
# master 以外のブランチでは作業中とみなして pull しない。push していないコミットは --rebase で載せ直す
update_dotfiles() {
    cd "$PROJECT_ROOT"
    # Alfred の確かめを未コミットの確かめより先にする。古い版の作業ツリーでは Alfred が書き換えた prefs.plist が
    # 未コミットの変更として出るので、先に止まると写しを取らないまま「捨ててから流し直す」ことになる
    if alfred_uses_dotfiles; then
        stop_for_alfred
    fi
    if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
        echo "$PROJECT_ROOT に未コミットの変更があるので止めます。コミットするか捨ててから、もう一度流してください。" >&2
        git status --short --untracked-files=no >&2
        exit 1
    fi
    local branch
    branch="$(git symbolic-ref --short -q HEAD || true)"
    if [ "$branch" != "master" ]; then
        echo "master 以外（${branch:-detached HEAD}）にいるので pull しません"
        return 0
    fi
    # 取得だけは .gitconfig の insteadOf（https → ssh）を効かせず https で行う。鍵を GitHub に登録する前（登録に失敗して
    # 流し直したときなど）でも、ここで止まらずに鍵の登録まで進めるように。載せ直しはコミットの名前とメールが要るので、普段の設定で行う
    if ! GIT_CONFIG_GLOBAL=/dev/null git fetch origin master; then
        echo "git fetch origin master が失敗したので止めます（ネットワークか GitHub への接続を確かめてから、もう一度流してください）。" >&2
        exit 1
    fi
    if ! git rebase FETCH_HEAD; then
        if [ -d "$(git rev-parse --git-path rebase-merge)" ] || [ -d "$(git rev-parse --git-path rebase-apply)" ]; then
            git rebase --abort
        fi
        echo "origin/master への載せ直し（git rebase）が衝突したので止めます（載せ直す前の状態に戻しました）。$PROJECT_ROOT で手で git pull --rebase origin master をし、衝突を直してから、もう一度流してください。" >&2
        exit 1
    fi
}

if [ ! -d "$PROJECT_ROOT" ]; then
    git clone https://github.com/Kiyo510/dotfiles.git "$PROJECT_ROOT"
elif [ "${DOTFILES_NO_UPDATE:-}" = "true" ]; then
    # CI では checkout した版をそのまま試すので pull しない
    echo "$PROJECT_ROOT already downloaded. DOTFILES_NO_UPDATE=true なので更新しません"
else
    echo "$PROJECT_ROOT already downloaded. Updating..."
    update_dotfiles
fi

# プロファイル（work／personal）は DOTFILES_PROFILE → ~/.config/dotfiles/profile → 対話 → personal の順で決める。
# 環境変数か対話で決めたときはファイルに書き、2 回目以降は付けずに流せるようにする。
# 端末でない（CI や stdin を塞いだ実行）ときは聞かずに personal にし、ファイルには書かない（次に端末で流したときに聞くため）
PROFILE_FILE="$HOME/.config/dotfiles/profile"

save_profile() {
    mkdir -p "$(dirname "$PROFILE_FILE")"
    printf '%s\n' "$1" > "$PROFILE_FILE"
    echo "プロファイル $1 を $PROFILE_FILE に書きました"
}

decide_profile() {
    local saved="" answer=""
    if [ -n "${DOTFILES_PROFILE:-}" ]; then
        case "$DOTFILES_PROFILE" in
            work|personal) ;;
            *) echo "DOTFILES_PROFILE は work か personal にしてください（今は ${DOTFILES_PROFILE}）" >&2; exit 1 ;;
        esac
        PROFILE="$DOTFILES_PROFILE"
        if [ ! -f "$PROFILE_FILE" ] || [ "$(cat "$PROFILE_FILE")" != "$PROFILE" ]; then
            save_profile "$PROFILE"
        fi
        return 0
    fi
    if [ -f "$PROFILE_FILE" ]; then
        saved="$(cat "$PROFILE_FILE")"
        case "$saved" in
            work|personal) PROFILE="$saved"; return 0 ;;
            *) echo "$PROFILE_FILE の中身（${saved}）が work でも personal でもないので、決め直します" >&2 ;;
        esac
    fi
    if [ -t 0 ]; then
        printf 'プロファイルを personal（個人用）にしますか？ いいえなら work（仕事用）にします [Y/n]: '
        read -r answer || answer=""
        case "$answer" in
            [Nn]|[Nn][Oo]|いいえ) PROFILE="work" ;;
            *) PROFILE="personal" ;;
        esac
        save_profile "$PROFILE"
    else
        PROFILE="personal"
        echo "端末でないので、プロファイルを聞かずに personal にします（${PROFILE_FILE} には書きません）"
    fi
}

decide_profile
echo "プロファイル: $PROFILE"

cd "$PROJECT_ROOT"

# SKIP_BREW_BUNDLE=true なら飛ばす（以前の CI はキャッシュが当たると立てていた。今の CI は立てず、2 回目の判定 scripts/check-second-run.sh は外して流す）。
# 入っているものは更新しない（--no-upgrade。更新は make brew-upgrade）。
# 1 つ入らなくても残りの設定は進めたいので、失敗しても止めずに標準エラーに出す。入らなかったものは brew bundle check で分かる
# link.sh より前に流す。link.sh がリンクする .gitconfig は https の GitHub を ssh に書き換えるので、
# 鍵を GitHub に登録する前（新しい Mac・CI）だと tap の clone が Permission denied (publickey) で落ちる。
# brew は GIT_CONFIG_GLOBAL などの環境変数を子プロセスに渡さないので、brew の側からは外せない
if [ "${SKIP_BREW_BUNDLE:-}" != "true" ]; then
    if ! make -C "$PROJECT_ROOT" brew-bundle; then
        echo "make brew-bundle が失敗しました。止めずに進めます（入らなかったものは brew bundle check --file=$PROJECT_ROOT/Brewfile で確かめる）" >&2
    fi
    # work なら仕事用も入れる。共通が失敗しても流す
    if [ "$PROFILE" = "work" ] && ! make -C "$PROJECT_ROOT" brew-bundle-work-only; then
        echo "make brew-bundle-work-only が失敗しました。止めずに進めます（brew bundle check --file=$PROJECT_ROOT/Brewfile.work で確かめる）" >&2
    fi
fi

# link.sh は source でなく別のプロセスで流す。source すると link.sh が $0 から自分の場所を求めるので、README のワンライナー
# （/bin/bash -c "$(curl ...)"）では $0 が /bin/bash になり、DOTFILES が /bin になってリンクを 1 つも張らない。
# setup.sh に渡した引数（--dry-run など）も link.sh にだけ効いてしまう
/bin/bash "$PROJECT_ROOT/link.sh"

# Claude Code の ~/.claude/settings.json は、無いとき（新しい Mac）だけ生成する。
# 既にあれば /config などで画面から変えた設定を消さないよう、差分を見せるだけにする
if ! command -v jq >/dev/null 2>&1; then
    echo "jq がないので ~/.claude/settings.json を生成していません（jq を入れてから make claude-settings を流す）" >&2
elif [ ! -e "$HOME/.claude/settings.json" ]; then
    make -C "$PROJECT_ROOT" claude-settings
else
    make -C "$PROJECT_ROOT" claude-settings-diff
    echo "~/.claude/settings.json が既にあるので生成していません。上の差分を確かめ、残したい変更を base か company に移してから make claude-settings を流す" >&2
fi

# GitHub に SSH で入れるかを ssh -T で確かめる。成功しても終了コードは 1 なので、出力の文言で判定する。
# BatchMode でパスフレーズや yes/no を聞かせず、まっさらな Mac（known_hosts が空）でも accept-new で github.com の鍵を受け入れる
github_ssh_ok() {
    ssh -T -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 git@github.com 2>&1 \
        | grep -q 'successfully authenticated'
}

SSH_KEY="$HOME/.ssh/id_ed25519"
SSH_CONFIG="$HOME/.ssh/config"

# ~/.ssh/config の Host github.com に、足りない行だけを書き足す。~/.ssh は dotfiles で管理しないので、リンクにはしない。
# Host github.com が無ければ末尾に足し、あれば Host の行の直後に足りない行を差し込む（キーは大文字小文字を区別しない）。
# ~/.ssh/config がリンクでも実体を書き換えるよう、mv でなく cat で書き戻す
ensure_ssh_config() {
    local want=("AddKeysToAgent yes" "UseKeychain yes" "IdentityFile ~/.ssh/id_ed25519")
    local missing=() line key tmp
    mkdir -p "$HOME/.ssh"
    chmod 700 "$HOME/.ssh"
    if [ ! -e "$SSH_CONFIG" ]; then
        : > "$SSH_CONFIG"
        chmod 600 "$SSH_CONFIG"
    fi
    if ! grep -qiE '^[[:space:]]*Host[[:space:]]+github\.com[[:space:]]*$' "$SSH_CONFIG"; then
        {
            if [ -s "$SSH_CONFIG" ]; then echo; fi
            echo "Host github.com"
            for line in "${want[@]}"; do echo "  $line"; done
        } >> "$SSH_CONFIG"
        echo "$SSH_CONFIG に Host github.com を書き足しました"
        return 0
    fi
    for line in "${want[@]}"; do
        key="${line%% *}"
        # Host github.com の塊（次の Host か Match の行まで）に、そのキーがあるか
        if ! awk -v key="$key" '
            tolower($0) ~ /^[[:space:]]*(host|match)[[:space:]]/ { inblock = (tolower($0) ~ /^[[:space:]]*host[[:space:]]+github\.com[[:space:]]*$/); next }
            inblock && tolower($1) == tolower(key) { found = 1 }
            END { exit !found }' "$SSH_CONFIG"; then
            missing+=("$line")
        fi
    done
    if [ "${#missing[@]}" -eq 0 ]; then
        return 0
    fi
    tmp="$(mktemp)"
    # 改行を含む値は awk -v だと macOS の awk で崩れることがあるので、環境変数で渡す
    SSH_CONFIG_ADD="$(printf '  %s\n' "${missing[@]}")" awk '
        { print }
        !done && tolower($0) ~ /^[[:space:]]*host[[:space:]]+github\.com[[:space:]]*$/ { print ENVIRON["SSH_CONFIG_ADD"]; done = 1 }' \
        "$SSH_CONFIG" > "$tmp"
    cat "$tmp" > "$SSH_CONFIG"
    rm -f "$tmp"
    echo "$SSH_CONFIG の Host github.com に書き足しました: ${missing[*]}"
}

# gh で公開鍵を GitHub に登録する。未ログインならブラウザで admin:public_key 付きでログインし、
# ログイン済みで admin:public_key が無ければ refresh で足す。途中でやめたら 1 を返す
register_ssh_key() {
    if ! command -v gh >/dev/null 2>&1; then
        echo "gh がないので公開鍵を GitHub に登録できません" >&2
        return 1
    fi
    if ! gh auth status -h github.com >/dev/null 2>&1; then
        gh auth login -h github.com --web -s admin:public_key -p ssh --skip-ssh-key || return 1
    elif ! gh auth status -h github.com 2>&1 | grep -q 'admin:public_key'; then
        gh auth refresh -h github.com -s admin:public_key || return 1
    fi
    gh ssh-key add "$SSH_KEY.pub" --title "$(hostname -s)" --type authentication || return 1
}

# 鍵が無ければパスフレーズ付きで作り、キーチェーンに入れ、~/.ssh/config を整え、GitHub に登録する。
# 失敗しても setup.sh は止めない（呼び出し側で知らせる）。set -e は if の中の関数では効かないので、1 つずつ確かめる
setup_github_ssh() {
    ensure_ssh_config || return 1
    if [ ! -e "$SSH_KEY" ]; then
        echo "SSH 鍵 $SSH_KEY を作ります。パスフレーズを入れてください"
        ssh-keygen -t ed25519 -f "$SSH_KEY" || return 1
    fi
    ssh-add --apple-use-keychain "$SSH_KEY" || return 1
    register_ssh_key || return 1
}

# SSH が通らず端末のときだけ鍵を作って登録する。端末でない（CI など）ときは飛ばす。
# ssh -T は通信するので、結果を GITHUB_SSH に持ち、submodule の取り方の判定にも使う
GITHUB_SSH=false
if github_ssh_ok; then
    GITHUB_SSH=true
    echo "GitHub に SSH で入れるので、SSH 鍵の処理を飛ばします"
elif [ -t 0 ]; then
    if setup_github_ssh && github_ssh_ok; then
        GITHUB_SSH=true
        echo "SSH 鍵を GitHub に登録しました"
    else
        echo "SSH 鍵を GitHub に登録できませんでした。止めずに進めます（submodule は https で取ります。setup.sh を流し直すと続きから行う）" >&2
    fi
else
    echo "端末でないので、SSH 鍵の作成と GitHub への登録を飛ばします"
fi

# submodule（Alacritty のテーマと tmux-resurrect）を取る。.gitconfig は https を ssh に書き換えるので、
# SSH が通らないときは GIT_CONFIG_GLOBAL=/dev/null で ~/.gitconfig を読ませず、https のまま取る
submodule_ok=true
if [ "$GITHUB_SSH" = true ]; then
    git -C "$PROJECT_ROOT" submodule update --init || submodule_ok=false
else
    echo "GitHub に SSH で入れないので、submodule を https で取ります"
    GIT_CONFIG_GLOBAL=/dev/null git -C "$PROJECT_ROOT" submodule update --init || submodule_ok=false
fi
if [ "$submodule_ok" != true ]; then
    echo "git submodule update --init が失敗しました。止めずに進めます（cd $PROJECT_ROOT && git submodule update --init で取り直す）" >&2
fi

# Claude Code は公式が推奨するネイティブインストーラで入れる（https://code.claude.com/docs/en/setup）。
# ~/.local/bin/claude に入り、自動で更新される。PATH は zsh/config.zsh が通す。インストーラはシェルの設定ファイルを書き換えない。
# 入っていれば飛ばす（インストーラは入っていても毎回取り直すため）。curl が落ちても bash は空の入力で成功するので pipefail で拾う。
# 以前は Brewfile の npm で入れていた
if [ -x "$HOME/.local/bin/claude" ]; then
    echo "Claude Code は入っているので飛ばします"
elif ! (set -o pipefail; curl -fsSL https://claude.ai/install.sh | bash); then
    echo "Claude Code を入れられませんでした。止めずに進めます（curl -fsSL https://claude.ai/install.sh | bash で流し直す）" >&2
fi

# 他人が配布する Claude Code のスキルは、公式のプラグインのマーケットプレイスから入れる（https://code.claude.com/docs/en/plugins/install）。
# プラグインのスキルは /<プラグイン名>:<スキル名> で呼ぶ（例: /mattpocock-skills:tdd）。どちらのリポジトリも marketplace.json を持つ。
# marketplace add も install も、入っていれば何もせず exit 0 を返す。~/.claude/settings.json の enabledPlugins と
# extraKnownMarketplaces にも書き込むので、claude/settings.base.json にも同じものを置き、make claude-settings で消えないようにする。
# GitHub は https で取る。CLAUDE_CODE_PLUGIN_PREFER_HTTPS=1 で ssh を選ばせず、GIT_CONFIG_GLOBAL=/dev/null で .gitconfig の
# insteadOf（https → ssh）も効かせない（鍵を GitHub に登録する前の新しい Mac や CI では、ssh だと clone が落ちる）。
# 以前は npx skills（vercel-labs/skills）で ~/.claude/skills にコピーしていた
add_claude_plugin() {
    local repo="$1" plugin="$2"
    if ! GIT_CONFIG_GLOBAL=/dev/null CLAUDE_CODE_PLUGIN_PREFER_HTTPS=1 "$HOME/.local/bin/claude" plugin marketplace add "$repo" --scope user </dev/null ||
        ! GIT_CONFIG_GLOBAL=/dev/null CLAUDE_CODE_PLUGIN_PREFER_HTTPS=1 "$HOME/.local/bin/claude" plugin install "$plugin" --scope user </dev/null; then
        echo "Claude Code のプラグイン $plugin を入れられませんでした。止めずに進めます（setup.sh を流し直す）" >&2
    fi
}

if [ -x "$HOME/.local/bin/claude" ]; then
    add_claude_plugin mattpocock/skills mattpocock-skills@mattpocock
    add_claude_plugin coji/natural-japanese natural-japanese@natural-japanese
else
    echo "Claude Code がないので、プラグインを入れていません（Claude Code を入れてから setup.sh を流し直す）" >&2
fi

# Node は mise で入れる（config/mise/config.toml を link.sh が ~/.config/mise/config.toml にリンクしている）。
# mise install は入っている版を入れ直さないので、2 回目以降は何もしない
if command -v mise >/dev/null 2>&1; then
    if ! mise install; then
        echo "mise install が失敗しました。止めずに進めます（mise install で流し直す）" >&2
    fi
else
    echo "mise がないので Node を入れていません（brew bundle で mise を入れてから setup.sh を流し直す）" >&2
fi

# Go は asdf で入れる。版は ~/.tool-versions（asdf/.tool-versions へのリンク）の golang の 1 行で決まる。
# asdf plugin add は入っていれば何もせず、asdf install も入っている版を入れ直さない。
# asdf install は今いるディレクトリから上へ .tool-versions を探すので、~ で流す。
# sync.sh は source すると $0 が setup.sh になり go_tool.txt を見失うので、別のプロセスで流す
# asdf plugin add はプラグインの一覧とプラグインを git clone する。.gitconfig の insteadOf（https → ssh）を効かせず
# https で取る（鍵を GitHub に登録する前の新しい Mac や CI では、ssh だと Permission denied (publickey) で落ちる）
if command -v asdf >/dev/null 2>&1; then
    if GIT_CONFIG_GLOBAL=/dev/null asdf plugin add golang && (cd "$HOME" && asdf install); then
        if ! bash "$PROJECT_ROOT/asdf/go/sync.sh"; then
            echo "asdf/go/sync.sh が失敗しました。止めずに進めます（bash $PROJECT_ROOT/asdf/go/sync.sh で流し直す）" >&2
        fi
    else
        echo "asdf で go を入れられなかったので、Go のツールを入れていません（cd ~ && asdf install を直してから setup.sh を流し直す）" >&2
    fi
else
    echo "asdf がないので Go と Go のツールを入れていません（brew bundle で asdf を入れてから setup.sh を流し直す）" >&2
fi

cd "$PROJECT_ROOT"
# VSCode の settings.json・keybindings.json は link.sh がリンクする。ここでは拡張だけを同期する。
# source すると $0 が setup.sh になり、sync.sh が自分の場所を取り違えるので、別のプロセスで流す
"$PROJECT_ROOT/vscode/sync.sh"

# Alfred の設定は dotfiles で管理せず、Google Drive の Sync folder に置く。Alfred は Sync folder のパスを
# prefs.json の current に持つので、そこを Google Drive の Alfred.alfredpreferences に向ける。
# パスは ~/.config/dotfiles/alfred-sync-folder に覚え、無ければ ~/Library/CloudStorage/*/ の下を探す。
# 探すのは 4 階層まで（GoogleDrive-<アカウント>/My Drive/<フォルダ>/Alfred.alfredpreferences が 3 階層目）。Drive 全体を辿ると遅いため
# Sync folder は Powerpack が無いと変えられない。そういう Mac ではファイルに local と書き、同期せず標準の場所で使う
ALFRED_SYNC_FILE="$HOME/.config/dotfiles/alfred-sync-folder"
ALFRED_BUNDLE_ID="com.runningwithcrayons.Alfred"

alfred_sync_guide() {
    echo "Alfred の設定画面（Advanced → Syncing の Set preferences folder）で、Google Drive の Alfred.alfredpreferences を Sync folder に指定してください。$1" >&2
    echo "Powerpack が無く同期しないなら、echo local > $ALFRED_SYNC_FILE で次からこの案内を出さなくなります。" >&2
}

# 使う Sync folder を ALFRED_SYNC に入れる。決まらなければ 1 を返す
find_alfred_sync_folder() {
    local saved="" line found=()
    ALFRED_SYNC=""
    if [ -f "$ALFRED_SYNC_FILE" ]; then
        saved="$(cat "$ALFRED_SYNC_FILE")"
        if [ -d "$saved" ]; then
            ALFRED_SYNC="${saved%/}"
            return 0
        fi
        echo "$ALFRED_SYNC_FILE のパス（${saved}）が無いので、~/Library/CloudStorage の下を探し直します" >&2
    fi
    if [ -d "$HOME/Library/CloudStorage" ]; then
        while IFS= read -r line; do
            found+=("$line")
        done < <(find "$HOME/Library/CloudStorage"/*/ -maxdepth 4 -name Alfred.alfredpreferences -type d -prune -print 2>/dev/null)
    fi
    case "${#found[@]}" in
        1) ALFRED_SYNC="${found[0]%/}"; return 0 ;;
        0) alfred_sync_guide "（~/Library/CloudStorage の下に Alfred.alfredpreferences が見つかりませんでした）" ;;
        *)
            alfred_sync_guide "（~/Library/CloudStorage の下に Alfred.alfredpreferences が ${#found[@]} 個あり、どれか決められませんでした。使うパスを $ALFRED_SYNC_FILE に 1 行で書いても決まります）"
            printf '  %s\n' "${found[@]}" >&2 ;;
    esac
    return 1
}

# prefs.json の current を書き換える。動いている Alfred は終わるときに prefs.json を書き戻しうるので、先に止め、書いたあとで起動し直す
point_alfred_to() {
    local target="$1" prefs="$ALFRED_DIR/prefs.json" running=false i
    if pgrep -x Alfred >/dev/null 2>&1; then
        running=true
        echo "Alfred を止めます"
        osascript -e "tell application id \"$ALFRED_BUNDLE_ID\" to quit" >/dev/null 2>&1 || true
        for i in 1 2 3 4 5 6 7 8 9 10; do
            pgrep -x Alfred >/dev/null 2>&1 || break
            sleep 1
        done
        if pgrep -x Alfred >/dev/null 2>&1; then
            echo "Alfred が止まらないので、prefs.json を書き換えずに進めます" >&2
            alfred_sync_guide "（パス: ${target}）"
            return 1
        fi
    fi
    local ok=true
    mkdir -p "$ALFRED_DIR"
    if [ -f "$prefs" ]; then
        plutil -replace current -string "$target" "$prefs" || ok=false
    else
        # 空の JSON（{}）には plutil -replace が効かないので、XML で作ってから JSON にする
        { plutil -create xml1 "$prefs" && plutil -replace current -string "$target" "$prefs" && plutil -convert json "$prefs"; } || ok=false
    fi
    if [ "$running" = true ]; then
        echo "Alfred を起動し直します"
        open -b "$ALFRED_BUNDLE_ID" || echo "Alfred を起動し直せませんでした。手で起動してください" >&2
    fi
    if [ "$ok" != true ]; then
        echo "$prefs の current を書き換えられませんでした" >&2
        alfred_sync_guide "（パス: ${target}）"
        return 1
    fi
    echo "Alfred の Sync folder を $target に向けました"
}

setup_alfred_sync() {
    local current=""
    # ~/dotfiles/alfred を指したままなら、自動では移さない（決定 11。pull の前の確かめと同じ判定）
    if alfred_uses_dotfiles; then
        alfred_sync_guide "（今は $PROJECT_ROOT/alfred を指しているので、自動では向け直しません）"
        return 0
    fi
    if [ -f "$ALFRED_SYNC_FILE" ] && [ "$(cat "$ALFRED_SYNC_FILE")" = local ]; then
        echo "Alfred は同期せずに使います（$ALFRED_SYNC_FILE が local）"
        return 0
    fi
    find_alfred_sync_folder || return 0
    if [ -f "$ALFRED_DIR/prefs.json" ]; then
        current="$(plutil -extract current raw -o - "$ALFRED_DIR/prefs.json" 2>/dev/null || true)"
    fi
    if [ "${current%/}" = "$ALFRED_SYNC" ]; then
        echo "Alfred の Sync folder は既に $ALFRED_SYNC を向いています"
    elif ! point_alfred_to "$ALFRED_SYNC"; then
        return 0
    fi
    if [ ! -f "$ALFRED_SYNC_FILE" ] || [ "$(cat "$ALFRED_SYNC_FILE")" != "$ALFRED_SYNC" ]; then
        mkdir -p "$(dirname "$ALFRED_SYNC_FILE")"
        printf '%s\n' "$ALFRED_SYNC" > "$ALFRED_SYNC_FILE"
        echo "Alfred の Sync folder のパスを $ALFRED_SYNC_FILE に書きました"
    fi
}

setup_alfred_sync
source "$PROJECT_ROOT/zsh/macos_defaults.sh"

# install z。z は zsh の関数なので bash の command -v では見えない。~/z の有無で判定する
# （以前は command -v z で判定していたので、2 回目に git clone が「既にある」で失敗し、set -e で止まっていた）
if [ ! -d "$HOME/z" ]; then
    echo 'install z..'
    cd "$HOME"
    # 他人の公開リポジトリなので、.gitconfig の insteadOf（https → ssh）を効かせず https で取る。鍵の登録前でも取れるように
    GIT_CONFIG_GLOBAL=/dev/null git clone https://github.com/rupa/z.git "$HOME/z"
else
    echo 'z already installed.'
fi

# source "$PROJECT_ROOT/vim/skk.sh"

# 手作業が残っているもの（SSH 鍵の登録・Alfred の Sync folder・仕事用のローカルファイル・SKK の辞書・Alacritty の版・
# 入らなかった brew のもの）を最後に一覧で出す。端末でないときの personal はファイルに書かないので、決めたプロファイルを渡す。
# doctor は常に 0 で終わるが、念のため失敗しても止めない
DOTFILES_PROFILE="$PROFILE" make -C "$PROJECT_ROOT" --no-print-directory doctor || true

# 最後に zsh を開き直して設定を読み込ませる（zinit の導入もここで .zshrc が行う）。
# dotfiles-sync（zsh の関数）から流したときは DOTFILES_NO_EXEC_ZSH=1 が付くので開かない。開くと、打つたびに
# 今の zsh の上に zsh が 1 段ずつ積み重なり、カレントも移る。設定の読み直しは dotfiles-sync の側で行う
if [ "${DOTFILES_NO_EXEC_ZSH:-}" != "1" ]; then
    exec zsh
fi

cat <<END
**************************************************
DOTFILES SETUP FINISHED! 
**************************************************
END
