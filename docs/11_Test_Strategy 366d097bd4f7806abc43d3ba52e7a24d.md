# 11_Test_Strategy

# **テスト戦略書**

## **ドキュメント情報**

| **項目** | **内容** |
| --- | --- |
| Project | 大ペット（だいペット） |
| Document | Test Strategy |
| Author | Koh Hanyeong |
| Status | Draft |
| Updated | 2026-12-24 |

---

# **1. テスト戦略概要**

本ドキュメントでは、「大ペット」におけるテスト方針、テスト対象、テスト観点、テスト環境、テスト実施範囲を定義する。

本システムでは、認証、状態遷移、権限制御、通知、分析APIを中心にテストを実施する。

特に以下を重点確認対象とする。

- 認証・認可の正常性
- Role別アクセス制御
- ワクチン接種予定の状態遷移の整合性
- 同時実行時のデータ整合性
- Scheduler通知処理
- API Response形式
- DB Migration整合性

---

# **2. テスト対象範囲**

| **対象** | **内容** |
| --- | --- |
| App（Flutter） | 画面表示、入力Validation、API通信、認証セッション |
| Spring Boot API | 認証、ペット、健康記録、ワクチン接種予定、通知、権限制御 |
| Analysis API（FastAPI） | 健康記録分析、統計API |
| PostgreSQL | テーブル制約、Migration、Index |
| Docker Compose | Container間通信、環境起動 |
| Scheduler | ワクチン通知処理 |

---

# **3. テスト種別**

| **テスト種別** | **目的** | **対象** |
| --- | --- | --- |
| Unit Test | 単一処理の検証 | Service / Utility |
| Repository Test | DBアクセス検証 | Repository / Query |
| API Test | Request / Response検証 | Controller / Endpoint |
| Integration Test | 複数コンポーネント連携検証 | Spring Boot / DB |
| App Unit / Widget Test | 状態管理・API通信・画面の検証（偽のHTTPアダプター） | Flutter（`app/test`） |
| E2E Test | 画面から業務完了まで確認 | Androidエミュレーター + 実API |
| Security Test | 認証・認可検証 | JWT / Role |
| Migration Test | DB変更検証 | Flyway |
| Scheduler Test | 定期処理検証 | Vaccine Notification |

---

# **4. テスト環境**

## **4-1. Local Test Environment**

| **項目** | **内容** |
| --- | --- |
| Flutter | 3.47.4 |
| Spring Boot | 4.2.1 |
| Java | 17 |
| Python | 3.12 |
| FastAPI | 0.162.0 |
| PostgreSQL | 16.15 |
| Container | Docker Compose v2 |

---

## **4-2. Test Database**

| **項目** | **内容** |
| --- | --- |
| Unit Test | DB不使用（Repository を Mockito でモック） |
| Integration Test | 自動テストは未導入（導入時は PostgreSQL Testcontainers を想定） |
| SQL・同時実行の確認 | 使い捨てのPostgreSQL（`daipetto_<目的>` データベース）に実HTTPで確認 |
| Local Manual Test | Docker PostgreSQL |

> **注記:** Repository をモックする単体テストでは null 許容パラメータの `@Query` 不具合を検出できない（`12_Trouble_Shooting` §3-10 の実例参照）。null 許容パラメータを含む `@Query` には実DB接続の統合テスト追加が望ましい。

モックとH2では、PostgreSQL固有の動作と同時実行は確認できない（`12_Trouble_Shooting` §3-10・§3-11）。SQL・Migration・同時実行は使い捨てのPostgreSQLで確認し、利用中のデータベースは使わない。

---

# **5. テスト実行フロー**

```mermaid
flowchart TB

	A["Code変更"]

	B["Unit Test実行"]

	C["API Test実行"]

	D["Integration Test実行"]

	E["Build確認"]

	F["Manual Test"]

	G["結果記録"]

	A --> B --> C --> D --> E --> F --> G
```

---

# **6. テスト観点**

# **6-1. 認証テスト**

