# 09_Security_Design

# **セキュリティ設計書**

## **ドキュメント情報**

| **項目** | **内容** |
| --- | --- |
| Project | 大ペット（だいペット） |
| Document | Security Design |
| Author | Koh Hanyeong |
| Status | Draft |
| Updated | 2026-12-24 |

---

# **1. セキュリティ設計概要**

本ドキュメントでは、「大ペット」におけるセキュリティ設計方針を定義する。

本システムでは以下のセキュリティ対策を実施する。

- JWT認証
- Role Based Authorization
- Password暗号化
- Refresh Token管理
- HTTPS通信
- モバイルアプリのToken保護
- CORS制御
- 入力値Validation
- SQL Injection対策
- XSS対策
- CSRF対策
- Logging監査（監査ログは未実装）
- Rate Limit対策

---

# **2. セキュリティアーキテクチャ**

```mermaid
flowchart TB

	A["Mobile App<br/>Flutter"]

	B["Spring Boot API"]

	C["Analysis API（FastAPI）"]

	D["PostgreSQL"]

	E["JWT Authentication"]

	F["Spring Security"]

	G["Role Authorization"]

	H["Refresh Token DB"]

	A --> B

	B --> E

	E --> F

	F --> G

	B --> D

	B --> H

	B --> C
```

---

# **3. 認証設計**

# **3-1. 認証方式**

JWT Bearer Authenticationを利用する。

```
Authorization: Bearer {access_token}
```

---

# **3-2. Token構成**

| **Token** | **用途** | **保存場所** | **送受信方式** |
| --- | --- | --- | --- |
| Access Token | API認証 | アプリのメモリのみ | Authorization Header (Bearer) |
| Refresh Token | Token再発行 | 端末の安全な保存領域（Android: Keystore ベース、iOS: Keychain。flutter_secure_storage） | Request Body / Response Body |

アプリはブラウザではなく Cookie を使わないため、Refresh Token は Request Body / Response Body で送受信する。

## **クライアント側の保護（`app/`）**

| **項目** | **方針** |
| --- | --- |
| Access Token | メモリにだけ持ち、端末に保存しない |
| Refresh Token | 安全な保存領域にだけ保存する |
| Android バックアップ | 無効（`android:allowBackup="false"`）。Android 12以降の端末間転送も `dataExtractionRules` で除外 |
| 平文HTTP | debug ビルドだけ許可（ローカルの API 接続用） |
| release / profile ビルド | API の URL は https を必須とする。Dart の通信は Android / iOS の平文通信制限の対象外のため、アプリ側でも確認する |
| ログ | Token を出力しない |
| ログアウト | 端末の Token を先に消し、サーバーの失効は裏で行う。次のログインは最大5秒待つ |

既知の制約（ログアウト）:

- サーバーのログアウトは、Refresh Token 単位ではなくユーザーの全 Token を失効させる。送信済みのログアウトが同じユーザーの新しいログインより後に処理されると、Access Token の期限切れ後に再ログインが必要になる。
- 通信できない状態でログアウトした場合や、5秒の待ち時間を過ぎた場合、サーバー側の Refresh Token は有効期限まで残ることがある（端末からは削除済み）。
- どちらも、Refresh Token を指定して失効させる API にすれば解消できる。

## **Claim構成**

| **Token** | **Claim** |
| --- | --- |
| Access Token | `sub`（userId） / `email` / `role` / `type=access` / `iat` / `exp` |
| Refresh Token | `jti`（発行ごとのUUID） / `sub`（userId） / `type=refresh` / `iat` / `exp` |

`type` claimでTokenの用途を区別する。`JwtAuthenticationFilter`は`type=access`かつ`role`を持つTokenのみ認証情報を設定し、それ以外（Refresh Tokenを含む）は認証せずに次のフィルターへ進める（結果として401 AUTH-001）。

`jti`が無いと`iat`/`exp`が秒単位のため、同一ユーザーが同一秒に再発行したRefresh Tokenが同一文字列となり`refresh_tokens.token`のUNIQUE制約に衝突する。発行ごとにUUIDを付与して回避する。

---

# **3-3. Token有効期限**

| **Token** | **有効期限** |
| --- | --- |
| Access Token | 30分 |
| Refresh Token | 14日 |

---

# **3-4. Refresh Token管理**

Refresh TokenはDBで管理する。

対象テーブル:

```
refresh_tokens
```

