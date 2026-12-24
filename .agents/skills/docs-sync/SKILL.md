---
name: docs-sync
description: Daipetto の実装変更後に TODO.md・docs/・ルート AGENTS.md を同期更新する手順。API/DB/状態遷移/ErrorCode/環境の変更を文書に反映するとき、または「文書を更新して」「docs を同期して」と依頼されたときに使用する。
---

# docs-sync — 実装変更の文書同期手順

## いつ使うか

以下のいずれかを変更した直後（変更管理ルール — ルート AGENTS.md §11 参照）:
アーキテクチャ決定 / ERD・テーブル・カラム / API endpoint・Request・Response /
ErrorCode / Role・Status値 / 状態遷移 / JWT・Refresh Token挙動 / Docker構成 / バージョン

## 手順

### Step 1 — 変更内容の棚卸し

今回のコード変更を列挙し、変更管理対象に該当するものを特定する。
文書ではなく**実コード**（Entity / Controller / ErrorCode enum / migration）を根拠にすること。

### Step 2 — TODO.md 更新

- 完了項目を `[x]` にし、必要なら実装メモ（実ファイル名・migration 番号）を添える
- **「あえて未実装のまま残した項目（練習用）」は完了扱いにしない**（ユーザーが自分で実装する項目）
- 新たに練習用ギャップを作った場合はこのセクションに追記する
- 冒頭の「最終更新」日付を更新する

### Step 3 — docs/ 更新

実ファイル名にはハッシュが付くため `docs/07_API_Design*.md` 形式で Glob 検索する。

| 変更 | 更新文書 |
|---|---|
| テーブル / カラム / Index | `docs/06_ERD*.md` |
| API / ErrorCode | `docs/07_API_Design*.md` |
| Status / 状態遷移 | `docs/08_State_Design*.md` |
| JWT / CORS / 認可 | `docs/09_Security_Design*.md` |
| バージョン / Docker | `docs/10_Development_Environment*.md` |
| テストシナリオ | `docs/11_Test_Strategy*.md` |
| 解決した障害 | `docs/12_Trouble_Shooting*.md` |
| アーキテクチャ | `docs/04_System_Architecture*.md` |

各文書の「ドキュメント情報」テーブルの Updated を今日の日付にする。
未実装機能を文書に載せる場合は見出しに「（未実装）」を付ける（例: 07 の 7-3）。

### Step 4 — ルート AGENTS.md 更新

該当セクションのみ最小限に更新する（英語で記述）:
- §5 ErrorCode（コード追加時）
- §7 Flyway（migration の規則が変わったとき）
- §6 Enum・状態遷移（変更時）
- §10 Status（進行中の作業・練習用ギャップだけ。履歴は書かない）
- 冒頭の "Last updated" 日付

### Step 5 — 完了報告

更新したファイルと変更点を一覧で報告する。
実装と文書の食い違いを見つけたら、修正せずリストアップして報告する。