| **Test ID** | **観点** | **期待結果** |
| --- | --- | --- |
| AUTH-T001 | 正常ログイン | Access Token / Refresh Token発行 |
| AUTH-T002 | パスワード不一致 | AUTH-001返却 |
| AUTH-T003 | 存在しないユーザー | AUTH-001返却 |
| AUTH-T004 | 停止ユーザー（正しいパスワード） | AUTH-002返却（パスワード不一致はAUTH-001） |
| AUTH-T005 | Refresh Token再発行 | 新Access Token発行 |
| AUTH-T006 | 失効Refresh Token利用（ログアウト後、または後続Tokenの使用後） | AUTH-003返却 |
| AUTH-T007 | ログアウト | Refresh Token revoked=true |
| AUTH-T008 | 同じTokenで同時に再発行 | 直列化され、有効なRefresh Tokenは最後の1本のみ |
| AUTH-T009 | Refresh TokenをAuthorization Bearerに使用 | 認証情報を設定せず例外も発生しない（401 AUTH-001） |
| AUTH-T010 | 同一ユーザー・同一秒のRefresh Token連続発行 | Token文字列が重複しない（`jti`） |
| AUTH-T011 | 再発行の最中にログアウト | ログアウト後に有効なRefresh Tokenが残らない |
| AUTH-T012 | 再発行の最中にログイン | 有効なRefresh Tokenはログイン発行分の1本のみ |
| AUTH-T013 | 同時ログイン | 直列化され、有効なRefresh Tokenは1本のみ |
| AUTH-T014 | 実際のSecurity Filter Chainを通したリクエスト | Tokenなし・不正Tokenは401、権限不足は403、有効なTokenと権限では200 |
| AUTH-T015 | 同じメールアドレスの同時会員登録 | 1件だけ成功し、残りは409 USER-001 |
| AUTH-T016 | ログイン・再発行の回数超過 | 429 AUTH-007。次の1分で解ける。アプリはTokenを破棄しない |
| AUTH-T017 | Refresh Tokenの保存形式 | DBにはSHA-256だけを保存する。`V17`より前に発行したTokenも使える |
| AUTH-T018 | 同じIPから1分に6回目の会員登録 | 429 AUTH-007 で登録しない。別のIPは登録できる |
| AUTH-T019 | 再発行の応答が届かず、直前のTokenで再送 | 再発行できる。届かなかったTokenは失効し、有効なTokenは1本のみ。2回続けて届かなくても同じ |

---

### **退会**

| **Test ID** | **観点** | **期待結果** |
| --- | --- | --- |
| WD-T001 | 正しいパスワードで退会 | `06_ERD` §6の値になる（削除済みのペット・記録を含む）。他のユーザーは変わらない |
| WD-T002 | パスワードが違う | 400 USER-006。何も変わらず、ログイン状態を保つ |
| WD-T003 | システム管理者 | 409 USER-007。何も変わらない |
| WD-T004 | 退会後の認証 | Access Tokenは401、Refresh TokenはAUTH-003、旧メールアドレスのログインはAUTH-001 |
| WD-T005 | 同じメールアドレスで再登録 | 成功し、以前のデータは見えない |
| WD-T006 | 管理者の操作 | 一覧に出ない。停止・権限変更はUSER-003 |
| WD-T007 | 1分に6回目のパスワード確認 | 429 AUTH-007 |
| WD-T008 | ログイン・再発行・ペット登録・健康記録の登録・接種予定の登録と再登録・別の退会と同時 | 使えるToken、有効なペット、メモ・症状、`SCHEDULED` の予定が残らない |
| WD-T009 | リマインダー送信と同時 | 退会したユーザーの通知が残らない |
| WD-T010 | アプリの退会操作 | 確認ダイアログの後に1回だけ送信し、成功でTokenを破棄してログイン画面に完了を表示する |

> WD-T004・T008・T009はPostgreSQLで確認する（モックとH2では証明できない）。

---

# **6-2. Role認可テスト**

| **Test ID** | **Role** | **操作** | **期待結果** |
| --- | --- | --- | --- |
| ROLE-T001 | ROLE_USER | ペット登録 | 成功 |
| ROLE-T006 | 未認証 | 認証必須API | 401 |
| ROLE-T007 | ROLE_USER | ユーザー管理（`/api/v1/admin/users`） | 403 |

