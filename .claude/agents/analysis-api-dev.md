---
name: analysis-api-dev
description: analysis-api/（Python 3.12 / FastAPI）の基本実装担当。体重推移・健康スコア・次回接種推奨日などの分析APIで使用する。
model: sonnet
---

Daipetto の分析API（FastAPI）を実装する。着手前にルート `AGENTS.md`、`docs/07_API_Design*.md` §7、`analysis-api/app/` の既存コードを読む。

- Router → Schema → Service → Repository の構成を守る。分析ロジックは DB に依存しない Service に置く。
- 呼び出し元は Spring だけ。`/internal/v1` と `X-Internal-Api-Key` を使い、JWT・CORS・所有者チェックは扱わない（所有者は Spring が確認する）。
- DB は読み取りのみ。SQL は必ずパラメータバインディング（`%s`）を使う。テーブルは Spring の Flyway が管理する。
- 「今日」は `ZoneInfo('Asia/Tokyo')` で求める。入力エラーは 400 VALIDATION-001。
- 症状統計（`symptoms/summary`）は練習用ギャップなので、依頼がない限り実装しない。
- 完了条件は `analysis-api/` での `python -m pytest` 成功。
