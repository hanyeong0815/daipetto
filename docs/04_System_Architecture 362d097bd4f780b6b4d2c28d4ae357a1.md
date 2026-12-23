# 04_System_Architecture

# **システムアーキテクチャ設計書**

## **ドキュメント情報**

| **項目** | **内容** |
| --- | --- |
| Project | 大ペット（だいペット） |
| Document | System Architecture |
| Author | Koh Hanyeong |
| Status | Draft |
| Updated | 2026-12-23 |

---

# **1. アーキテクチャ概要**

「大ペット」は、モバイルアプリ（Flutter）、Core API、Analysis API、Databaseを分離した構成を採用する。

認証・権限制御などのトランザクション整合性が重要な機能はSpring Bootで管理し、健康記録分析・統計・将来的なAI分析などのデータ処理系機能はPythonの分析API（FastAPI）で管理する。

これにより、以下を実現する。

- 責務分離
- 保守性向上
- 拡張性向上
- API独立性確保
- 分析機能追加容易化

---

# **2. システム全体構成**

```mermaid
graph TB

	APP["Mobile App（Android / iOS）<br>Flutter / Dart"]

	SPRING["Spring Boot Core API<br>Java 17 / Spring Boot 4"]

	ANALYSIS["Analysis API<br>Python / FastAPI"]

	DB["PostgreSQL"]

	APP --> SPRING

	SPRING -->|内部API| ANALYSIS

	SPRING --> DB

	ANALYSIS --> DB
```

---

# **3. システム構成要素**

| **区分** | **技術** | **主な責務** |
| --- | --- | --- |
| Mobile App | Flutter / Dart（Android / iOS） | UI表示、入力制御、API通信、認証セッション管理 |
| Core API | Java 17 / Spring Boot 4 | 認証、権限制御、業務ロジック |
| Analysis API | Python / FastAPI | 健康分析、統計処理（Spring からのみ呼ばれる内部API） |
| Database | PostgreSQL | データ永続化 |
| Infrastructure | Docker Compose | ローカル環境構築 |
| Migration | Flyway | DBバージョン管理 |

---

# **4. Frontend構成**

クライアントは Android / iOS 向けの Flutter アプリ（`app/`）とする。

## **使用技術**

| **項目** | **技術** |
| --- | --- |
| Framework | Flutter |
| Language | Dart |
| 状態管理 | Riverpod |
| 画面遷移 | go_router |
| HTTP通信 | dio |
| Token保存 | flutter_secure_storage |

コード生成は使わない。

---

## **主な責務**

- ログイン・会員登録画面
- ホーム画面
- ペット管理画面
- 健康記録・ワクチン接種予定画面
- 分析画面（体重推移・健康スコア・次回接種推奨日）
- 通知画面
- ユーザー管理画面（システム管理者）

---

## **ディレクトリ構成**

| **パス** | **内容** |
| --- | --- |
| `app/lib/core` | 全機能で使う共通部品（config、theme、APIクライアント、認証セッション、router、日付ユーティリティ） |
| `app/lib/features/<feature>` | 機能ごとの画面・状態・API呼び出し |

---

## **Frontend構成方針**

- 機能（feature）単位で分割し、共通部品は `core` に置く
- API呼び出しと画面を分離する
- 状態は Riverpod で管理し、認証状態に応じた画面の出し分けは router で行う
- 「今日」は端末のタイムゾーンに依存せず JST で計算する

---

## **採用理由**

| **理由** | **内容** |
| --- | --- |
| アプリとしての一貫性 | 画面設計はモバイルアプリの形であり、実体もモバイルアプリにする |
| 1つのコードベース | Android と iOS を同じコードで作れる |
| 端末機能 | Keychain / Keystore を使う保存領域を利用できる |

Flutter を選んだ理由（2026-12-23、React + Capacitor から変更）: それまでのクライアントは画面がモバイルアプリの形なのに中身は Web アプリで、Capacitor で包んで配布する構成という矛盾があった。Flutter は Android・iOS のアプリを直接作れ、ブラウザ向けの CORS や Web の保存領域を前提にしなくてよい。代償として、TypeScript の画面実装は Dart で作り直しになり、ブラウザから使える Web 版は提供しない。iOS のビルドと動作確認には Mac が必要。API は変わらないため、Spring と分析APIの構成はそのまま使う。

---

# **5. Backend構成**

# **5-1. Spring Boot Core API**

## **使用技術**

| **項目** | **技術** |
| --- | --- |
| Language | Java 17 |
| Framework | Spring Boot 4 |
| Security | Spring Security |
| ORM | JPA |
| Migration | Flyway |

---

## **主な責務**

- JWT認証
- Roleベース認可
- 会員管理
- ペット管理
- 健康記録管理
- ワクチン接種予定管理
- 通知管理
- トランザクション管理

---