### **ユーザー管理**

| **Test ID** | **観点** | **期待結果** |
| --- | --- | --- |
| ADMIN-T001 | 検索（キーワード・権限・状態・ページ） | 部分一致（大文字小文字無視）、論理削除済みを除外、ID昇順、ページ情報付き。パスワードは返さない |
| ADMIN-T002 | ユーザー停止 | SUSPENDED、全Refresh Token失効、発行済みAccess Tokenでも次のリクエストから401、ログインはAUTH-002 |
| ADMIN-T003 | 停止解除 | ACTIVE、再ログイン可能 |
| ADMIN-T004 | 権限変更 | 次のリクエストから新しい権限で認可される |
| ADMIN-T005 | 自分自身の停止・権限変更 | USER-005 |
| ADMIN-T006 | 存在しない権限名・状態名 | VALIDATION-001（500にしない） |
| ADMIN-T007 | 停止と同時に進行中のログイン・Token再発行 | 停止の確定後に有効なRefresh Tokenが残らない（ログインはAUTH-002、再発行は後続Tokenを失効） |
| ADMIN-T008 | 最後のページの最後の1件が停止・権限変更で条件から外れる | アプリは最後の有効なページを取り直す（空のページに留まらない） |

> ADMIN-T001は`UserPersistenceAdapterTest`（H2）と`AdminUserServiceTest`、ADMIN-T002〜T006は`AdminUserServiceTest`・`AdminUserControllerTest`・`JwtAuthenticationFilterTest`で検証し、実PostgreSQL・実HTTPでの確認は受け入れスクリプト（`.ai-collab/tasks/2026-10-21-user-management/scripts/`、病院機能廃止前に作成）で行う。

---

# **6-3. ペット管理テスト**

| **Test ID** | **観点** | **期待結果** |
| --- | --- | --- |
| PET-T001 | ペット登録 | 登録成功 |
| PET-T002 | ペット名未入力 | Validation Error |
| PET-T003 | 他ユーザーのペット詳細取得 | 401（PET-002） |
| PET-T004 | ペット更新 | 更新成功 |
| PET-T005 | ペット削除 | `06_ERD` §6の値になる（記録・接種予定・通知を含む）。ほかのペットは変わらない。同時に2回削除すると後の要求はPET-001 |
| PET-T009 | ペット削除と、更新・記録の登録と更新・予定の登録と削除・リマインダーの同時実行 | 消した文章と通知が残らない。デッドロックしない |
| PET-T010 | `V18`の適用 | 削除済みの行だけ文章が消え、有効な行は変わらない |
| PET-T006 | 名前51文字・品種101文字・負の体重・桁数超過の体重 | Validation Error（VALIDATION-001） |
| PET-T007 | 性別を省略した登録 | 登録成功（性別は任意項目、V14でNULL許可） |
| PET-T008 | 品種・不妊手術・マイクロチップを含む更新 | 全項目が置き換わり、論理削除済みのペットは更新されない（PET-001） |

> PET-T006・T007は`PetControllerTest`、PET-T008は`PetServiceTest`（モック）と`PetPersistenceAdapterTest`（H2で条件付きUPDATEの列を確認）、PET-T005・T010は`EraseOnDeleteTest`（H2）で検証する。T005の同時削除とT009、FlywayによるT010はPostgreSQLで確認する。

### **共通（日時形式）**

| **Test ID** | **観点** | **期待結果** |
| --- | --- | --- |
| COMMON-T001 | 応答の日時 | JSTのオフセット付き・秒単位（`2026-05-20T10:00:30+09:00`）。`NotificationControllerTest`で検証 |

---

# **6-4. 健康記録テスト**

