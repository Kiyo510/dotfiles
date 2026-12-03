# 判定基準

## 目次

- Docker
- IDE の旧バージョン（JetBrains / Android Studio）
- パッケージマネージャのキャッシュ
- ブラウザ・チャットアプリのキャッシュ
- アンインストール済みアプリの残骸
- モバイル開発まわり
- ~/.cache
- ~/.local
- 触らないもの

## Docker

`~/Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw` が数十 GB になりがち。中身の内訳は `docker system df` と `docker system df -v` で見る。

| 対象 | 判断 | コマンド |
|---|---|---|
| どのコンテナにも使われていないイメージ | ✅ | `docker image prune -a -f` |
| Build Cache | ✅ | `docker builder prune -a -f` |
| LINKS=0 の名前付きボリューム（例: `<project>_db-data`） | ⚠️ ローカル DB の中身。対応するリポジトリが ~/develop 等に残っているなら必ず本人に聞く | 個別に `docker volume rm <name>` |
| 使用中のボリューム | ❌ | — |

上の2コマンドはボリュームに触れない。実行後に `docker volume ls` で残したいボリュームが残っていることを確かめ、報告に書く。Docker.raw は prune 後に自動で縮む（`du -sh` で確認できる）。

## IDE の旧バージョン（JetBrains / Android Studio）

IDE はメジャー更新のたびに `Caches/JetBrains/<製品><版>`、`Application Support/JetBrains/<製品><版>`、`Logs/JetBrains/<製品><版>` を新しく作り、古い版のフォルダを残す。Android Studio は `Caches/Google/AndroidStudio<版>` と `Application Support/Google/AndroidStudio<版>` が同じ形。

現行版は `/Applications` と `~/Applications` の両方を探し、`defaults read <app>/Contents/Info CFBundleShortVersionString` で確かめる（Toolbox 経由だと ~/Applications に入る）。

| 対象 | 判断 |
|---|---|
| 現行より古い版の Caches・Logs | ✅ |
| 現行より古い版の Application Support | ✅ 設定は現行版へ引き継ぎ済みの前提。報告で「次回起動時に設定が引き継がれているか確認を」と添える |
| `Logs/JetBrains/Toolbox` | ✅ |
| 現行版の Caches | ⚠️ 消せるが次回起動時にインデックスを作り直すので数分待つ |
| `Daemon`・`Toolbox`・`consentOptions` などの版の付かないフォルダ | ❌ |

## パッケージマネージャのキャッシュ

| 対象 | 判断 | コマンド |
|---|---|---|
| `Caches/Homebrew` | ✅ | `brew cleanup --prune=all`（~/Library 外の caskroom の残骸も消える） |
| `pnpm/store/<版>` | ✅ | `pnpm store prune`。`pnpm store path` に出ない古い版のストアは丸ごと rm |
| `Caches/pnpm` | ✅ | rm |
| Go のビルドキャッシュ | ✅ | `go clean -cache`、`golangci-lint cache clean` |
| `Caches/node-gyp`、`Caches/pip` | ✅ | rm |
| `Caches/ms-playwright` のブラウザ本体 | ✅ | `chromium-*`・`chromium_headless_shell-*`・`ffmpeg-*` を rm。`mcp-chrome*` はプロファイルなので残す |

## ブラウザ・チャットアプリのキャッシュ

アプリが起動中なら保留する。消したキャッシュは次回起動時に作り直され、ログイン状態は別の場所にあるので残る。

| 対象 | 判断 |
|---|---|
| `Caches/Google/Chrome` | ✅ Chrome 終了後 |
| `Application Support/Google/GoogleUpdater/crx_cache` | ✅ |
| `Application Support/Slack/Cache`、`Application Support/discord/Cache` | ✅ アプリ終了後 |
| `Application Support/Google/Chrome/OptGuideOnDeviceModel` | ⚠️ Chrome 内蔵 AI のモデル（数 GB）。消しても再ダウンロードされるので、Chrome の設定でオンデバイス AI を切ってから消す |
| Chrome の `Default`／`Profile N`（Service Worker・IndexedDB を含む） | ❌ サイトのデータとログイン状態 |

## アンインストール済みアプリの残骸

scan.sh の「50MB 超」一覧と「インストール済みアプリ」を照合する。アプリ本体が `/Applications` にも `~/Applications` にも無いものの `Application Support/<App>`、`Caches/<App>`、`Logs/<App>`、`Caches/<app>-updater` は ✅。CLI として Homebrew 等で入っている可能性があるもの（例: GitKrakenCLI）は `which` で確かめ、判断が付かなければ ⚠️ にする。

アプリが入っていても `Caches/<app>-updater`（自動更新のダウンロード残り）は ✅。

## モバイル開発まわり

| 対象 | 判断 |
|---|---|
| `Developer/CoreSimulator/Caches/dyld` | ✅ シミュレータ起動時に作り直される |
| `Developer/Xcode/DerivedData` | ✅ |
| `Android/sdk/system-images` | ⚠️ `~/.android/avd` に AVD があれば使っている可能性があるので聞く |
| iOS シミュレータランタイム（`xcrun simctl list runtimes`） | ⚠️ iOS 開発をしていなければ `xcrun simctl runtime delete` |

## ~/.cache

| 対象 | 判断 | コマンド |
|---|---|---|
| `uv` | ✅ | `uv cache clean`。`uvx` で動いている MCP サーバー（aws-api など）がロックを持っていると待たされて止まる。`pgrep -fl uvx` で確かめ、動いていれば保留して、Claude のセッションを閉じてから流すよう頼む |
| `github-copilot/project-context` | ✅ | /bin/rm。Copilot が作り直す |
| `puppeteer`、`pkg/tmp-*` | ✅ | /bin/rm |
| 自作スキルのキャッシュ（`upgrade-audit` など） | ❌ 小さく、スキルの動作に使う | — |

`~/.npm/_cacache` と `_npx` も同じ扱いで ✅（`npm cache clean --force` と /bin/rm）。`~/go/pkg/mod` は `go clean -modcache`、`~/.gradle/caches`・`~/.docker/scout` は /bin/rm で ✅。

## ~/.local

| 対象 | 判断 | コマンド |
|---|---|---|
| `share/Trash` のうち元の場所が ~/Library・キャッシュのもの | ✅ | `info/*.trashinfo` の `Path=` で元の場所を見て、`files/<名前>` と `.trashinfo` を /bin/rm |
| `share/Trash` のその他 | ⚠️ 本人が意図して消したもの。元の場所と日付を見せて聞く | 同上。root 所有のもの（例: `AquaSKK.app`）は消せないので、`sudo /bin/rm -rf` をユーザーに流してもらう |
| `share/mise/installs` の旧バージョン | ⚠️ `mise ls` で config に書かれたバージョンは残す | `mise uninstall <tool>@<ver>` |
| `share/claude`、`share/nvim`、`state` | ❌ | — |

`~/.nodebrew`・`~/.nvm`・`~/.asdf` など mise へ移る前の管理ツールも ⚠️ で聞く。

## 触らないもの

- `Containers/com.docker.docker` をファイルとして消すこと
- `Keychains`、`Mail`、`Group Containers`、`Application Support/1Password`、`Application Support/Google/DriveFS`
- `Containers/com.apple.*` などの Apple 純正。OS が管理していて、消しても作り直される