## **採用理由**

| **理由** | **内容** |
| --- | --- |
| 型安全性 | Javaによる安全な実装 |
| Security | Spring Security活用 |
| Transaction | トランザクション制御容易 |
| ORM | JPAによるDB管理 |

---

# **5-2. Analysis API（FastAPI）**

## **使用技術**

| **項目** | **技術** |
| --- | --- |
| Language | Python |
| Framework | FastAPI |

---

## **主な責務**

- 健康記録分析
- 統計データ生成
- 体重推移分析
- 症状傾向分析
- 将来的AI分析

---

## **採用理由**

| **理由** | **内容** |
| --- | --- |
| 分析処理 | Pythonとの親和性 |
| 拡張性 | AI機能追加容易 |
| API分離 | Core API負荷分散 |

FastAPI を選んだ理由（2026-10-25、Django REST Framework から変更）: 分析APIは Spring の裏で動く読み取り専用・JSONのみの内部APIで、Django の管理画面・認証・セッション・マイグレーションを使わない。FastAPI は型ヒント（Pydantic）で入力チェックと応答の型を定義でき、API文書（OpenAPI）を自動生成できるため、Spring との連携仕様を明確にしやすい。Python のため、将来の AI 分析ライブラリもそのまま使える。

---

# **6. Database構成**

## **使用技術**

| **項目** | **技術** |
| --- | --- |
| RDBMS | PostgreSQL |

---

## **管理対象**

- ユーザー情報
- ペット情報
- 健康記録
- ワクチン接種予定
- 通知情報

---

## **DB設計方針**

- 正規化を基本とする
- FK制約を利用
- 論理削除対応
- created_at / updated_at管理
- FlywayによるMigration管理

---

# **7. Docker Compose構成**

## **構成サービス**

| **Service** | **Port** |
| --- | --- |
| spring-api | 8080 |
| analysis-api | 8000 |
| postgres | 5432 |

---

## **Docker Compose構成図**

```mermaid
graph TB

	S["spring-api"]

	D["analysis-api"]

	P["postgres"]

	S --> D

	S --> P

	D --> P
```

---

Flutter アプリは Docker Compose に含めず、エミュレーターまたは実機で実行する。

---

## **採用理由**

- 開発環境統一
- ローカル構築簡略化
- Container単位管理
- Service分離

---

# **8. API通信構成**

## **通信方式**

| **通信元** | **通信先** | **方式** |
| --- | --- | --- |
| Mobile App | Spring API | REST API / JSON |
| Spring API | Analysis API | 内部REST API / JSON（`X-Internal-Api-Key`、07 §7-5） |
| Spring API | PostgreSQL | JDBC |
| Analysis API | PostgreSQL | SQL（psycopg、読み取りのみ） |

アプリは Spring API だけを呼ぶ。分析APIも Spring が認証・所有者チェックを行ってから分析API（FastAPI）の内部API（`/internal/v1`）へ中継する（2026-10-25 決定。認証・権限制御を Spring に一本化し、アプリの接続先を1つに保つため）。

---

## **API Versioning**

```
/api/v1/
```

形式を採用する。

---

## **API例**

```
/api/v1/auth/login
/api/v1/pets
/api/v1/vaccinations/{vaccinationId}/complete
/api/v1/health-records
/api/v1/analysis/pets/{petId}/weight
```

---

# **9. 認証アーキテクチャ**

## **認証方式**

JWTベースStateless認証を採用する。

---

## **認証フロー**

```mermaid
sequenceDiagram

	actor User

	participant App

	participant SpringAPI

	User->>App: ログイン情報入力

	App->>SpringAPI: Login Request

	SpringAPI->>SpringAPI: 認証処理

	SpringAPI->>App: Access Token / Refresh Token発行

	App->>SpringAPI: JWT付きAPI Request

	SpringAPI->>App: API Response
```

---

## **Token情報**

| **Token** | **用途** |
| --- | --- |
| Access Token | API認証 |
| Refresh Token | Token再発行 |

---

# **10. 認可アーキテクチャ**

## **Role一覧**

| **Role** | **説明** |
| --- | --- |
| USER | 一般利用者 |
| SYSTEM_ADMIN | システム管理者 |

---

## **Role制御例**

| **API** | **USER** | **SYSTEM_ADMIN** |
| --- | --- | --- |
| ペット登録 | ○ | ○ |
| ユーザー管理 | × | ○ |

---

# **11. Spring Boot Layer構成**

## **Layer構成**

認証・状態遷移などのトランザクション整合性が重要な業務ロジックに対し、Domain ModelとJPA Entityを分離したHexagonal-likeアーキテクチャを採用する。