DBには発行した文字列ではなく SHA-256（hex）だけを保存する（`RefreshTokenPersistenceAdapter`、`V17`）。DBの内容が漏れても、Tokenとして使えない。Tokenは署名付きの推測できない値のため、ソルトや低速なハッシュは使わない。

---

# **3-5. Refresh Token失効条件**

| **条件** | **内容** |
| --- | --- |
| Logout | revoked=true |
| Token再発行 | 旧Token失効（後続Tokenが未使用の間だけ再送を受け付ける） |
| 有効期限超過 | 使用不可 |
| ユーザー停止（管理者、`07_API_Design` §11-4） | 対象ユーザーの全Token失効 |
| 退会（`07_API_Design` §4-3） | 本人の全Tokenを行ごと削除 |

再発行時の失効は`UPDATE ... WHERE token = ? AND revoked = false`の条件付きUPDATEで行い、**更新件数が1件の呼び出しのみ**が後続Tokenを発行できる。ログアウト後や、後続Tokenを使った後の再利用は0件更新となりAUTH-003を返す。

**再送の扱い（2026-12-25）:** 再発行の応答が届く前に通信が切れるか、新しいTokenを保存する前にアプリが終了すると、端末には失効済みの旧Tokenしか残らない。そのまま拒否すると、利用者は理由なく再ログインを求められる。そこで、後続Tokenに置き換えたTokenのid（`replaced_token_id`）を記録し、その後続がまだ有効（未使用）なら旧Tokenを受け付ける。このとき届かなかった後続Tokenを失効させてから発行し直すため、有効なRefresh Tokenは常に1本のまま。

- ログアウト・別のログイン・利用停止・退会の後は、後続Tokenも失効（削除）しているので受け付けない
- 時間の制限は付けない。アプリが終了した場合、次に開くのが翌日以降のこともあるため。旧Token自体の有効期限は確認する
- 代償（Tokenは端末の安全な保存領域とHTTPSの中だけにあるため、使いやすさを優先した）
  - 旧Tokenは、後続Tokenが次の再発行に使われるまで使える。盗まれた旧Tokenがその間に使われると、本人の後続Tokenが失効し、本人は次の再発行で再ログインになる
  - 盗んだ側が先に再発行した場合、本人の再発行は再送として成功し、再ログインを求められない。以前は本人が拒否されて異変に気づけた。盗んだ側の後続Tokenは失効するが、発行済みのAccess Tokenは最長30分使え、本人が新しいTokenを使うまでは同じ旧Tokenで再発行できる
- 既知の制約: 時間切れになった再発行の要求が、再試行より後に処理されると、届いたTokenが失効して次の再発行で再ログインになる。まれで、サーバーは本物の再送と区別できない

さらに、ログイン・再発行・ログアウトはいずれも**対象ユーザー行を`SELECT ... FOR NO KEY UPDATE`で排他取得してから**Tokenを操作する。これが無いと、再発行が旧Tokenを失効させて後続Tokenをinsertする間に、ログイン／ログアウトの一括revoke（`WHERE user_id = ? AND revoked = false`）が走り、後続Tokenをスナップショットから取りこぼす。結果としてログアウト成功後もセッションが生き残る、あるいは有効なRefresh Tokenが2本残る（`docs/12` §3-11）。ユーザー単位の直列化により「有効なRefresh Tokenは1ユーザー1本」の不変条件が3操作すべてで保たれる。

Access Token自体は失効リストを持たないが、認証フィルター（`JwtAuthenticationFilter`）が**リクエストごとにユーザーの現在の状態と権限をDBから確認**する。停止中・論理削除済み・存在しないユーザーは有効なAccess Tokenでも認証せず（401）、権限はTokenの`role`ではなく現在の値を使う。これにより管理者による停止・権限変更は、Tokenの残り有効期限（最長30分）を待たず次のリクエストから反映される（`08_State_Design` §3-4「API利用不可」）。代償として認証付きリクエストごとに主キー検索が1回増える。 ログインは排他取得後に状態をDBから読み直し（同じトランザクションで読み込み済みのUserはキャッシュのため列を直接読む）、最初の読み取り後に停止が確定していた場合はAUTH-002でTokenを発行しない。

---

# **3-6. 認証フロー**

```mermaid
sequenceDiagram

	participant User

	participant App

	participant SpringBoot

	participant DB

	User->>App: Login

	App->>SpringBoot: POST /auth/login

	SpringBoot->>DB: User検索

	DB-->>SpringBoot: User情報

	SpringBoot-->>App: AccessToken + RefreshToken

	App->>SpringBoot: API Request

	SpringBoot->>SpringBoot: JWT検証

	SpringBoot-->>App: Response
```

