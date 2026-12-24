# Daipetto（だいペット）— ペット健康管理アプリ

スマートフォンで、ペットの健康記録・ワクチン接種予定・通知・体重推移などの分析をまとめて管理するアプリです。
Flutter（Android / iOS）+ Spring Boot（業務API）+ FastAPI（分析API）のポートフォリオプロジェクトで、
設計書（`docs/`、日本語13文書）と実装の整合を保ちながら開発しています。

| ホーム | ペット詳細 | 分析 | ワクチン接種予定（ダークモード） |
|---|---|---|---|
| <img src="docs/images/app-home.png" width="200" alt="ホーム画面。接種予定とペットごとの体重"> | <img src="docs/images/app-detail.png" width="200" alt="ペット詳細画面"> | <img src="docs/images/app-analysis.png" width="200" alt="分析画面。健康スコアと体重の推移"> | <img src="docs/images/app-dark.png" width="200" alt="ダークモードのワクチン接種予定画面"> |

---

## 主な機能

- 会員登録・ログイン（JWT と Refresh Token の再発行）
- 退会（個人を特定できる情報を消し、残りは匿名化して保管）
- ペットの登録・編集・削除（犬・猫・うさぎ・ハムスター・鳥・その他）
- 健康記録（体重・症状・メモ）
- ワクチン接種予定（完了・中止・再登録、接種日が近いと朝9時に通知）
- ホーム（健康サマリー・期限が近い接種・未読通知）と通知一覧
- 分析（体重推移グラフ・健康スコア・次回接種推奨日）。参考値であり医学的な診断ではありません
- システム管理者によるユーザー管理（検索・停止・権限変更）

---

## 技術スタック

| 領域 | 技術 |
|---|---|
| モバイルアプリ | Flutter 3.47.4 / Dart 3.13.3 / Riverpod 3.5 / go_router 17.5 / dio 5.11 / flutter_secure_storage 11.2 |
| 業務API | Java 17 / Spring Boot 4.2.1 / Spring Security / Spring Data JPA / Flyway / MapStruct |
| 分析API | Python 3.12 / FastAPI 0.162 / uvicorn / psycopg 3（Spring からのみ呼ばれる内部API） |
| 認証 | JWT（Access Token 30分 + Refresh Token 14日、使うたびに再発行） |
| DB | PostgreSQL 16.15 |
| インフラ | Docker Compose |
| テスト | flutter test / JUnit 6 / Mockito / JaCoCo / pytest |

タイムゾーンはすべて JST（Asia/Tokyo）です。

---

## システム構成

```
モバイルアプリ（Flutter、Android / iOS）
        │  REST / JSON（JWT）
        ▼
業務API（Spring Boot）── 認証・認可・ペットの所有者チェック
        │  内部API（X-Internal-Api-Key）
        ▼
分析API（FastAPI）── 体重推移・健康スコア・次回接種推奨日（読み取りのみ）
        │
        ▼
PostgreSQL（テーブルは Spring の Flyway が管理。業務APIもここに読み書きする）
```

アプリは Spring だけを呼びます。分析API はアプリから直接呼ばれません（`docs/04` §8、`docs/09` §4-6）。

---

## アーキテクチャ

**業務API（Spring）** はヘキサゴナル構成です。

```
Controller
  └─ UseCase Interface
       └─ UseCase Service（ビジネスロジック）
            └─ Domain Model（状態遷移はここ）
                 └─ Repository Port / Client Port
                      └─ Persistence Adapter（MapStruct Mapper ↔ JPA Entity ↔ PostgreSQL）
                         Client Adapter（分析APIの呼び出し）
```

- Domain は JPA に依存しません。エラーは `ErrorCode + CustomException + Preconditions.validate` で統一しています
- 重要な更新は対象の列だけを条件付きUPDATEで書き、読み取ったエンティティ全体を保存し直しません

**分析API（FastAPI）** は Router → Schema（Pydantic）→ Service（DBに依存しない計算）→ Repository（SQL）の構成です。

**アプリ（Flutter）** は `core/`（API・認証セッション・ルーティング・テーマ）と `features/`（機能ごとの画面とAPI呼び出し）に分けています。

---

## ディレクトリ

| ディレクトリ | 内容 |
|---|---|
| `app/` | Flutter アプリ（`app/README.md`） |
| `spring-api/` | 業務API |
| `analysis-api/` | 分析API |
| `docs/` | 設計書（13文書） |
| `scripts/` | 脆弱性確認などのスクリプト |

---

## ローカル起動

AI エージェントの環境と検証のルールは [.ai-collab/SETUP.md](.ai-collab/SETUP.md) にまとめています。

### Docker Compose

```bash
cp .env.example .env    # DB・JWT・内部APIキー（INTERNAL_API_KEY）を設定
docker compose up     # spring-api / analysis-api / postgres
```

