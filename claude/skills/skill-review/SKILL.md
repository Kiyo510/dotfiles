---
name: skill-review
description: Audit an existing Claude Code skill for conformance to the official SKILL.md best practices (frontmatter, 500-line body, progressive disclosure, naming, description quality, no time-sensitive info) and for the soundness of its instructions, then propose fixes and apply the approved ones. Checks the skill against the current official skills docs fetched live as the rubric, plus any plugin manifest via `claude plugin validate`. Use when the user wants to review, audit, lint, or improve a skill they wrote, asks whether a skill follows best practices, or right after creating or editing a skill. Not for writing a new skill from scratch (use write-a-skill) and not for reviewing product code diffs (use code-review).
argument-hint: "[skill-name-or-path]"
allowed-tools: Read Grep Glob Edit Write WebFetch Bash(claude plugin validate:*)
---

# skill-review

既存スキルを公式ベストプラクティスに照らして監査し、修正提案 → 承認 → 適用まで行う。`/code-review` の兄弟。新規作成は `write-a-skill` の担当、こちらは全生成物の下流レビュー層。

指摘は2層で出す。**確定**（公式仕様・validate 裏付けの機械的検査）と**助言**（中身・設計の判断）。詳細な判定基準・出典・修正の型は [references/best-practices.md](references/best-practices.md) を参照。

## 手順

### 1. 対象を解決する

引数 `$ARGUMENTS` を次で解釈する。

- パス（`/` を含む・実在ディレクトリ）→ そのまま対象
- 名前のみ → `~/.claude/skills/<name>/` と、カレントの `.claude/skills/<name>/` の両方を探す。両方あれば両方を提示してどちらか確認
- 空 → このセッションで直近に作成/編集したスキルを推定。確信が持てなければ候補を挙げて確認

対象は `SKILL.md` を含むディレクトリ全体（参照ファイル・`scripts/`・`bin/`・命名・階層）。

### 2. 上流ガード（該当したら即中止）

対象がシンボリックリンクなら実体を解決する（`readlink -f` 相当）。実体が次のいずれかなら**監査せず中止**する。指摘は列挙しない。

- `.agents/skills/` 配下（上流管理）
- プラグイン配下（`plugins/` / `marketplaces/` / `<plugin>/skills/`）
- `synced/`（claude.ai 同期）

中止時は「どこで上流と判定したか」と「ローカル実体にコピーすれば監査できる」ことだけを一言で返す。

### 3. 基準を用意する（毎回フェッチ）

`skills.md` を WebFetch し、frontmatter 要件・行数・progressive disclosure・命名・時制依存・description 品質のルールを抽出する。

- URL: `https://code.claude.com/docs/en/skills.md`
- 取得成功 → それを典拠にする（最新）
- 取得失敗（404・オフライン等）→ [references/best-practices.md](references/best-practices.md) のスナップショットにフォールバック
- eval を提案する場合のみ `https://code.claude.com/docs/en/plugin-evals.md` も取得

レポート冒頭に **参照した出典（URL またはフォールバック）＋取得日＋どのルール集を使ったか** を記録する。毎回フェッチでも、その回の判定基準が後から追える状態にする。

### 4. 静的検証（マニフェストがある時だけの補助）

`claude plugin validate` は**プラグイン/skills-dir のマニフェスト（`.claude-plugin/plugin.json`）を検証するだけ**で、SKILL.md frontmatter の未知キーまでは見ない（v2.1.268 で実測確認）。ベアな個人スキルには「マニフェスト無し」でエラーになる。

- 対象に `.claude-plugin/plugin.json` がある、またはプラグイン配下 → `claude plugin validate <skill-dir> --strict --json` を実行し、マニフェスト系の指摘を確定に畳み込む
- 無ければスキップ（frontmatter・行数・リンク等の確定判定は次の手順5で skill-review 自身が spec と突き合わせて行う）

### 5. 監査する

[references/best-practices.md](references/best-practices.md) の観点（A〜G）で対象を通す。

- **確定**（A の大半・B の行数・C のリンク健全性・D の実在/秘密・E の時制依存）: 公式仕様と機械的に突き合わせられ、曖昧さのない検査。skills.md の許可フィールド表・1,536字上限・500行・リンク先の実在などを skill-review 自身が判定する
- **助言**（C/D の設計・E の用語・F の description 発動品質・G の中身の妥当性）: 判断が入る

助言（特に F・G）は膨らみやすい。**重大度上位に絞って提示し、残りは件数だけ添える**。

### 6. 提示する（2層・重大度順）

**確定**: `現状 → あるべき姿 → 修正 diff` を重大度順に並べる。承認で**一括適用**してよい。

**助言**: 各指摘に `根拠（出典）` を付け、**項目ごとに Yes/No** を取る。まとめて適用しない。

出力先は既定でチャット内インライン。指摘が多い・対象が大きい・明示指定のいずれかなら `<name>-skill-review.md`（スコア・確定・助言・出典）を書き出してから承認に進む。

### 7. 適用する

承認された確定を一括、承認された助言を個別に Edit/Write で適用する。上流でない実体ファイルにのみ書き込む。

### 8. 再検証（green 確認）

手順3で使った基準で該当項目を再チェックする（同一セッションのフェッチ結果を再利用）。マニフェストがあり手順4で validate を回したなら再実行する。残課題があれば列挙し、無ければ green を報告する。

### 9. eval の案内（任意・自動実行しない）

- `<skill-dir>/evals/` が有る → 実行コマンドを提示（`claude plugin eval <skill-dir> --json results.json`）
- 無い → 「description の発動品質まで実測で保証したいなら」と前置きし、`claude plugin eval init` での雛形作成を提案。自分では走らせない

## やらないこと

- 新規スキルの作成（→ `write-a-skill`）
- 製品コードの diff レビュー（→ `code-review`）
- 上流管理・プラグイン・synced スキルの書き換え
- eval の自動実行（コスト・時間のため提案に留める）