ログインは利用停止の確認より先にパスワードを照合し、AUTH-002（利用停止中）はパスワードが正しい場合にだけ返す。存在しないメールアドレスでも同じ量のBCrypt計算を行い、応答内容と応答時間からアカウントの有無や状態が分からないようにする。

---

# **4. Authorization設計**

# **4-1. 認可方式**

Role Based Authorizationを採用する。

---

# **4-2. Role一覧**

| **Role** | **説明** |
| --- | --- |
| ROLE_USER | 一般利用者 |
| ROLE_SYSTEM_ADMIN | システム管理者 |

---

# **4-3. 権限制御対象**

| **API** | **ROLE_USER** | **ROLE_SYSTEM_ADMIN** |
| --- | --- | --- |
| ペット登録 | ○ | ○ |
| ユーザー管理 | × | ○ |

詳細は`07_API_Design` §14。ペット・健康記録・ワクチン接種予定・通知は、Roleに加えて所有者チェックを行う。

---

# **4-5. 病院所属チェック（廃止）**

病院機能の廃止（2026-12-23）により欠番。

---

# **4-6. 分析API（FastAPI）の認証**

| **項目** | **内容** |
| --- | --- |
| 経路 | アプリ → Spring（JWT認証・ペットの所有者チェック）→ 分析APIの内部API（07 §7-5） |
| 分析APIの認証 | `X-Internal-Api-Key` ヘッダーを環境変数 `INTERNAL_API_KEY` と定数時間比較（`hmac.compare_digest`）。不一致・未送信は 401（INTERNAL-001）。キーが未設定なら全て拒否する |
| ユーザー認証 | 分析APIは JWT を扱わない。利用者の認証・認可は Spring だけが行う |
| DB | Spring と同じDBを読み取りのみで参照する（接続時に `default_transaction_read_only=on` を指定し、DB側でも書き込みを禁止。テーブルは作らない） |
| CORS | 分析APIはブラウザから呼ばれないため CORS を設定しない |
| エラー応答 | 存在しないURL・想定外の例外も共通エラー形式で返し、トレースバックはサーバー（uvicorn）のログにだけ出す。API文書（`/docs`・`/openapi.json`）は公開しない |
| 公開範囲 | 本番では分析APIのポートを外部に公開しない（ローカルの Docker Compose では、起動した PC からだけ 8000 に接続できる） |

---

# **4-4. Spring Security設定方針**

```mermaid
flowchart LR

	A["Request"]

	B["JWT Filter"]

	C["Authentication"]

	D["Authorization"]

	E["Controller"]

	A --> B --> C --> D --> E
```

---

# **5. Password管理**

# **5-1. Password暗号化**

BCryptを利用する。

```java
BCryptPasswordEncoder
```

---

# **5-2. Passwordポリシー**

| **項目** | **内容** |
| --- | --- |
| 文字数 | 8〜100文字 |
| UTF-8バイト数 | 72バイト以内（BCryptが扱える上限） |
| 英数字混在 | 必須（英字と数字の両方） |
| 平文保存 | 禁止 |

---

# **5-3. Password保存方針**

| **項目** | **内容** |
| --- | --- |
| DB保存 | Hash化 |
| ログ出力 | 禁止 |
| API Response | 禁止 |

---

# **6. HTTPS設計**

# **6-1. HTTPS必須化**

本番環境ではHTTPS通信を必須とする。

Spring API は Spring Security の既定のレスポンスヘッダー（`X-Content-Type-Options`、`X-Frame-Options`、`Cache-Control` など。HSTS は HTTPS のリクエストのみ）を付ける。

---

# **6-2. Cookie設定**

Cookie は使わない（Token は Authorization Header と Request Body で送る）。

---

# **7. CORS設計**

CORS はブラウザの仕組みで、ネイティブアプリからの通信には適用されない。クライアントはモバイルアプリだけなので、Spring API は CORS を許可しない（設定なし）。ブラウザ上の別オリジンのページからは応答を読み取れない。

Webクライアントを追加する場合は、そのオリジンだけを明示的に許可する。

---

# **8. CSRF対策**

# **8-1. CSRF方針**

JWT認証を利用するため、Spring Security標準CSRFは無効化する。

---

# **8-2. Refresh Token送受信方式**

Refresh TokenはRequest Body / Response Bodyで送受信する。認証情報を Cookie で自動送信しないため、CSRFの対象にならない。

