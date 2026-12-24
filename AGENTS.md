# Daipetto — shared project policy

Pet health management app. Portfolio for a backend job search in Japan: consistency between documents and implementation is itself a showcased skill.

Last updated: 2026-12-24. The numbered product docs in `docs/` define intended behavior; the code defines actual behavior. Report a mismatch instead of silently picking one.

## 1. Areas

| Dir | Stack | IDE |
|---|---|---|
| `app/` | Flutter (Android, iOS) / Riverpod / go_router / dio / flutter_secure_storage | VSCode |
| `spring-api/` | Java 17 / Spring Boot 4 (Jackson 3, `tools.jackson`) / Spring Security / JPA / Flyway / MapStruct | IntelliJ |
| `analysis-api/` | Python 3.12 / FastAPI / psycopg 3 — internal read-only analysis API behind Spring | VSCode |
| `docs/` | 13 design docs, Japanese | — |

The app calls Spring only. Spring authenticates, checks ownership and relays analysis requests to `/internal/v1` with `X-Internal-Api-Key`.

## 2. Language

| Target | Language |
|---|---|
| Replies to the user | Korean |
| `docs/`, TODO.md, README, code comments (keep minimal), API error messages, `@DisplayName` | Japanese |
| App UI text | Japanese (default) and Korean; every new text goes into both `app/lib/l10n/app_ja.arb` and `app_ko.arb` |
| Code identifiers, test method names, commit messages, AGENTS.md, CLAUDE.md, `.ai-collab/` | English |

## 3. Spring architecture (fixed)

```
Controller → UseCase interface → UseCase Service → Domain model
→ Repository Port → Persistence Adapter → MapStruct Mapper ↔ JPA Entity
→ JpaRepository → PostgreSQL
```

Packages under `spring-api/src/main/java/koh/portfolio/springapi/`:

```
common/          exception, response (ApiResponse), time (ServerTime)
domain/{X}/      model / exception / port
application/{X}/ dto / usecase / service
infrastructure/  mapper, persistence/{X}, client, scheduler, security
presentation/{X}/ controllers
```

1. Domain never depends on JPA. Domain ↔ Entity conversion only via MapStruct (`DomainEntityMapper<DOMAIN, ENTITY>`).
2. UseCase = interface, Service = implementation. A simple domain may implement several UseCases in one Service; state-changing operations with their own rules get one Service each (see `application/vaccination/service`).
3. Business errors: domain `ErrorCode` enum (`code()`, not `name()`) + `CustomException` + `Preconditions.validate(...)`. All responses use `ApiResponse`.
4. `userId` comes from `Authentication.getPrincipal()` as `Long`, never from a request DTO.
5. **Never persist an update by `save()`-ing a previously read entity.** Use an explicit `@Modifying` query that writes only the columns the operation owns, put its precondition in the `WHERE` (`deleted_at IS NULL`, expected status, owner), and treat 0 affected rows as not-found or conflict. A full save silently undoes concurrent changes (docs/12 §3-12). `save()` is for inserts. When a partial update fills unsent fields from the read row, read it with `findByIdForUpdate` (`PESSIMISTIC_WRITE`).
6. Role checks via `@PreAuthorize("hasAuthority('ROLE_...')")`; SecurityConfig only guarantees `authenticated()`.
7. Owner checks use `Preconditions.validate` (see `UpdatePetService`).
8. State transitions are Domain methods that return a new instance (see `Vaccination.complete()`). Domain Lombok: `@Getter` and constructors only.
9. Auth: access token 30 min, refresh token 14 days, rotated on every use (the previous token is accepted again only while its replacement is unused, docs/09 §3-5), one active refresh token per user, stored in PostgreSQL as a SHA-256 hash only. Login, refresh, logout and suspension take the user row lock (`UserRepository.lockForSessionUpdate`) before touching tokens (docs/12 §3-11). Withdrawal, pet creation and deletion, health record creation, vaccination creation and reschedule, and the reminder job take the same lock; take it before pet, record or vaccination rows, and in ascending ID order when locking several users. Withdrawal anonymizes and keeps data (`users.deleted_at`, docs/06 §6). `JwtAuthenticationFilter` loads the user on every request, so suspension and role changes apply at once (docs/09 §3-5).

## 4. API

Success: `{"success": true, "data": {}}`
Error: `{"success": false, "data": null, "code": "AUTH-001", "message": "認証に失敗しました。"}`

New codes follow `{DOMAIN}-{seq}`; `{DOMAIN}-999` is the domain default. Response datetimes are JST with offset.

## 5. ErrorCodes

