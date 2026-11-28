#!/bin/bash
#
# setup.sh を流し終えた HOME で、setup.sh をもう一度流し、2 回目に何も変わらないことを確かめる。
# CI（.github/workflows/macos.yml）とローカルの試験（一時 HOME とスタブ）で同じものを流す。
#
#   scripts/check-second-run.sh
#
# 次の 5 つをすべて満たせば 0、1 つでも外れれば 1 で終わる。
#   1. link.sh が「変更 0 件」
#   2. brew の新規インストールが 0 件（brew bundle の Installing などの行が無く、brew list の版が前後で同じ）
#   3. killall が走らない（macOS の設定を書いていない）
#   4. ~/dotfiles の git status --porcelain が空
#   5. DOTFILES_NO_UPDATE が true でなければ、更新（git fetch と rebase）が流れて止まらなかった
# 判定に入れないもの: Go のツール（go install <ツール>@latest は毎回流す）、make doctor の結果（ログに出すだけ）、
# ~/.ssh/known_hosts（ssh -T の accept-new が 1 回目に github.com を書く。2 回目は既にあるので書かない）
#
# 2 回目は SKIP_BREW_BUNDLE を外して brew bundle を必ず流す。SKIP_BREW_BUNDLE=true が残っていると brew bundle が飛ばされ、
# 「新規インストール 0 件」が何も確かめずに通ってしまうため（以前の CI はキャッシュが当たると立てていた。今の CI は立てない）。
# brew bundle が流れたこと（make が出す「brew bundle ... --file=」の行）も確かめ、流れていなければ外れにする

set -u

PROJECT_ROOT="$HOME/dotfiles"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/check-second-run.XXXXXX")"
LOG="$WORK/setup-second-run.log"
KILLALL_LOG="$WORK/killall.log"
: > "$KILLALL_LOG"

# killall の呼び出しを記録してから本物（PATH の次の killall）を流す
mkdir -p "$WORK/bin"
cat > "$WORK/bin/killall" <<EOF
#!/bin/bash
echo "killall \$*" >> "$KILLALL_LOG"
PATH="$PATH" exec killall "\$@"
EOF
chmod +x "$WORK/bin/killall"

# brew list の版を formula と cask に分けて書き出す。brew が無ければ 1
brew_snapshot() {
    local formulae casks
    command -v brew >/dev/null 2>&1 || return 1
    formulae="$(brew list --formula --versions)" || return 1
    casks="$(brew list --cask --versions)" || return 1
    { printf '%s\n' "$formulae" | sed '/^$/d; s/^/formula /'
      printf '%s\n' "$casks" | sed '/^$/d; s/^/cask /'; } | sort
}

ng=0
result() {  # result OK|NG <項目> [詳細...]
    local status="$1" item="$2"
    shift 2
    echo "[$status] $item"
    if [ "$#" -gt 0 ]; then printf '       %s\n' "$@"; fi
    [ "$status" = OK ] || ng=1
}

brew_before=""
brew_ok=true
if ! brew_before="$(brew_snapshot)"; then
    brew_ok=false
fi

echo "===== setup.sh（2 回目）====="
# exec zsh は stdin を読むので、/dev/null を渡してすぐ終わらせる（端末でないので対話の処理も飛ぶ）。
# 1 回目（CI・make setup・README のワンライナー）と同じ /bin/bash（3.2）で流す。PATH の bash は 1 回目で入る Homebrew の 5.x になり、
# 3.2 でだけ落ちる書き方を見逃すため
env -u SKIP_BREW_BUNDLE PATH="$WORK/bin:$PATH" /bin/bash "$PROJECT_ROOT/setup.sh" </dev/null 2>&1 | tee "$LOG"
setup_status="${PIPESTATUS[0]}"
# brew bundle は進み具合の行に色を付けることがあるので、判定の前に外す
sed $'s/\x1b\\[[0-9;]*m//g' "$LOG" > "$LOG.plain"

echo
echo "===== 2 回目に変化が無いかの判定 ====="

if [ "$setup_status" -eq 0 ]; then
    result OK "setup.sh の 2 回目が最後まで流れた（exit 0）"
else
    result NG "setup.sh の 2 回目が exit $setup_status で終わった"
fi

# 1. link.sh
link_summary="$(grep -E '^変更 [0-9]+ 件' "$LOG.plain" || true)"
if [ "$(printf '%s\n' "$link_summary" | grep -c '^変更 0 件')" -eq 1 ] && [ "$(printf '%s\n' "$link_summary" | grep -c .)" -eq 1 ]; then
    result OK "link.sh が変更 0 件（${link_summary}）"
elif [ -z "$link_summary" ]; then
    result NG "link.sh の「変更 N 件」の行が無い（link.sh が流れていない）"
