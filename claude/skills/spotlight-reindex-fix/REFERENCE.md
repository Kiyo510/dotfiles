# 次善策：リカバリーモードでストアを物理削除

`mdutil -E` を1時間待っても対象ファイルが索引に載らない、または短周期で再発を繰り返す場合のみ実施する。SIPを一時無効化して `.Spotlight-V100` を丸ごと物理削除し、完全に作り直す。**通常は手順2の `-E` で足りるので、まずそちらを尽くすこと。**

## 前提の確認
```
csrutil status          # enabled なら物理削除は不可。以下でSIPを外す
uname -m                # arm64 = Apple Silicon（リカバリーの入り方が違う）
```

## 手順

1. **リカバリーモードへ**
   - Apple Silicon: 電源長押し →「オプション」→ 続ける
   - Intel: 起動時に `⌘+R` 長押し

2. リカバリーの **ユーティリティ→ターミナル** で SIP を無効化 → 通常起動
   ```
   csrutil disable
   reboot
   ```

3. 通常起動後のTerminalで破損ストアを削除して作り直す（**フルパス `/bin/rm`** でエイリアス回避）
   ```
   sudo mdutil -i off /System/Volumes/Data
   sudo /bin/rm -rf /System/Volumes/Data/.Spotlight-V100
   sudo mdutil -i on /System/Volumes/Data
   ```
   これで `mds` が `.Spotlight-V100` を新規作成し、フルスキャンを開始する（今度はディレクトリ日時が当日に変わる）。

4. `scripts/watch-reindex.sh` で再構築を確認（数十分〜1時間）。

5. 落ち着いたら **SIP を戻す**（セキュリティ上ほぼ必須）
   - 再度リカバリーモード → ターミナル → `csrutil enable` → `reboot`

## メモ

- SIP無効のまま常用しない。再構築が始まったのを確認したら速やかに再有効化する。
- ここまでやっても短周期で破損が再発するなら、ディスク健全性（`diskutil verifyVolume /System/Volumes/Data`）やOSアップデートを疑う。カーネルパニック(`*.panic`)の有無も `DiagnosticReports` で確認する。