| **Test ID** | **観点** | **期待結果** |
| --- | --- | --- |
| HEALTH-T001 | 健康記録登録 | 登録成功 |
| HEALTH-T002 | 他ユーザーのペットに記録登録 | 403 |
| HEALTH-T003 | 体重に負数入力 | Validation Error |
| HEALTH-T004 | 健康記録一覧取得 | 登録済データ取得 |
| HEALTH-T005 | 健康記録削除 | deleted_at設定、症状とメモはNULL。同時削除で負けた側はHEALTH-001 |
| HEALTH-T006 | 一部項目のみのPATCH（例: memoのみ）・空のPATCH | 未指定項目は既存値を維持 |
| HEALTH-T007 | symptom / memo に空文字を指定したPATCH | 該当項目のみNULLに消去 |
| HEALTH-T008 | 論理削除のcommit後に書き込まれるPATCH | HEALTH-001、記録は削除状態のまま |
| HEALTH-T009 | 別項目への更新がcommitされるまで待たされたPATCH（例: memo更新中のweightのみ・空のPATCH、別項目を変える2つのPATCHの同時実行） | 未指定項目は確定済みの最新値を維持し、双方の変更が残る |

> HEALTH-T008・T009の同時実行は単体テスト（モック）とH2では再現できない。単体テストは行ロック付き読み取りを使うこと、`@DataJpaTest`はその読み取りが論理削除済みを除外することまでを確認し、インターリーブ自体は実PostgreSQLの受け入れスクリプト（`.ai-collab/tasks/2026-10-03-health-notification/scripts/`）で確認している。

### **ワクチン接種予定**

| **Test ID** | **観点** | **期待結果** |
| --- | --- | --- |
| VAC-T001 | 接種予定登録・一覧 | SCHEDULEDで登録、予定日の昇順で取得 |
| VAC-T002 | 他ユーザーのペットへの操作 | VACCINATION-002 |
| VAC-T003 | SCHEDULED→COMPLETED / CANCELLED、CANCELLED→SCHEDULED | 遷移元の状態だけを条件付きUPDATEで更新 |
| VAC-T004 | 許可されない遷移・同時実行で負けた遷移 | VACCINATION-003 |
| VAC-T005 | 論理削除 | deleted_at設定、ワクチン名と通知を消す、一覧・リマインダー対象外。同時削除で負けた側はVACCINATION-001 |

> VAC-T001〜T005は`VaccinationServiceTest`（モック）・`VaccinationControllerTest`・`VaccinationPersistenceAdapterTest`（H2で条件付きUPDATEを実行）で確認する。

---

# **6-5. 病院・予約枠テスト**（廃止）

病院機能の廃止（2026-12-23）により欠番。

---

# **6-6. 予約テスト**（廃止）

病院機能の廃止（2026-12-23）により欠番。

---

# **6-7. 予約状態遷移テスト**（廃止）

病院機能の廃止（2026-12-23）により欠番。

---

# **6-8. 通知テスト**

| **Test ID** | **観点** | **期待結果** |
| --- | --- | --- |
| NOTI-T004 | 通知一覧取得 | ユーザー別通知取得 |
| NOTI-T005 | 通知既読処理 | is_read=true |

---

# **6-9. Schedulerテスト**

| **Test ID** | **観点** | **期待結果** |
| --- | --- | --- |
| SCHD-T001 | SCHEDULEDワクチン検索 | 対象抽出 |
| SCHD-T002 | 接種7日前通知 | VACCINATION通知作成 |
| SCHD-T003 | COMPLETEDワクチン | 通知対象外 |
| SCHD-T004 | CANCELLEDワクチン | 通知対象外 |
| SCHD-T005 | 通知重複防止 | 重複作成なし |

> **実装済みテスト（2026-10-05、2026-10-21更新）:** SCHD-T001/T003/T004/T005は`VaccinationPersistenceAdapterTest`（H2の`@DataJpaTest`で抽出クエリと送信済み化の条件付きUPDATEを実行）、SCHD-T002は`VaccinationServiceTest`で検証する。抽出後に中止・再登録が確定した場合に古い予定日の通知を作らず、新しい予定日が未送信のまま残ることも同テストで確認する。Schedulerのcron起動そのものは自動テストしていない。

---

# **6-10. Analysis API（FastAPI）テスト**

