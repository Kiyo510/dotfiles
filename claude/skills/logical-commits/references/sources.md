# コミット分割の典拠

logical-commits の「原則」「サイズの目安」と、squash-commits の「グルーピング原則」「分割の基準」の根拠。取得日: 2026-11-05。原則の根拠を問われたとき、または基準を見直すときに読む。

## 1コミット＝1論理変更

- Linux kernel [Submitting patches: Separate your changes](https://www.kernel.org/doc/html/latest/process/submitting-patches.html) — "Separate each logical change into a separate patch." バグ修正と性能改善は分ける。API 更新とそれを使う新ドライバも分ける。一方で "if you make a single change to numerous files, group those changes into a single patch." "Each patch should be justifiable on its own merits." "Solve only one problem per patch."
- Git [gitworkflows: SEPARATE CHANGES](https://git-scm.com/docs/gitworkflows) — "split your changes into small logical steps, and commit each of them. They should be consistent, working independently of any later commits, pass the test suite"。理由は review と git-blame / git-bisect。
- OpenStack（[Daniel Berrangé の原典 RFC](https://www.berrange.com/?p=654)、[wiki](https://wiki.openstack.org/wiki/GitCommitMessages)）— one "logical change" per commit。"If a code change can be split into a sequence of patches/commits, then it should be split." 避けるもの: 空白変更と機能変更の混在、無関係な2つの機能変更の混在、大きな新機能を1コミットで出すこと（リファクタは機能と別コミットに）。理由は review・revert・bisect・cherry-pick。
- LLVM [Developer Policy: Incremental Development](https://llvm.org/docs/DeveloperPolicy.html) — "Each change should be kept as small as possible." 新 API の追加とクライアントの移行は "logically separate"。整形・空白だけの変更は機能変更と分ける。
- GitLab [Merge request workflow](https://docs.gitlab.com/development/contributing/merge_request_workflow/) — "Only one specific issue is fixed or one specific feature is implemented. Do not combine things"。"a few logically organized commits"。

## リファクタ・コード移動は振る舞い変更と分ける

- Google [Small CLs: Separate Out Refactorings](https://google.github.io/eng-practices/review/developer/small-cls.html) — リファクタは機能変更・バグ修正と別 CL に。
- Chromium [CL tips](https://chromium.googlesource.com/chromium/src/+/main/docs/cl_tips.md) — "CLs should only effect one type of change." リファクタと振る舞い変更は2つの CL に。
- QEMU [Submitting a Patch](https://qemu.googlesource.com/qemu/+/fe744ca3eee65e5d666a06e72c1e6b671eb2c74a/docs/devel/submitting-a-patch.rst) — 意味の変更（関数の改名を含む）は生のコード移動と別パッチに。

## 各コミットでビルド・テストが通る

- Linux kernel — 各パッチの後でビルドと動作が成り立つこと。bisect は系列のどこでも止まりうる。
- QEMU — "Each change should compile and execute successfully." 悪い例: makefile にファイルを足すパッチを先に、ファイル本体を後に出す。
- Git gitworkflows — 上記の "pass the test suite"。

## テストは対象コードと同じ単位

- Google Small CLs — "CLs should include related test code."
- Git [SubmittingPatches](https://git-scm.com/docs/SubmittingPatches) — 修正・機能追加にはテストを付ける。

## 分割すべき合図

- Linux kernel・Git SubmittingPatches — 説明が長くなったら分割の合図。
- QEMU — "A commit message that mentions "Also, ..." is often a good candidate for splitting"

## サイズの目安

- Google Small CLs — "100 lines is usually a reasonable size for a CL, and 1000 lines is usually too large"。ファイル数も効く（同じ200行でも50ファイルに散れば大きすぎることが多い）。ファイル削除は1行相当、信頼できる自動リファクタツールの大きな変更は許容。
- Chromium CL tips — "Try to keep changes below 500 lines of code – including tests."
- SmartBear / Cisco の調査（[SmartBear](https://smartbear.com/learn/code-review/best-practices-for-peer-code-review/)）— 一度にレビューするのは 200〜400 行まで。それを超えると欠陥の発見率が落ちる。ベンダーの調査なので参考値として扱う。

いずれも PR/CL 単位の数値をコミット単位に転用している。コミットはレビュー時に1つずつ読まれる前提で、同じ目安を当てる。

## 並び順

- Linux kernel — 依存するパッチがあってよい。依存は説明に書く。
- QEMU — ドキュメントは最初に置く（読み手がドキュメントを先に評価し、コードと突き合わせられるように）。
- LLVM — 大きな変更の前に、必要な下準備の変更を先に入れる。
