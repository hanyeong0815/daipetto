# 10_Development_Environment

# **開発環境設計書**

## **ドキュメント情報**

| **項目** | **内容** |
| --- | --- |
| Project | 大ペット（だいペット） |
| Document | Development Environment |
| Author | Koh Hanyeong |
| Status | Draft |
| Updated | 2026-12-23 |

---

# **1. 開発環境概要**

本ドキュメントでは、「大ペット」における開発環境、ローカル実行環境、Docker構成、使用ツール、開発ルールを定義する。

本システムでは以下構成を採用する。

- Client: Flutter（Android・iOS のモバイルアプリ）
- Backend: Spring Boot / FastAPI（分析API）
- Database: PostgreSQL
- Infrastructure: Docker Compose

本プロジェクトは、実務で利用実績が多い安定バージョン（LTS・Long Term Support）を中心に選定する。

---

# **2. システム構成**

```mermaid
flowchart TB

	A["Flutter App（Android・iOS）"]

	B["Spring Boot API"]

	C["Analysis API（FastAPI）"]

	D["PostgreSQL"]

	E["Docker Compose"]

	A --> B

	B --> D

	B --> C

	C --> D

	E --> B

	E --> C

	E --> D
```

---

# **3. 開発環境一覧**

| **区分** | **技術** | **Version** |
| --- | --- | --- |
| Client Framework | Flutter | 3.47.4 |
| Client Language | Dart | 3.13.3 |
| Script Runtime | Node.js（`scripts/osv-scan.mjs` 用） | 24 |
| Backend Language | Java | 17 |
| Backend Framework | Spring Boot | 4.2.1 |
| Security | Spring Security | 7.2.1 |
| Web Server | Tomcat（組み込み） | 11.0.30 |
| ORM | Spring Data JPA | Included |
| Migration | Flyway | 12.11.x |
| Backend Language | Python | 3.12.15（Docker）／ローカルは uv の 3.12.x |
| Python Framework | FastAPI | 0.162.0 |
| ASGI Server | uvicorn | 0.54.0 |
| DB Driver（Python） | psycopg | 3.3.6 |
| Database | PostgreSQL | 16.15 |
| Timezone | JST（Asia/Tokyo） | Spring: `SpringApiApplication.main`でJVM既定を設定 / DB: compose `TZ` |
| Infrastructure | Docker Compose | v2 |
| API | REST API | JSON |
| Documentation | Notion | Latest |
| UI Design | Google Stitch | Latest |

---

# **4. Frontend環境**

# **4-1. 技術構成**

| **項目** | **バージョン** | **用途** |
| --- | --- | --- |
| Flutter | 3.47.4（stable） | UIフレームワーク |
| Dart | 3.13.3（`pubspec.yaml` は `^3.13.3`） | 言語 |
| flutter_riverpod | 3.5.0 | 状態管理 |
| go_router | 17.5.0（`^17.0.0`） | ルーティング |
| dio | 5.11.1 | HTTP通信（JWT自動付与・再発行） |
| flutter_secure_storage | 11.2.0 | Refresh Token の保存 |
| flutter_localizations | SDK同梱 | 日本語・韓国語のUI部品 |
| intl | 0.20.3 | 翻訳ファイル（`app/lib/l10n/`）から生成したコードが使用 |
| flutter_lints | 6.0.0 | 静的解析 |

バージョンは `app/pubspec.lock` の値。

go_router は 17 系に固定する。18 系は別パッケージの material_ui が必要で、追加しないと各プラットフォームの画面遷移アニメーションが失われる。

---

# **4-2. Android**

| **項目** | **値** |
| --- | --- |
| applicationId | `com.daipetto.app` |
| compileSdk / targetSdk | 36（Flutter の既定値） |
| minSdk | 24（Flutter の既定値） |
| NDK | 28.2.13676358（Flutter の既定値） |
| Android Gradle Plugin | 9.1.0 |
| Kotlin | 2.4.0 |
| Gradle | 9.3.1 |
| Java（コンパイル対象） | 17 |

Android SDK は Android Studio で導入する。平文HTTPは debug ビルドだけ許可する（`app/android/app/src/debug/AndroidManifest.xml`）。リリースの署名は `app/android/key.properties`（コミットしない）の鍵を使い、無ければ debug 鍵で署名する。鍵はまだ作っていない（`app/README.md`）。