---

# **9. XSS対策**

# **9-1. 対策方針**

| **対策** | **内容** |
| --- | --- |
| Flutter の Text 表示 | 文字列を HTML として解釈しない |
| WebView | 使わない |

---

# **9-2. 禁止事項**

- HTML直接保存
- Script Tag許可

---

# **10. SQL Injection対策**

# **10-1. Spring Boot**

JPA Parameter Bindingを利用する。

---

# **10-2. Analysis API（FastAPI）**

psycopg のパラメータバインディング（`%s`）を利用する。

---

# **10-3. 禁止事項**

- String連結SQL
- Native Query乱用

---

# **11. Validation設計**

# **11-1. Backend Validation**

Spring Validationを利用する。

```java
@Valid
@NotNull
@Size
@Email
```

---

# **11-2. Validation対象**

| **項目** | **条件** |
| --- | --- |
| Email | RFC形式・255文字以内 |
| Password | 8〜100文字・72バイト以内・英字と数字を含む |
| Pet Name | 50文字以内 |
| Memo | 1000文字以内 |

---

# **11-3. Frontend Validation**

Flutter の Form Validation を実施する。

---

# **12. Rate Limit設計**

# **12-1. Rate Limit対象**

`AuthRateLimiter` が1分ごとに数え、上限を超えた要求は処理せずに 429（AUTH-007）を返す。成功した要求も数える。

| **対象** | **単位** | **上限** |
| --- | --- | --- |
| Login API | 接続元IP + メールアドレス | 5回 / 1分 |
| 会員登録API | 接続元IP（IPv6 は /64） | 5回 / 1分 |
| 会員登録API・Login API・Refresh API の合計 | 接続元IP（IPv6 は /64） | 30回 / 1分 |
| 退会API（パスワード確認） | ユーザーID | 5回 / 1分 |

- 携帯回線では多数の利用者が同じIPを共有するため、ログインはIPだけの厳しい制限にはしない。会員登録は回ごとに違うメールアドレスを使えるため、IPだけで数える。入力検証（400）で終わった要求は数えない。
- メールアドレスだけで数えると、他人が本人のログインを止められるため、必ずIPと組み合わせる。
- 回数はプロセス内で数える。Spring を複数台にするときは Redis などの共有の場所へ移す。1分の区切りをまたぐと、短時間に最大2倍まで通る。
- リバースプロキシの後ろに置くときは `server.forward-headers-strategy=native` を設定し、信頼するプロキシからの `X-Forwarded-For` だけを使う。設定しないと、全員が同じIPとして数えられる。`framework` は利用者が送った値を使うことがあり、制限を回避されるおそれがあるため使わない。
- IPアドレスとメールアドレスはメモリの中だけに置き、要求が無くても1分ごとに古い分を消す（長くても2分以内）。プライバシーポリシーの保存期間はこの動作を前提にしているため、変えるときは文面も変える。
- 退会は認証済みの本人の要求なので、ユーザーIDだけで数え、IPの合計には含めない。
- 上限は `AUTH_RATE_LIMIT_PER_ACCOUNT`・`AUTH_RATE_LIMIT_PER_IP` で変更できる（連続ログインを行う検証用）。

---

# **12-2. 異常検知（未実装）**

以下を将来の監視対象とする。

- Login連続失敗
- Token異常利用

---

# **13. Logging・監査設計**

# **13-1. 監査ログ対象（未実装）**

現在は業務エラー（ログイン失敗を含む）がエラーコードとともに WARN ログに出るだけで、成功や状態変更の記録、操作したユーザーの記録はない。

| **対象** | **内容** |
| --- | --- |
| Login | 認証成功/失敗 |
| Vaccination | 状態変更 |
| User Status | 停止/復旧 |

---

# **13-2. ログ禁止情報**

- Password
- JWT全文
- Refresh Token全文
- 個人情報全文

---

# **13-3. Error Logging**

```mermaid
flowchart TB

	A["Exception"]

	B["Global Exception Handler"]

	C["Error Logging"]

	D["API Response"]

	A --> B --> C --> D
```

---

# **14. ファイルUploadセキュリティ**

# **14-1. 対象（未実装）**

ペット画像Upload

---

# **14-2. 制限**

| **項目** | **内容** |
| --- | --- |
| 拡張子 | jpg/png/webp |
| 最大サイズ | 5MB |
| MIME Type検証 | 必須 |

---

# **14-3. 保存方針**

