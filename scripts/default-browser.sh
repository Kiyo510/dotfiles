#!/bin/bash
# 既定のブラウザを Chrome にする。setup.sh の zsh/macos_defaults.sh から呼ぶ。単独でも流せる。
# defaults では変えられないので、NSWorkspace の API を osascript（JXA）から呼ぶ。
# 変えるときは macOS が確認のダイアログを出すので、端末でない（CI など）ときは変えない
set -eu

APP="${DEFAULT_BROWSER_APP:-/Applications/Google Chrome.app}"

if [ ! -d "$APP" ]; then
    echo "$APP がないので、既定のブラウザを変えていません" >&2
    exit 1
fi

# http と https の両方がすでに $APP なら 0 を返す
is_default() {
    osascript -l JavaScript - "$APP" >/dev/null 2>&1 <<'JXA'
ObjC.import('AppKit');
function run([app]) {
    const ws = $.NSWorkspace.sharedWorkspace;
    for (const scheme of ['http', 'https']) {
        const url = ws.URLForApplicationToOpenURL($.NSURL.URLWithString(scheme + '://example.com'));
        if (ObjC.unwrap(url.path) !== app) throw new Error(scheme);
    }
}
JXA
}

if is_default; then
    echo "既定のブラウザは変更なし"
    exit 0
fi

if [ ! -t 0 ]; then
    echo "端末でないので、既定のブラウザの変更を飛ばします"
    exit 0
fi

echo "既定のブラウザを $APP に変えます。確認のダイアログが出たら、変更するほうを押してください"
# http を変えると https も一緒に変わる。ダイアログの答えを待つあいだ、このプロセスを生かしておく
osascript -l JavaScript - "$APP" <<'JXA'
ObjC.import('AppKit');
function run([app]) {
    const ws = $.NSWorkspace.sharedWorkspace;
    const current = scheme =>
        ObjC.unwrap(ws.URLForApplicationToOpenURL($.NSURL.URLWithString(scheme + '://example.com')).path);
    ws.setDefaultApplicationAtURLToOpenURLsWithSchemeCompletionHandler($.NSURL.fileURLWithPath(app), 'http', $());
    for (let i = 0; i < 60; i++) {
        $.NSRunLoop.currentRunLoop.runUntilDate($.NSDate.dateWithTimeIntervalSinceNow(1));
        if (current('http') === app && current('https') === app) return;
    }
}
JXA

if ! is_default; then
    echo "既定のブラウザを変えられませんでした（ダイアログで断ったか、60 秒以内に答えなかった）" >&2
    exit 1
fi
echo "既定のブラウザを $APP に変えました"