---

# **4-3. iOS**

ビルドには Xcode を入れた Mac が必要。最小対応バージョンは iOS 15.0。シミュレーターは Mac 自身の `http://localhost:8080` に接続する。iOS のビルドと動作確認はまだ実施していない。手順は `app/README.md`。

---

# **4-4. APIの接続先**

`--dart-define=API_BASE_URL=...` で指定する（§9-1）。指定が無い debug ビルドの接続先は、Android が `http://10.0.2.2:8080`（エミュレーターからホストPCへ接続するアドレス）、それ以外が `http://localhost:8080`。

---

# **4-5. Frontend Directory構成**

```
app/
├── lib/
│   ├── main.dart / app.dart
│   ├── core/          # api / config / date / router / session / theme / widgets
│   └── features/      # admin / analysis / auth / health / home /
│                      # notifications / pets / vaccinations
├── test/              # ウィジェット・単体テスト
├── android/ ios/      # プラットフォーム別プロジェクト
├── pubspec.yaml
└── pubspec.lock
```

---

# **4-6. Node.js**

Node.js は依存ライブラリの脆弱性確認（`node scripts/osv-scan.mjs`）に使う。アプリのビルドには不要。

---

# **5. Spring Boot環境**

# **5-1. 技術構成**

| **項目** | **内容** |
| --- | --- |
| Language | Java 17 |
| Framework | Spring Boot 4.2.1 |
| Security | Spring Security |
| ORM | Spring Data JPA |
| Build Tool | Gradle |
| Migration | Flyway |

---

# **5-2. Java Version**

```
Java 17
```

---

# **5-3. Spring Boot Version**

```
Spring Boot 4.2.1
```

---

# **5-4. Gradle Version**

```
Gradle 8.14.4
```

---

# **5-5. Backend Port**

| **用途** | **Port** |
| --- | --- |
| Spring Boot API | 8080 |

---

# **5-6. Backend Directory構成**

Domain と JPA Entity を分離した Hexagonal-like 構造（詳細は `04_System_Architecture` §11 参照）。

```
spring-api/
├── src/main/java/koh/portfolio/springapi/
│   ├── common/          # exception (ErrorCode/CustomException/Preconditions/GlobalExceptionHandler),
│   │                    # response (ApiResponse), time (ServerTime)
│   ├── domain/{X}/      # model / exception / port（JPA非依存）
│   ├── application/{X}/ # dto / usecase (interface) / service (実装体)
│   ├── infrastructure/  # mapper (MapStruct), persistence/{X} (Entity/JpaRepository/Adapter),
│   │                    # security (jwt / handler), scheduler, client/analysis（分析APIの呼び出し）
│   └── presentation/{X}/ # Controller
├── src/main/resources/
│   ├── db/migration/    # Flyway V1〜V19（§10-2）
│   └── application*.yml # local / docker プロファイル
└── build.gradle
```

---

# **5-7. Layer構成**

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

	C --> UI --> US --> D
	US --> P --> A
	A --> M --> E
	A --> J --> DB