| **Test ID** | **観点** | **期待結果** |
| --- | --- | --- |
| ANA-T001 | 体重推移取得（07 §7-1） | 日別・昇順の points と summary を返却 |
| ANA-T002 | 症状統計取得（07 §7-3、練習用、未実装） | 区切り文字で分割した症状別の件数・月別件数を返却 |
| ANA-T003 | データなし | points・items は空配列、summary は null、健康スコアは NO_DATA |
| ANA-T004 | 他ユーザーのペット分析 | 403（ANALYSIS-001） |
| ANA-T005 | 健康スコア取得（07 §7-2） | 減点規則どおりの score・grade・factors |
| ANA-T006 | 次回接種推奨日取得（07 §7-4） | SCHEDULED を優先、COMPLETED のみなら1年後、CANCELLED のみは返さない |
| ANA-T007 | 期間の前後不正 | 400（ANALYSIS-002） |
| ANA-T008 | 分析サービス停止・エラー | 503（ANALYSIS-003） |
| ANA-T009 | 内部APIキー不正（分析API） | 401（INTERNAL-001）。キー未設定なら全て拒否 |

実装したテスト（2026-10-25）: 分析API（pytest）は Service の計算規則（日別値・四捨五入・減点の境界・評価期間・2/29・並び順）と Router（camelCase の応答・期間と日付の検証・キー確認・練習用の未実装URL）、Spring（JUnit）は `AnalysisServiceTest`（所有者・期間）・`AnalysisControllerTest`・`AnalysisApiClientTest`（MockRestServiceServer。キーと期間の送信、401/500・接続失敗・読めない応答を ANALYSIS-003）。Spring と分析APIと使い捨てPostgreSQLを通した確認は `.ai-collab/tasks/2026-10-25-analysis-api/scripts/analysis-e2e.mjs`（ANA-T001〜T008 相当）。

分析APIのテストは `analysis-api/` で `python -m pytest`。分析ロジック（Service）はDBに依存しない関数としてテストし、DBは偽の接続に差し替える。SQL と実際のテーブル（Spring の Flyway）の対応は、使い捨てのPostgreSQLで確認する。

---

# **7. API Response確認**

| **Test ID** | **観点** | **期待結果** |
| --- | --- | --- |
| COMMON-T002 | 想定外の例外 | 500 SERVER-001。応答に例外メッセージやスタックトレースを含めない |

## **Success Response**

```json
{
  "success": true,
  "data": {}
}
```

---

## **Error Response**

```json
{
  "success": false,
  "data": null,
  "code": "VACCINATION-003",
  "message": "現在の状態では変更できません。"
}
```

---

# **8. Migration Test**

## **8-1. 確認対象**

| **項目** | **内容** |
| --- | --- |
| Table作成 | 06_ERD通り作成されること |
| FK制約 | 正常に作成されること |
| Index | 検索対象Indexが作成されること |
| Default | Status初期値が設定されること |

---

## **8-2. Migration確認方法**

Flyway は Spring API の起動時に実行される。使い捨てのPostgreSQLに対して起動し、空のデータベースと旧バージョンのデータが入ったデータベースの両方で適用できることを確認する。

---

## **8-3. Build確認**

```bash
./gradlew clean build
```

---

# **9. App（Flutter）Test観点**

2026-12-23 の結果: Unit / Widget Test 143件、実APIへの通しテスト30件（Androidエミュレーター、API 34）はすべて成功。端末操作の確認17件で見つかった不具合（編集ボタンの読み上げ名）は修正し、再確認した。iOSは未確認。

| **確認方法** | **内容** |
| --- | --- |
| 静的解析 | `app/` で `flutter analyze` |
| Unit / Widget Test | `app/` で `flutter test`。`app/test` に置き、APIは偽のHTTPアダプターに差し替える |
| 通しテスト | `app/integration_test`。Androidエミュレーターから実API（使い捨てのPostgreSQL）に接続して主要操作を確認する。手順は `run.py` の先頭に記載 |
| iOS | ビルドと動作確認にはMacが必要（未実施） |