| Code | Meaning | HTTP |
|---|---|---|
| AUTH-001 | 認証失敗 | 401 |
| AUTH-002 | 利用停止中アカウント | 403 |
| AUTH-003 | 無効なRefresh Token | 401 |
| AUTH-004 | 期限切れRefresh Token | 401 |
| AUTH-005 | アクセス権限なし | 403 |
| AUTH-006 | 非サポートToken | 401 |
| AUTH-007 | 会員登録・ログイン・再発行・退会時のパスワード確認の回数超過（docs/09 §12-1） | 429 |
| USER-001 | 重複メール | 409 |
| USER-002 | 入力バリデーション（定義のみ・未使用） | 400 |
| USER-003 | 存在しないユーザー | 404 |
| USER-004 | 利用停止中ユーザー | 403 |
| USER-005 | 自分自身の停止・停止解除・権限変更 | 400 |
| USER-006 | 退会時のパスワード不一致 | 400 |
| USER-007 | システム管理者は退会できない | 409 |
| PET-001 | 存在しないペット | 404 |
| PET-002 | 飼い主不一致 | 401 |
| HEALTH-001 | 存在しない健康記録 | 404 |
| HEALTH-002 | 存在しないペット / 他ユーザーのペット | 403 |
| NOTIFICATION-001 | 存在しない通知 | 404 |
| NOTIFICATION-002 | 受信者本人でない | 403 |
| VACCINATION-001 | 存在しないワクチン接種予定 | 404 |
| VACCINATION-002 | 存在しないペット / 他ユーザーのペット | 403 |
| VACCINATION-003 | 不正な状態遷移（同時実行で負けた側を含む） | 409 |
| ANALYSIS-001 | 存在しない・削除済み・他ユーザーのペットの分析 | 403 |
| ANALYSIS-002 | 分析期間の前後不正（from > to） | 400 |
| ANALYSIS-003 | 分析APIに接続できない・エラー応答・読めない応答 | 503 |
| INTERNAL-001 | analysis-api のみ: `X-Internal-Api-Key` の不足・不一致（キー未設定なら全拒否） | 401 |
| VALIDATION-001 | 入力エラー、読めないJSON、不正なパラメータ | 400 |
| COMMON-001 / 002 / 003 | 存在しないURL / 許可されていないメソッド / 非対応Content-Type | 404 / 405 / 415 |
| SERVER-001 | 想定外の例外 | 500 |

## 6. Enums and state transitions

| Target | Values |
|---|---|
| Role | ROLE_USER / ROLE_SYSTEM_ADMIN |
| users.status | ACTIVE / SUSPENDED |
| vaccinations.status | SCHEDULED / COMPLETED / CANCELLED |
| NotificationType | VACCINATION |

Vaccination transitions are enforced in the Domain model; allowed transitions are in docs/08.

## 7. DB / Flyway

- Schema changes only via Flyway. Never edit an applied migration. Logical delete (`deleted_at`) is the default, and it erases user-entered text in the same transaction (docs/06 §6).
- Next number: one above the highest in `spring-api/src/main/resources/db/migration/`; check every branch for collisions first.
- V4–V8 and V15 created the former hospital features; V16 drops them.

## 8. Tests

- Spring: `./gradlew clean test` in `spring-api/`. Use `@MockitoBean`, not `@MockBean`. Principal is `Long`: `new UsernamePasswordAuthenticationToken(1L, null, authorities)`. Details are in the `spring-test` skill.
- Analysis API: `<venv python> -m pytest` in `analysis-api/` (`.venv/Scripts/python` on Windows, `.venv/bin/python` on macOS).
- App: `flutter analyze` and `flutter test` in `app/`.
- Mocked repositories and H2 prove neither PostgreSQL behavior nor concurrency (docs/12 §3-10, §3-11). Check those on a scratch PostgreSQL (SETUP §4).
- The full unit-test package of 2026-10-23 lives only in the ignored local folder `test/` (user decision).

## 9. Environment

| Item | Value |
|---|---|
| Versions | `spring-api/build.gradle`, `app/pubspec.yaml`, `analysis-api/requirements*.txt`, `docker-compose.yml`; documented in docs/10 |
| Ports | spring 8080 / analysis-api 8000 / postgres 5432 |
| Time zone | JST (`Asia/Tokyo`) everywhere. Every component computes "today" in JST explicitly, never from the device or container default |
| Start | `docker compose up -d postgres analysis-api` → `./gradlew bootRun --args='--spring.profiles.active=local'` in `spring-api/` / `flutter run` in `app/` |
| App API URL | `--dart-define=API_BASE_URL=...`; debug default `http://10.0.2.2:8080` on Android (emulator), `http://localhost:8080` on iOS (simulator). Release requires https |

## 10. Status

- Hospital features and the React web app are gone; the Flutter app is the only client (user decision 2026-12-23, `.ai-collab/tasks/2026-12-23-app-refocus/`). Only the iOS check on the user's MacBook is open.
- **Practice gap (do not implement unless asked):** analysis `symptoms/summary`, both the FastAPI endpoint and the Spring relay (docs/07 §7-3).
- Open work: TODO.md. History: `.ai-collab/tasks/`.

## 11. Workflow

1. **Practice gaps:** when adding a new domain, leave 1–2 features for the user to write, preferably a write operation with a similar pattern to copy. Leave the feature out entirely (no route, use case or stub), record it in TODO.md with the reference implementation, and mark its docs heading 「（未実装）」. Ask which ones when it is not obvious.
2. **Doc sync:** after an implementation change, update TODO.md → affected `docs/` → §5–§10 of this file (`docs-sync` skill).
3. Skill bodies live in `.agents/skills/`; `.claude/skills/` holds short entry points to them.
4. `docs/` file names carry Notion hashes: find them by prefix (`docs/07_API_Design*.md`). `docs/` is the source of truth for the Notion mirror; sync only changed pages (SETUP §5).

## 12. docs/ index

| Doc | Update when |
|---|---|
| 01 Project_Overview | purpose or scope changes |
| 02 Requirement_Definition | features change |
| 03 Business_Flow | flows change |
| 04 System_Architecture | architecture decisions |
| 05 Screen_Design | screens change |
| 06 ERD | **any DB change** |
| 07 API_Design | **any API or ErrorCode change** |
| 08 State_Design | **any status or transition change** |
| 09 Security_Design | auth, authorization, data protection |
| 10 Development_Environment | versions, Docker, tools |
| 11 Test_Strategy | test scenarios |
| 12 Trouble_Shooting | solved incidents worth keeping |
| 13 Retrospective | as needed |

Docs keep Status "Draft" by design. `pets.image_url` is designed but not implemented (docs/06 §8).