```

---

# **5-8. Spring Boot依存関係**

| **Dependency** | **用途** |
| --- | --- |
| spring-boot-starter-webmvc | REST API |
| spring-boot-starter-restclient | 分析APIの呼び出し（`RestClient`） |
| spring-boot-starter-security | 認証・認可 |
| spring-boot-starter-validation | Validation |
| spring-boot-starter-data-jpa | ORM |
| spring-boot-starter-flyway / flyway-database-postgresql | Migration |
| postgresql | PostgreSQL Driver |
| jjwt (api / impl / jackson) 0.12.6 | JWT発行・検証 |
| `mapstruct 1.5.5.Final` + `lombok-mapstruct-binding` | Domain ↔ Entity 変換 |
| lombok | ボイラープレート削減 |
| spring-boot-starter-webmvc-test / -data-jpa-test / -security-test | 単体テスト（JUnit 6・Mockito・MockMvc・`@DataJpaTest`） |
| h2（testRuntimeOnly） | Persistenceテスト用のDB（`@DataJpaTest`、PostgreSQLモード） |
| jacoco 0.8.12（Gradleプラグイン） | カバレッジ（`./gradlew test` の後に `build/reports/jacoco/test/` へXML・HTMLを出力） |

> **注記:** springdoc-openapi（Swagger UI）は未導入。導入時は Spring Boot 4 に対応した `springdoc-openapi-starter-webmvc-ui` 3.x を利用する。

> **JSON（Jackson 3）:** Spring Boot 4 の既定は Jackson 3（`tools.jackson`）。省略した `boolean` を 400 にしないよう、`application.yml` で `fail-on-null-for-primitives: false` にしている。

---

# **6. Analysis API（FastAPI）環境**

# **6-1. 技術構成**

| **項目** | **内容** |
| --- | --- |
| Language | Python 3.12（Docker イメージ `python:3.12.15-slim`、ローカルは uv で入れた 3.12.x） |
| Framework | FastAPI 0.162.0（Pydantic 2.14 / Starlette 1.10）、ASGIサーバー uvicorn 0.54.0 |
| DB Driver | psycopg 3.3.6（`psycopg[binary]`）。SQLで読み取りのみ |
| 役割 | 分析・統計の内部API（Spring からのみ呼ばれる。07 §7-5） |
| Test | pytest 9.1.1 + FastAPI の TestClient（httpx2 2.16.0）。DBはテスト用の偽の接続に差し替える |

依存は `analysis-api/requirements.txt`（実行用）と `requirements-dev.txt`（テスト用）で固定する。pandas・scipy は、分析処理で必要になった時点で追加する（現在の集計は SQL と Python 標準ライブラリで足りる）。

2026-10-25 に Django REST Framework から FastAPI に変更した（理由は 04 §5-2）。

---

# **6-2. Analysis API Port**

| **用途** | **Port** |
| --- | --- |
| Analysis API | 8000 |

---

# **6-3. Analysis API Directory構成**

```
analysis-api/
├── app/
│   ├── main.py        # FastAPI アプリ（API文書は非公開）、エラーハンドラーとルーターの登録
│   ├── routers.py     # Router: 内部API（/internal/v1、キー確認は依存関係）
│   ├── schemas.py     # Schema: Pydantic の応答型（camelCase）
│   ├── services.py    # Service: 分析ロジック（DBに依存しない関数）
│   ├── repository.py  # Repository: SQL（パラメータバインディング、読み取りのみ）
│   ├── config.py      # 環境変数・.env の読み込み
│   ├── db.py          # DB接続（リクエストごと、読み取り専用）
│   ├── security.py    # 内部APIキーの確認
│   └── errors.py      # 共通エラー形式
├── tests/           # test_common・test_services・test_analysis_routes
├── requirements.txt
├── requirements-dev.txt
├── .env.example
├── .dockerignore
└── Dockerfile
```

分析APIは Router → Schema → Service → Repository の構成（04 §12）。テーブルは Spring の Flyway が作成し、この API はテーブルを作らない。

---

# **6-4. ローカル環境の準備**

```
cd analysis-api
uv venv --python 3.12 .venv
uv pip install --python .venv -r requirements-dev.txt
cp .env.example .env    # DB接続情報と INTERNAL_API_KEY を設定する
```

API文書（OpenAPI）は公開していない。Spring との連携仕様を確認するときは次で出力する。

```
# Windows（macOS/Linux は .venv/bin/python）
.venv/Scripts/python -c "import json; from app.main import app; print(json.dumps(app.openapi(), ensure_ascii=False, indent=2))"
```

---

# **7. PostgreSQL環境**

# **7-1. DB Version**

```
PostgreSQL 16.15
```

---

# **7-2. DB Port**

| **用途** | **Port** |
| --- | --- |
| PostgreSQL | 5432 |

---

# **7-3. DB接続情報**

| **項目** | **値** |
| --- | --- |
| Database | daipetto |
| Username | ルートの `.env` で指定 |
| Password | ルートの `.env` で指定 |

---

# **7-4. ERD連携**

対象ドキュメント:  [06_ERD](06_ERD%20363d097bd4f780699f2cd5859607c3c8.md) 

---

# **8. Docker Compose構成**

# **8-1. Container一覧**

| **Container** | **用途** |
| --- | --- |
| spring-api | Spring Boot |
| analysis-api | FastAPI（分析API） |
| postgres | PostgreSQL |

---

# **8-2. Docker Network構成**

```mermaid
flowchart LR

	A["Flutter App（ホスト側・コンテナ外）"]

	B["spring-api"]

	C["analysis-api"]

	D["postgres"]

	A --> B

	B --> D

	B --> C

	C --> D