| **項目** | **内容** |
| --- | --- |
| Local保存 | 禁止 |
| Object Storage | 利用 |
| URL保存 | DB保存 |

---

# **15. Schedulerセキュリティ**

# **15-1. Scheduler対象**

| **Scheduler** | **用途** |
| --- | --- |
| ワクチン通知 | 通知生成 |

---

# **15-2. 制御方針**

| **項目** | **内容** |
| --- | --- |
| 重複通知防止 | 必須 |
| Transaction管理 | 必須 |
| Error Logging | 必須 |

---

# **16. DBセキュリティ**

# **16-1. DB接続**

| **項目** | **内容** |
| --- | --- |
| ORM | JPA / psycopg（パラメータバインディング） |
| DB User権限 | 最小権限（デプロイ時の要件、未実装） |
| Root接続 | 禁止（デプロイ時の要件、未実装） |

`docker-compose.yml` はローカル開発専用で、現在は Spring API と分析APIがスーパーユーザー（`POSTGRES_USER`）で接続する。デプロイ時はサービスごとに最小権限のDBロールを作る。

---

# **16-2. 論理削除**

履歴と統計のために行を残す論理削除を採用する。ただし、不要になった個人情報を残さないため、入力された名前と文章（ペット名・品種・マイクロチップ番号・症状・メモ・ワクチン名・通知）は削除と同時に消す（値は `06_ERD` §6）。

ペットの削除はユーザー行の排他取得で登録・再登録・リマインダー送信と直列化し、記録と予定も論理削除する。これにより、同時の部分更新が消した文章を書き戻すことはない。

---

# **16-3. 退会時の匿名化**

退会（`07_API_Design` §4-3）では、本人を特定できる値（メールアドレス・ニックネーム・パスワード・ペット名・品種・マイクロチップ番号・症状・メモ・ワクチン名・通知）を消し、残りを匿名データとして保存する（値は `06_ERD` §6）。

退会、ログイン・再発行、ペットの登録と削除、健康記録の登録（`HealthRecordService`）、接種予定の登録（`VaccinationService`）・再登録（`RescheduleVaccinationService`）、リマインダー送信はユーザー行の排他取得（`SELECT ... FOR NO KEY UPDATE`）で直列化する。

---

# **17. Docker Security**

# **17-1. Container構成**

| **Container** | **用途** |
| --- | --- |
| spring-api | Spring Boot |
| analysis-api | FastAPI |
| postgres | PostgreSQL |

---

# **17-2. Security方針**

| **項目** | **内容** |
| --- | --- |
| 不要Port公開 | 禁止（デプロイ時の要件、未実装） |
| ENV直書き | 禁止 |
| Secret管理 | .env利用 |

`docker-compose.yml` はローカル開発専用で、現在は PostgreSQL の 5432 と分析APIの 8000 は、起動した PC からだけ接続できる（`127.0.0.1` と `[::1]`）。デプロイ時は内部サービスのポートを公開しない。

---

# **18. エラーレスポンス設計**

## **Response形式**

```json
{
  "success": false,
  "data": null,
  "code": "AUTH-001",
  "message": "認証に失敗しました。"
}
```

---

# **19. セキュリティ監視対象（未実装）**

| **対象** | **内容** |
| --- | --- |
| Login Fail | 異常認証 |
| API Error | 500監視 |
| Scheduler Error | 通知異常 |
| DB Error | 接続異常 |

---

# **20. 設計上考慮事項**

## **Access Token短期化**

Access Tokenは短期有効期限とし、漏洩リスクを低減する。

---

## **Refresh Token DB管理**

強制Logout、Token失効制御を可能にするためDB管理する。

---

## **状態遷移保護**

状態変更APIはRole権限および状態遷移ルールで制御する。

---

## **API責務分離**

認証・健康管理などの業務APIはSpring Boot、分析系APIはFastAPIで管理する。

---

# **21. 今後追加予定セキュリティ**

| **項目** | **内容** |
| --- | --- |
| MFA | 二段階認証 |
| WAF | Web Application Firewall |
| API Gateway | Rate Limit強化 |
| Redis Blacklist | JWT失効管理 |
| Security Header | CSP の設定 |

---

# **22. 依存ライブラリの脆弱性管理**