else
    details=()
    while IFS= read -r line; do details+=("$line"); done \
        < <(grep -E '^(link|relink|backup) |^変更 [0-9]+ 件' "$LOG.plain")
    result NG "link.sh が変更した" "${details[@]}"
fi

# 2. brew の新規インストール
if ! grep -qE '^brew bundle (.* )?--file=' "$LOG.plain"; then
    result NG "brew の新規インストール: brew bundle が流れていないので確かめられない"
elif [ "$(grep -cE '^brew bundle (.* )?--file=' "$LOG.plain")" -ne "$(grep -cE '^`brew bundle` complete!' "$LOG.plain")" ]; then
    # setup.sh は brew bundle の失敗を止めずに進むので、何も入れずに落ちた（Brewfile の構文の誤りなど）場合は
    # Installing の行も brew list の差も出ない。流した brew bundle がすべて complete! で終わったことも確かめる
    result NG "brew の新規インストール: brew bundle が complete! で終わっていない（失敗したので確かめられない）" \
        "$(grep -E '^`brew bundle` failed!|^make: \*\*\*|^Error: ' "$LOG.plain" | head -5)"
elif [ "$brew_ok" != true ] || [ -z "$brew_before" ]; then
    result NG "brew の新規インストール: 流す前の brew list を取れなかった（brew が無いか、何も入っていない）"
else
    brew_after="$(brew_snapshot || true)"
    # brew bundle の節（make が出す「brew bundle ... --file=」の行から「`brew bundle` complete!／failed!」か make のエラーまで）の中だけで数える。
    # 節の外の行（code --install-extension の「Installing extensions...」など）は brew の新規インストールではない
    actions="$(awk '
        /^brew bundle (.* )?--file=/ { inbundle = 1; next }
        inbundle && (/^`brew bundle` (complete|failed)!/ || /^make: \*\*\*/) { inbundle = 0; next }
        inbundle && /^(Installing|Upgrading|Reinstalling|Tapping) / { print }' "$LOG.plain")"
    diff_out="$(diff <(printf '%s\n' "$brew_before") <(printf '%s\n' "$brew_after") | grep -E '^[<>] ' || true)"
    if [ -z "$actions" ] && [ -z "$diff_out" ]; then
        result OK "brew の新規インストールが 0 件（brew list $(printf '%s\n' "$brew_before" | grep -c .) 件が前後で同じ）"
    else
        details=()
        while IFS= read -r line; do [ -n "$line" ] && details+=("brew bundle: $line"); done <<<"$actions"
        while IFS= read -r line; do [ -n "$line" ] && details+=("brew list の差（< 前 / > 後）: $line"); done <<<"$diff_out"
        result NG "brew が入れた・変えたものがある" "${details[@]}"
    fi
fi

# 3. killall
if [ -s "$KILLALL_LOG" ]; then
    details=()
    while IFS= read -r line; do details+=("$line"); done < "$KILLALL_LOG"
    result NG "killall が走った（macOS の設定を書き直している）" "${details[@]}"
else
    result OK "killall が走らなかった"
fi

# 4. git status
if ! porcelain="$(git -C "$PROJECT_ROOT" status --porcelain 2>&1)"; then
    result NG "git status が失敗した" "$porcelain"
elif [ -n "$porcelain" ]; then
    details=()
    while IFS= read -r line; do details+=("$line"); done <<<"$porcelain"
    result NG "$PROJECT_ROOT の git status --porcelain が空でない" "${details[@]}"
else
    result OK "$PROJECT_ROOT の git status --porcelain が空"
fi

# 5. 更新を通したか（DOTFILES_NO_UPDATE が true でないときだけ）。流れずに飛ばされると何も確かめずに通るので、
# 「Updating...」が出て、master 以外で飛ばした・取得や載せ直しで止まった、のどれでもないことを見る
if [ "${DOTFILES_NO_UPDATE:-}" != "true" ]; then
    if ! grep -q 'already downloaded. Updating\.\.\.' "$LOG.plain"; then
        result NG "更新: setup.sh が更新を流していない（Updating... の行が無い）"
    elif grep -qE 'にいるので pull しません|git fetch origin master が失敗|載せ直し（git rebase）が衝突' "$LOG.plain"; then
        result NG "更新: 更新が飛ばされたか止まった" "$(grep -E 'にいるので pull しません|git fetch origin master が失敗|載せ直し（git rebase）が衝突' "$LOG.plain" | head -3)"
    else
        result OK "更新（git fetch と rebase）が止まらずに流れた"
    fi
fi

echo "（2 回目のログ: ${LOG}）"
if [ "$ng" -ne 0 ]; then
    echo "2 回目に変化がありました" >&2
    exit 1
fi
echo "2 回目に変化はありませんでした"