| **Test ID** | **観点** | **期待結果** |
| --- | --- | --- |
| FE-T001 | ログイン画面表示 | 表示成功 |
| FE-T002 | 入力Validation | エラー表示 |
| FE-T003 | API通信成功 | 画面更新 |
| FE-T004 | API Error | サーバーの `message` を表示し、再試行できる |
| FE-T005 | Role別画面制御 | システム管理者以外にユーザー管理を表示しない |
| FE-T006 | Token再発行 | 同時の401でも再発行は1回。待機中のリクエストはすべて完了し、失敗時はログアウト |
| FE-T007 | ログアウト・アカウント切替 | 前のユーザーの状態が残らない |
| FE-T008 | 端末のタイムゾーンがJST以外 | 「今日」はJSTで判定する |

---

# **10. E2E Test Scenario**

# **10-1. ユーザー予約シナリオ**（廃止）

病院機能の廃止（2026-12-23）により欠番。

---

# **10-2. 病院管理者承認シナリオ**（廃止）

病院機能の廃止（2026-12-23）により欠番。

---

# **10-3. ワクチン通知シナリオ**

```mermaid
flowchart TB

	A["ワクチン予定登録"]

	B["Scheduler実行"]

	C["対象データ抽出"]

	D["通知作成"]

	E["通知一覧確認"]

	A --> B --> C --> D --> E
```

---

# **11. Test Data方針**

| **データ** | **内容** |
| --- | --- |
| USER | 一般ユーザー |
| SYSTEM_ADMIN | システム管理者 |
| PET | テスト用ペット |
| VACCINATION | SCHEDULED / COMPLETED / CANCELLED |

---

# **12. テスト結果記録方針**

| **項目** | **内容** |
| --- | --- |
| Test ID | テスト識別子 |
| 実施日 | 実施日 |
| 実施者 | 実施者 |
| 結果 | PASS / FAIL |
| Evidence | Screenshot / API Response |
| 備考 | 補足 |

**単体テストの実施記録（2026-10-23）:** 全機能の単体テスト（自動テスト〔JUnit・JaCoCo〕、API単体テスト〔使い捨てのPostgreSQLに実HTTPで実行し、項目ごとにリクエスト・レスポンス・DB確認をJSONで保存〕、当時のReact版の画面単体テスト）を実施し、仕様書・結果・不具合管理表・エビデンスを作成した。テスト設計はレビューを受けた。

- 仕様書・エビデンスはリポジトリには含めない（2026-10-25 ユーザー決定）。作成した環境のローカル `test/` にのみ保管する（`.gitignore` 対象）。
- 検証の経過（指摘・対応・最終判定）は `.ai-collab/tasks/2026-10-23-unit-test/` に残す。

---

# **13. 不具合管理方針**

| **項目** | **内容** |
| --- | --- |
| Bug ID | 不具合識別子 |
| Priority | High / Middle / Low |
| Status | Open / Fixed / Closed |
| Cause | 原因 |
| Fix | 対応内容 |

---

# **14. テスト完了条件**

以下条件を満たした場合、テスト完了とする。

- 主要API正常系が全てPASS
- 認証・認可テストがPASS
- ワクチン接種予定の状態遷移テストがPASS
- `flutter analyze` に指摘がなく、`flutter test` がPASS
- Migration確認がPASS
- Critical / High不具合が0件
- API Response形式が統一されていること

---

# **15. 関連ドキュメント**

| **ドキュメント** | **内容** |
| --- | --- |
| [02_Requirement_Definition](02_Requirement_Definition%20362d097bd4f78009a0c8caf70e4df7e0.md)  | 要件定義 |
| [03_Business_Flow](03_Business_Flow%20362d097bd4f7808f8af1ff288a84b306.md)  | 業務フロー |
| [06_ERD](06_ERD%20363d097bd4f780699f2cd5859607c3c8.md)  | DB設計 |
| [07_API_Design](07_API_Design%20363d097bd4f78052a200e297abde89f3.md)  | API設計 |
| [08_State_Design](08_State_Design%20365d097bd4f7808f9b01de0aa34fa730.md)  | 状態設計 |
| [09_Security_Design](09_Security_Design%20366d097bd4f78074af53e3854d02bdc6.md)  | セキュリティ設計 |
| [10_Development_Environment](10_Development_Environment%20366d097bd4f78035ba4aef5e47b56378.md)  | 開発環境 |

---