| **項目** | **内容** |
| --- | --- |
| 確認方法 | リポジトリ直下で `node scripts/osv-scan.mjs`。Spring の runtimeClasspath、分析APIの Python 環境、アプリの `app/pubspec.lock` を OSV（osv.dev）で照合する。送るのは公開パッケージの名前とバージョンだけ |
| 実施時期 | 依存の追加・更新時、月1回、大きな脆弱性が報道されたとき |
| 更新方針 | 修正版のある最小のパッチ・マイナーへ上げる。公開から3日未満のバージョンは避ける（公開アカウント乗っ取り事例があるため） |
| Spring Boot | 4.2.1（2026-12-23 に 3.5.16 から移行。3.x の OSS サポートは 2026-06-30 で終了）。部品のバージョンは Spring Boot の管理に任せる。Spring Boot より先に部品の修正版が必要なときだけ `build.gradle` の `ext[...]` で上げる |

## **22-1. 2026-10-25 の対応**

| **対象** | **対応前** | **対応後** | **主な脆弱性** |
| --- | --- | --- | --- |
| Spring Boot（Framework / Security / Data Commons） | 3.3.13（6.1.21 / 6.3.10 / 3.3.13） | 3.5.16（6.2.19 / 6.5.11 / 3.5.13） | HTTPレスポンスヘッダーが出力されない場合がある（CVE-2026-22732、CRITICAL）、Spring MVC のパストラバーサル・DoS |
| Tomcat | 10.1.42 | 10.1.61 | 認証・認可の迂回（CVE-2026-43515・CVE-2026-65182・CVE-2026-68525 など、CRITICAL）、HTTPリクエストスマグリング |
| Jackson | 2.17.3 | 2.21.8 | PolymorphicTypeValidator の迂回、DoS |
| PostgreSQL JDBC | 42.7.7 | 42.7.14 | SCRAM 認証の DoS、チャネルバインディングのダウングレード |
| Logback / Log4j API | 1.5.18 / 2.23.1 | 1.5.34 / 2.25.5 | 逆シリアライズ、JSON 出力のエンコード |
| Docker イメージ | `python:3.12.10-slim`・`postgres:16.9` | `python:3.12.15-slim`・`postgres:16.15` | ベースイメージのセキュリティ更新 |

テストでは `@MockBean`（Boot 3.4 で非推奨・Boot 4 で削除）を `@MockitoBean` に置き換えた。

2026-12-23 に Tomcat を 10.1.62 へ上げた（CVE-2026-118028、RewriteValve の処理、CRITICAL。RewriteValve は使っていないため影響なしだが、修正版があるため更新）。

## **22-2. 2026-12-23 の対応**

修正版が 3.x に提供されない脆弱性があるため、Spring Boot 4 へ移行した。対応後の OSV の検出は0件。

| **対象** | **対応前** | **対応後** | **解消した脆弱性** |
| --- | --- | --- | --- |
| Spring Boot（Framework / Security） | 3.5.16（6.2.19 / 6.5.11） | 4.2.1（7.1.1 / 7.2.1） | CVE-2026-59414（末尾スラッシュによる認可の迂回、CRITICAL）、CVE-2026-47884（XsltView）、CVE-2026-47890（SSE）、CVE-2026-59281（EscapedErrors の XSS）、CVE-2026-47889（Jetty の SameSite） |
| Tomcat | 10.1.62 | 11.0.30 | （Spring Boot 4 の管理バージョン） |
| opentelemetry-api（FastAPI の推移的依存） | 1.45.1 | 1.45.2 以上（`requirements.txt` で下限を指定） | CVE-2026-126360（traceparent 解析の DoS） |

移行前も、5件の Spring の脆弱性はいずれも使っていない機能（`PathRequest`・`EndpointRequest`、XSLT ビュー、SSE、HTML 描画、Jetty）のもので、実際の影響はなかった。

## **22-3. 2026-12-25 の対応**

jjwt 0.12.6 に CVE-2026-142242（圧縮した JWE の展開量に上限が無く、メモリを使い切る。HIGH）が見つかった。最新の 0.13.0 も対象で、修正版はまだ無い。

- 影響: なし。`JwtProvider` は HMAC の検証鍵だけを設定していて JWE の復号鍵が無いため、JWE は展開の前に拒否する。署名付きの JWT も、署名の検証に成功した後でしか展開しない
- 対応: コードは変えない。圧縮方式をすべて無効にする設定も試したが、jjwt が空の一覧を認めず起動できない。JWE の復号鍵（`decryptWith`・`keyLocator`）を設定するときは、先にこの脆弱性を確認する
- 修正版が公開されたら更新する。それまで `scripts/osv-scan.mjs` はこの1件を報告する

