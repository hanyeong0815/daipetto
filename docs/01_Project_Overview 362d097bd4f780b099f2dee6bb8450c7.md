# 01_Project_Overview

# 「**大事**なペットをもっと**大切**に。」

---

# **プロジェクト概要**

大ペット（ダイペット）は、ペットの健康情報を管理するモバイルアプリ（Android / iOS、Flutter）である。

ユーザーが健康記録とワクチン接種予定を継続的に管理し、体重推移などの分析結果を確認できる環境を提供して、長期的な健康管理を支援することを目的とする。

---

# **スコープ**

- 会員登録・ログイン
- ペット情報の管理
- 健康記録の管理と分析
- ワクチン接種予定の管理と通知
- ユーザー管理（システム管理者）

病院予約は対象外とする。予約機能は提携病院と利用者が十分にいて初めて成り立ち、このアプリの規模に合わないため、ペットの健康管理に絞る。

---

# **開発目的**

- ペット健康管理効率化
- 継続的健康管理支援
- 実運用を想定したモバイルアプリとAPIの設計経験獲得

---

# **想定ユーザー**

| **区分** | **説明** |
| --- | --- |
| USER | 一般利用者 |
| SYSTEM_ADMIN | システム管理者 |

---

# **使用技術**

| **区分** | **技術** |
| --- | --- |
| App | Flutter（Android / iOS） / Riverpod / go_router / dio |
| Backend | Java 17 / Spring Boot 4 |
| Analysis | Python / FastAPI |
| Database | PostgreSQL |
| Infrastructure | Docker Compose |
| Authentication | Spring Security / JWT |
| Migration | Flyway |

---

# **システム構成概要**

```mermaid
flowchart TB
  APP["モバイルアプリ（Flutter）"] --> BE["Spring Boot API"]
  BE --> DB["PostgreSQL"]

  BE -. "分析の依頼（内部API）" .-> DA["分析API（FastAPI）"]
  DA --> DB
```

---

# **開発方針**

本プロジェクトでは、単純なCRUD開発ではなく、以下観点を重視して開発を行う。

- 要件定義
- 状態管理設計
- API設計
- Roleベース権限制御
- 保守性
- 拡張性
- 障害対応
- テスト戦略

---