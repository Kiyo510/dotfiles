# スキル・ベストプラクティス ルーブリック（バンドル・スナップショット）

出典: 公式ドキュメント [skills.md](https://code.claude.com/docs/en/skills.md) / [plugin-evals.md](https://code.claude.com/docs/en/plugin-evals.md)
取得日: 2026-09-17

このファイルは `/skill-review` のフォールバック基準。監査時はまず skills.md を WebFetch し、取得できたらそちら（最新）を典拠にする。取得失敗（404・オフライン等）時のみ、このスナップショットで判定する。どちらを使ったかはレポートに明記すること。

`確定` = 公式仕様と機械的に突き合わせられ、曖昧さのない指摘（許可フィールド表・文字数・行数・リンク実在など）。skill-review 自身が判定する。承認で一括適用してよい。
`助言` = 中身・設計の判断が入る指摘。項目ごとに Yes/No で承認を取る。

注意（v2.1.268 で実測確認）: `claude plugin validate` は**プラグインのマニフェスト（plugin.json）を検証するだけ**で、SKILL.md frontmatter の未知キーは検出しない。ベアな個人スキルには「マニフェスト無し」でエラーになる。よって frontmatter の確定判定を validate に依存させない。validate はマニフェストがある時の補助に留める。

---

## A. frontmatter（skills.md の許可フィールド表と突き合わせて判定 → 大半が確定）

| id | 観点 | 基準 | 確信度 | 修正の型 |
|----|------|------|--------|----------|
| fm-first-line | `---` がファイル先頭行か | 先頭が `---` でないと frontmatter 全体が本文扱いになり無効 | 確定 | 先頭に寄せる |
| fm-unknown-key | 未知キーがないか | skills.md の許可フィールド表に無いキー・typo（`allowed_tools` 等）を検出。※validate では拾えないので spec 突き合わせで判定 | 確定 | 正しいキー名へ |
| fm-desc-exists | `description` があるか | 省略すると本文先頭行が使われ、自動発動の判定精度が落ちる | 確定 | description を書く |
| fm-desc-cap | description の長さ | `description` + `when_to_use` 合算で **1,536文字** で切られる。超過分は listing に出ない | 確定 | 1,536字以内に圧縮 |
| fm-name-kebab | `name` / ディレクトリ名がケバブケースか | 小文字・ハイフン区切り。ディレクトリ名がコマンド名になる | 確定 | ケバブケース化 |
| fm-reserved | 予約名 `synced` を使っていないか | `synced`（大小問わず）は claude.ai 同期用に予約 | 確定 | 改名 |
| fm-bool | boolean 値の妥当性 | `true/false/yes/no/on/off/1/0` を受ける | 確定 | 正規化 |
| fm-side-effect | 副作用のあるタスク系スキルか | `git commit`・デプロイ等の破壊的操作は `disable-model-invocation: true` が推奨（手動制御）。ただし他スキル/CLAUDE.md から Claude に呼ばせたい場合は付けない | 助言 | 用途に応じ付与を提案 |
| fm-allowed-tools | `allowed-tools` の粒度 | 事前承認は必要最小に。副作用ツールを広く開けない。スクリプトは `${CLAUDE_SKILL_DIR}` 参照で無プロンプト化 | 助言 | 範囲を絞る |
| fm-claudeai-safe | claude.ai へ上げる予定か | `context/agent/hooks/paths/shell/arguments/argument-hint/model/effort/disable-model-invocation/user-invocable/background` は claude.ai/API で hard error。上げるなら外す | 助言 | 用途を確認し分離 |

## B. 本体サイズ・構成（確定＋助言）

| id | 観点 | 基準 | 確信度 | 修正の型 |
|----|------|------|--------|----------|
| body-500 | SKILL.md の行数 | **500行以下**。超過は参照ファイルへ退避 | 確定 | 分割 |
| body-concise | 簡潔さ | CLAUDE.md と同じ簡潔基準。冗長な説明・重複を削る | 助言 | 圧縮 |
| body-structure | 構成 | frontmatter → 標準指示（簡潔）→ 詳細は参照分割 | 助言 | 再構成 |

## C. progressive disclosure（助言中心）

| id | 観点 | 基準 | 確信度 | 修正の型 |
|----|------|------|--------|----------|
| pd-split | 詳細の分割 | API詳細・例・FAQ は `reference.md`・`examples.md` 等へ。SKILL.md は概要とナビに徹する | 助言 | 参照へ移動 |
| pd-depth | 階層の深さ | 参照は浅く（1〜2階層）。深いネストを避ける | 助言 | 平坦化 |
| pd-links | 参照リンクの健全性 | SKILL.md からのリンク先ファイルが実在し、パスが正しい | 確定 | リンク修正/ファイル追加 |

## D. スクリプト・リソース（確定＋助言）

| id | 観点 | 基準 | 確信度 | 修正の型 |
|----|------|------|--------|----------|
| sc-place | 配置 | 実行物は `scripts/` または `bin/`。ロードでなく実行される | 助言 | 移動 |
| sc-ref | 参照方法 | `${CLAUDE_SKILL_DIR}/scripts/...` で位置非依存に参照。ハードコードパスを避ける | 助言 | 変数参照へ |
| sc-exists | 参照物の実在 | 本文が触れるスクリプト/ファイルが実在する | 確定 | 追加/参照修正 |
| sc-secret | 秘密の混入 | APIキー・トークン・パスワード等をハードコードしていない | 確定 | 除去/環境変数化 |

## E. 時制依存・用語（確定＋助言）

| id | 観点 | 基準 | 確信度 | 修正の型 |
|----|------|------|--------|----------|
| ts-dated | 時制依存情報 | ハードコードの日付・バージョン・「現在の〜」「as of now」を置かない。`` !`cmd` `` 注入かリンクで最新取得 | 確定 | 注入/リンクへ置換 |
| ts-term | 用語一貫性 | プロジェクト/公式の用語に統一（Invoke/Load/Render/Frontmatter 等）。造語を避ける | 助言 | 統一 |

## F. description の発動品質（助言 / eval 領域）

| id | 観点 | 基準 | 確信度 | 修正の型 |
|----|------|------|--------|----------|
| desc-trigger | いつ使うかの明示 | 「何をする」＋「いつ使う（トリガー語・文脈・ファイル種）」を具体的に。良い例は用途を先頭に置く | 助言 | トリガー追記 |
| desc-distinct | 他スキルとの識別 | 曖昧な "helps with X" を避け、近縁スキルと衝突しない語にする | 助言 | 具体化 |
| desc-eval | 発動の実測 | 本当に意図通り発動するかは `claude plugin eval` でしか確かめられない。保証したい時のみ実行を提案 | 助言 | eval 提案 |

## G. 中身の妥当性（助言 / 主観）

| id | 観点 | 基準 | 確信度 | 修正の型 |
|----|------|------|--------|----------|
| sub-complete | 手順の網羅 | タスクに必要な手順が欠けていない | 助言 | 手順追加 |
| sub-consistent | 手順の無矛盾 | 前後の指示が矛盾しない。分岐条件が明確 | 助言 | 整合化 |
| sub-actionable | 実行可能性 | 曖昧でなく Claude が実行できる粒度 | 助言 | 具体化 |
| sub-safety | 危険操作の扱い | 破壊的・外部送信の操作に確認/ガードがある | 助言 | ガード追加 |

助言（F・G）は件数が膨らみやすい。**重大度上位に絞って提示し、残りは件数だけ添える**。

---

## 公式ツール（監査で使うコマンド）

### 静的検証（マニフェストがある時だけ・補助）
```
claude plugin validate <skill-dir> --strict --json
```
- **プラグイン/skills-dir のマニフェスト（plugin.json）を検証するだけ**（v2.1.268 実測）。SKILL.md frontmatter の未知キーは見ない。ベアな個人スキルには「マニフェスト無し」でエラー。
- 対象に `.claude-plugin/plugin.json` がある時のみ実行し、マニフェスト系の指摘を確定に畳み込む。無ければスキップ。
- `--strict` は警告もエラー化。exit 0 = pass。

### 動作検証（任意・提案のみ、自動実行しない）
```
claude plugin eval <skill-dir> --json results.json --runs 3 --ablation with-without
```
- `<skill-dir>/evals/**` の prompt.md + graders/*.md を実行し、プラグイン有無で採点。
- コスト・時間がかかる。evals/ が無ければ `claude plugin eval init` での雛形作成を提案する。
- description の発動品質（desc-trigger / desc-eval）を本気で保証したい時だけ。

---

## 上流ガード

対象ディレクトリ（シンボリックリンクなら実体）が次のいずれかなら、監査せず中止し、理由と「ローカル実体にコピーすれば監査できる」旨だけ返す。

- 実体が `.agents/skills/` 配下（Matt Pocock 等の上流管理）
- プラグイン配下（`plugins/` / `marketplaces/` / `<plugin>/skills/`）
- claude.ai 同期の `synced` 配下