```

---

# **8-3. Docker Compose起動**

```bash
docker compose up -d
```

---

# **8-4. Docker Compose停止**

```bash
docker compose down
```

---

# **9. 環境変数設計**

# **9-1. Frontend**

アプリは実行・ビルド時の `--dart-define` で接続先を受け取る。

```
flutter run --dart-define=API_BASE_URL=http://192.168.0.10:8080
```

release ビルドでは指定が必須で、`https` の URL だけを受け付ける。

---

# **9-2. Spring Boot**

```
DB_HOST=postgres
DB_PORT=5432
DB_NAME=daipetto
DB_USERNAME=daipetto
DB_PASSWORD=local-dev-only

JWT_SECRET=change-this-secret

ANALYSIS_API_URL=http://analysis-api:8000
INTERNAL_API_KEY=change-this-internal-key
```

---

# **9-3. Analysis API**

```
DB_HOST=postgres
DB_PORT=5432
DB_NAME=daipetto
DB_USERNAME=daipetto
DB_PASSWORD=local-dev-only
INTERNAL_API_KEY=change-this-internal-key
```

`INTERNAL_API_KEY` は Spring と同じ値にする（Docker Compose ではルートの `.env` から両方に渡す）。

---

# **10. Flyway Migration**

# **10-1. Migration方針**

DB変更はFlywayで管理する。

---

# **10-2. Migration一覧（適用済み）**

```
V1__create_users.sql
V2__create_refresh_tokens.sql
V3__create_pets.sql
(V4〜V8・V15: 廃止した機能のテーブル。V16 で削除する)
V9__create_health_records.sql
V10__create_notifications.sql
V11__create_vaccinations.sql
V12__add_vaccination_reminded_date.sql
V13__alter_pets_add_columns.sql
V14__make_pet_gender_nullable.sql
V16__remove_hospital_features.sql
V17__hash_refresh_tokens.sql
V18__erase_deleted_text.sql
V19__add_refresh_token_replacement.sql
```

新規は V20 以降。採番前に全ブランチの番号衝突を確認する。

---

# **10-3. Migration管理対象**

- Table
- Index
- Constraint
- Default Value

---

# **11. Git運用方針**

# **11-1. Branch戦略**

| **Branch** | **用途** |
| --- | --- |
| main | 本番相当 |
| `<type>/<area>/<topic>` | 作業ごとのブランチ（Pull Request で main へ） |

---

# **11-2. Commit Message規則**

```
feat(auth): ペット登録API追加
fix(member): JWT認証不具合修正
refactor(app): 共通のエラー表示を整理
chore: fix services port
```

---

# **11-3. Pull Request方針**

| **項目** | **内容** |
| --- | --- |
| Self Review | 必須 |
| Build確認 | 必須 |
| Migration確認 | 必須 |

---

# **12. IDE環境**

# **12-1. Frontend**

| **Tool** | **用途** |
| --- | --- |
| VSCode | Flutter 開発 |
| Android Studio | Android SDK・エミュレーター |
| Xcode | iOS ビルド（Mac） |

---

# **12-2. Backend**

| **Tool** | **用途** |
| --- | --- |
| IntelliJ IDEA | Spring Boot開発 |
| VSCode | Analysis API（FastAPI）開発 |

---

# **12-3. DB Tool**

| **Tool** | **用途** |
| --- | --- |
| DBeaver | PostgreSQL確認 (MAC) |
| A5:SQL | PostgreSQL確認 (Windows) |

---

# **13. API確認環境**

# **13-1. API Test Tool**

| **Tool** | **用途** |
| --- | --- |
| Postman | API確認 |
| REST Client | API確認 |

---

# **13-2. API確認フロー**

```mermaid
sequenceDiagram

	participant App

	participant SpringBoot

	participant AnalysisAPI

	participant PostgreSQL

	App->>SpringBoot: API Request

	SpringBoot->>PostgreSQL: DB Access

	SpringBoot->>AnalysisAPI: Analysis Request

	AnalysisAPI->>PostgreSQL: Analysis Query

	PostgreSQL-->>AnalysisAPI: Data

	AnalysisAPI-->>SpringBoot: Analysis Response

	SpringBoot-->>App: API Response