```mermaid
flowchart TB

	C["Controller"]
	UI["UseCase Interface"]
	US["UseCase Service"]
	D["Domain Model"]
	P["Repository Port"]
	A["Persistence Adapter"]
	M["MapStruct Mapper"]
	E["JPA Entity"]
	J["JpaRepository"]
	DB["PostgreSQL"]

	C --> UI
	UI --> US
	US --> D
	US --> P
	P --> A
	A --> M
	M --> E
	A --> J
	J --> DB
```

---

## **各Layer責務**

| **Layer** | **責務** |
| --- | --- |
| Controller | HTTP Request / Response制御 |
| UseCase Interface | Application-levelビジネス契約 |
| UseCase Service | ビジネスフロー実装 |
| Domain Model | ビジネスルール・状態遷移・ドメインバリデーション |
| Repository Port | 永続化インターフェース（Domain層に属する） |
| Persistence Adapter | Repository Port実装（JPA利用） |
| MapStruct Mapper | Domain ↔ JPA Entity 変換 |
| JPA Entity | DBテーブルマッピング専用 |
| JpaRepository | Spring Data JPA DBアクセス |
| GlobalExceptionHandler | Exception → ApiResponse 変換 |

---

## **採用理由**

| **理由** | **内容** |
| --- | --- |
| Domain保護 | JPA依存をDomainに持ち込まない |
| テスト容易性 | UseCase単位でMock可能 |
| 状態遷移保護 | Domainが状態変更ルールを持つ |
| 責務明確化 | 各Layerの責務が単一 |

---

# **12. Analysis API Layer構成**

## **Layer構成**

```mermaid
flowchart TB

	R["Router"]

	S["Schema"]

	B["Service"]

	P["Repository"]

	R --> S --> B --> P
```

---

## **各Layer責務**

| **Layer** | **責務** |
| --- | --- |
| Router | API Entry Point（FastAPI の APIRouter） |
| Schema | Query Parameter・Response の型と入力チェック（Pydantic） |
| Service | 分析処理・統計ロジック（DBに依存しない関数にしてテストする） |
| Repository | SQLで記録を読み取る（psycopg、読み取りのみ。テーブルの正は Spring の Flyway） |

---

# **13. Notificationアーキテクチャ**

## **通知種類**

| **通知** | **内容** |
| --- | --- |
| ワクチン通知 | 接種予定通知 |

---

## **通知生成フロー**

```mermaid
flowchart TB

	A["イベント発生"]

	B["通知生成"]

	C["通知保存"]

	D["通知一覧表示"]

	A --> B --> C --> D
```

---

# **14. Scheduler構成**

## **Scheduler一覧**

| **Scheduler** | **実行時間** |
| --- | --- |
| ワクチン通知 | 毎日 09:00 JST |

---

## **Schedulerフロー**

```mermaid
flowchart TB

	A["Scheduler起動"]

	B["対象データ検索"]

	C["通知対象抽出"]

	D["通知生成"]

	E["通知保存"]

	A --> B --> C --> D --> E
```

---

# **15. ログ管理方針**

## **ログレベル**

| **Level** | **用途** |
| --- | --- |
| INFO | 通常処理 |
| WARN | 異常可能性 |
| ERROR | 例外発生 |

---

## **出力対象**

- 業務エラー（認証失敗を含む）
- Exception
- Scheduler
- API Error

---

# **16. 例外処理方針**

## **共通例外処理**

Spring BootではGlobal Exception Handlerを利用する。

---

## **Error Response形式**

```json
{
  "success": false,
  "data": null,
  "code": "VACCINATION-003",
  "message": "この状態ではワクチン接種予定を変更できません。"
}
```

---

# **17. セキュリティ方針**

## **セキュリティ対策**

| **項目** | **内容** |
| --- | --- |
| Password | BCrypt暗号化 |
| Authentication | JWT |
| Authorization | Roleベース制御 |
| API保護 | 認証必須 |
| Token保存（アプリ） | Keychain / Keystore を使う保存領域（`09_Security_Design` §3-2） |

---

# **18. アーキテクチャ上考慮事項**

## **責務分離**

認証・業務系と分析系を分離することで保守性を向上する。

---

## **拡張性**

将来的に以下を追加可能な構成とする。

- Redis
- Elasticsearch
- AI分析
- Push通知
- Kubernetes
- CD（自動デプロイ）

---

## **保守性**

- DTO分離
- Layer構成統一
- Migration管理
- API Versioning

---

# **19. 将来構成イメージ**

```mermaid
graph TB

	APP["Mobile App"]

	GATEWAY["API Gateway"]

	SPRING["Spring API"]

	ANALYSIS["Analysis API"]

	REDIS["Redis"]

	ES["Elasticsearch"]

	DB["PostgreSQL"]

	APP --> GATEWAY

	GATEWAY --> SPRING

	GATEWAY --> ANALYSIS

	SPRING --> DB

	ANALYSIS --> DB

	SPRING --> REDIS

	ANALYSIS --> ES
```

---