| サービス | URL |
|---|---|
| 業務API（Spring） | http://localhost:8080 |
| 分析API（FastAPI、内部API） | http://localhost:8000 |
| PostgreSQL | localhost:5432 |

### 個別起動（開発時）

**業務API（Spring、IntelliJ）**

```bash
cd spring-api
cp .env.example .env    # DB・JWT・ANALYSIS_API_URL・INTERNAL_API_KEY
./gradlew bootRun --args='--spring.profiles.active=local'
```

`local` プロファイルは起動したフォルダの `.env` を読み込みます（`spring-api/` で起動してください）。

**分析API（FastAPI）**

```bash
cd analysis-api
uv venv --python 3.12 .venv
uv pip install --python .venv -r requirements-dev.txt
cp .env.example .env    # DB と INTERNAL_API_KEY（Spring と同じ値）
.venv/Scripts/python -m uvicorn app.main:app --port 8000   # macOS/Linux は .venv/bin/python
```

**アプリ（Flutter）**

```bash
cd app
flutter pub get
flutter run           # Android エミュレーターからは 10.0.2.2:8080 に接続する
# 実機などで接続先を変える場合: flutter run --dart-define=API_BASE_URL=http://192.168.0.10:8080
```

Android SDK（Android Studio）が必要です。iOS は Xcode を入れた Mac が必要で、シミュレーターからは localhost:8080 に接続します（`app/README.md`）。

---

## 環境変数

| ファイル | 用途 |
|---|---|
| `.env`（ルート） | Docker Compose が読む変数（DB・JWT・内部APIキー） |
| `spring-api/.env` | Spring がローカル実行時に読む変数（DB・JWT・分析APIのURLとキー） |
| `analysis-api/.env` | 分析APIがローカル実行時に読む変数（DB・内部APIキー） |

実ファイルは `.gitignore` で除外しています。各ディレクトリの `.env.example` をコピーして使ってください。
アプリの接続先は `.env` ではなく `--dart-define=API_BASE_URL` で指定します。
内部APIキー（`INTERNAL_API_KEY`）は Spring と分析APIで同じ値にします。

---

## 主なAPI

仕様は `docs/07_API_Design*.md` にあります。

```
POST   /api/v1/users                                 会員登録
POST   /api/v1/auth/login | refresh | logout         ログイン・トークン再発行・ログアウト
GET    /api/v1/users/me                              自分のプロフィール
POST   /api/v1/users/me/withdrawal                   退会

GET    /api/v1/pets  POST /api/v1/pets               ペット一覧・登録
GET | PATCH | DELETE /api/v1/pets/{petId}            ペット詳細・更新・削除
GET | POST /api/v1/pets/{petId}/health-records       健康記録（更新・削除は /health-records/{id}）
GET | POST /api/v1/pets/{petId}/vaccinations         ワクチン接種予定（完了・中止・再登録・削除は /vaccinations/{id}/...）

GET    /api/v1/notifications  PATCH .../{id}/read    通知一覧・既読

GET    /api/v1/analysis/pets/{petId}/weight          体重推移（期間指定）
GET    /api/v1/analysis/pets/{petId}/health-score    健康スコア（直近30日）
GET    /api/v1/analysis/pets/{petId}/vaccination/next  次回接種推奨日

/api/v1/admin/users/...                              ユーザー管理（システム管理者）
```

レスポンス形式は全エンドポイント共通です。

```json
{ "success": true, "data": {} }
{ "success": false, "data": null, "code": "PET-001", "message": "存在しないペットです。" }
```

---

## テスト

```bash
# リポジトリ直下で実行する（各行は括弧内で移動するので、続けて実行できる）
(cd app && flutter analyze && flutter test)
(cd spring-api && ./gradlew clean test)                  # JUnit（JaCoCo のレポートも生成）
(cd analysis-api && .venv/Scripts/python -m pytest)      # macOS/Linux は .venv/bin/python
node scripts/osv-scan.mjs                                # 依存ライブラリの既知の脆弱性（docs/09 §22）
```

---

## 実装状況

詳細は [TODO.md](./TODO.md) を参照。

- Android はエミュレーター（API 34）で主要操作を確認済みです。実機では未確認です
- iOS はまだビルドしていません（Mac が必要）
- リリース署名は設定済みですが、署名鍵はまだ作っていません（それまでは debug 鍵で署名します。`app/README.md`）
- 症状統計APIは練習用にあえて未実装です
- 画像アップロード・ソーシャルログイン（方針未決定）、プッシュ通知、デプロイは未着手です

## ドキュメント

設計書は [`docs/`](docs/) にあります（要件・業務フロー・アーキテクチャ・画面・ERD・API・状態・セキュリティ・開発環境・テスト・トラブルシューティング・振り返り）。