```

---

# **14. Logging環境**

# **14-1. Logging対象**

| **対象** | **内容** |
| --- | --- |
| Login | 認証ログ |
| Scheduler | 実行ログ |
| Error | Exceptionログ |

---

# **14-2. Logging方針**

| **項目** | **内容** |
| --- | --- |
| Password出力 | 禁止 |
| JWT全文出力 | 禁止 |
| StackTrace | Errorのみ |

---

# **15. Local開発フロー**

```mermaid
flowchart TB

	A["Git Pull"]

	B["Docker Compose Up"]

	C["flutter pub get"]

	D["flutter run"]

	E["Backend Start"]

	F["Migration実行"]

	G["開発"]

	A --> B --> E --> F --> C --> D --> G
```

---

# **16. 開発ルール**

# **16-1. Backend**

| **項目** | **内容** |
| --- | --- |
| Controller | Request/Responseのみ |
| Business Logic | Service層 |
| DB Access | Repository層 |
| Exception Handling | Global Handler |

---

# **16-2. Frontend**

| **項目** | **内容** |
| --- | --- |
| API Call | 各 feature の `*_api.dart`（`ApiClient` 経由） |
| State管理 | Riverpod |
| 共通UI | `core/widgets/` |
| 日付 | `core/date/`（JST） |

---

# **16-3. DB**

| **項目** | **内容** |
| --- | --- |
| DDL変更 | Flyway |
| 手動変更 | 原則禁止 |
| 論理削除 | 基本採用 |

---

# **17. Build・Runコマンド**

# **17-1. Frontend**

```
cd app
flutter pub get
flutter run                 # 接続先の指定は §9-1
flutter analyze
flutter test
flutter build apk --release --dart-define=API_BASE_URL=https://...
flutter build ios --release --dart-define=API_BASE_URL=https://...   # Mac のみ
```

---

# **17-2. Spring Boot**

```
./gradlew bootRun --args='--spring.profiles.active=local'
```

---

# **17-3. Analysis API（FastAPI）**

```
cd analysis-api
.venv/Scripts/python -m uvicorn app.main:app --port 8000   # Windows（macOS/Linux は .venv/bin/python）
.venv/Scripts/python -m pytest
```

---

# **17-4. CI（GitHub Actions）**

`.github/workflows/ci.yml` が、Pull Request と `main`・`develop` への push で次を実行する。

| **Job** | **内容** |
| --- | --- |
| spring | `./gradlew build`（テストを含む） |
| analysis | `python -m pytest` |
| app | `dart format`・`flutter analyze`・`flutter test`・debug APK のビルド |

実PostgreSQL での確認と、エミュレーターでの通しテストは含まない（手元で実行する）。

---

# **18. 将来拡張予定**

| **項目** | **内容** |
| --- | --- |
| CD | GitHub Actions によるデプロイ |
| Cloud | AWS/GCP |
| Monitoring | Prometheus |
| Logging | ELK |
| Reverse Proxy | Nginx |
| Cache | Redis |

---

# **19. 設計上考慮事項**

## **安定バージョン採用**

実務利用実績が多い安定版（LTS）を優先して選定する。

---

## **Docker統一**

ローカル環境差異を減らすためDocker Composeを利用する。

---

## **Backend責務分離**

業務APIはSpring Boot、分析APIはFastAPIで分離する。

---

## **Migration一元管理**

DB変更はFlywayで一元管理する。

---

## **型安全性**

クライアントは Dart の静的型と `flutter analyze` で型安全性を確保する。

---

# **20. 関連ドキュメント**

| **ドキュメント** | **内容** |
| --- | --- |
| [04_System_Architecture](04_System_Architecture%20362d097bd4f780b6b4d2c28d4ae357a1.md)  | システム構成 |
| [06_ERD](06_ERD%20363d097bd4f780699f2cd5859607c3c8.md)  | DB設計 |
| [07_API_Design](07_API_Design%20363d097bd4f78052a200e297abde89f3.md)  | API設計 |
| [08_State_Design](08_State_Design%20365d097bd4f7808f9b01de0aa34fa730.md)  | 状態設計 |
| [09_Security_Design](09_Security_Design%20366d097bd4f78074af53e3854d02bdc6.md)  | セキュリティ設計 |

---