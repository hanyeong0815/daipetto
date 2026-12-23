# Task: remove hospital features, replace the web app with Flutter

- Task ID: 2026-12-23-app-refocus
- Coordinator: main session
- Status: IMPLEMENTED, reviewed and tested; commit and push approved by the user (2026-12-23)
- User request (2026-12-23): hospital registration/reservation only works with many partner hospitals, so remove every hospital feature; an app-shaped web app is a contradiction, so move the client to Flutter. Implement now, with subagent coding, testing and review.
- Branch: `refactor/app/remove-hospital-flutter`, from `f5fba8c` plus uncommitted earlier work
- Pre-task snapshot: `refs/snapshots/2026-12-23-before` (local git tree, not a commit)
- Not authorized: commit, push. The user approves those.

## Part A — hospital removal (Spring)

| ID | Expected result |
|---|---|
| A-01 | No hospital, business-hours, schedule, reservation or hospital-admin endpoint, class, test or scheduler remains. Removed URLs return 404 COMMON-001 |
| A-02 | `V16__remove_hospital_features.sql` works both on an empty DB (V1..V16) and on a DB holding V15 data. V1..V15 stay byte-identical (Flyway checksums) |
| A-03 | V16 deletes reservation notifications, drops `notifications.reservation_id`, drops hospital_admins, reservations, hospital_schedules, hospital_business_hours, hospitals (FK order), and demotes `ROLE_HOSPITAL_ADMIN` users to `ROLE_USER` |
| A-04 | `Role` = ROLE_USER, ROLE_SYSTEM_ADMIN. `NotificationType` = VACCINATION. Changing a role to ROLE_HOSPITAL_ADMIN returns 400 VALIDATION-001 |
| A-05 | Pets, health records, vaccinations + reminder, notifications, admin users, analysis relay behave exactly as before |
| A-06 | `./gradlew clean test` passes |

## Part B — Flutter app (`app/`)

| ID | Expected result |
|---|---|
| B-01 | `app/` is a Flutter project for Android and iOS only: package `daipetto`, application/bundle id `com.daipetto.app` |
| B-02 | Screens: SC-001 login, SC-002 register, SC-003 dashboard, SC-004 pet list, SC-005 pet form (create/edit), SC-006 pet detail, SC-007 health records, SC-012 notifications, SC-015 user management (system admin only), SC-016 vaccinations. Same behavior as the React screens minus hospital content |
| B-03 | Access token in memory only; refresh token in the platform secure store. One refresh at a time; waiting requests are all settled; a refresh failure logs out; a refresh response from an old session is ignored |
| B-04 | User-specific state never survives logout or an account change |
| B-05 | "Today" is JST regardless of the device time zone |
| B-06 | HTTP cleartext is allowed only in debug builds; the release build has no cleartext permission and needs `--dart-define=API_BASE_URL` |
| B-07 | Every screen has loading, error with retry, and empty states; server `message` is shown for API errors |
| B-08 | `flutter analyze` is clean, `flutter test` passes, `flutter build apk --debug` succeeds |
| B-09 | Analysis screens: weight chart, health score, next vaccination, using the existing `/api/v1/analysis` endpoints |

## Part C — retire React, sync documents

| ID | Expected result |
|---|---|
| C-01 | After B is accepted, `frontend/` and its Docker service are removed |
| C-02 | `docs/01`–`13`, README, TODO.md, AGENTS.md match the code |

## Exclusions

- Practice gap stays unimplemented: analysis `symptoms/summary` (FastAPI and Spring relay). The app must not call it.
- iOS cannot be built on this Windows machine.

## Decisions

- V16 drops tables instead of editing V4–V8: applied migrations must not change.
- HOSPITAL_ADMIN is demoted to USER (least privilege).
- Flutter stack: Riverpod (no codegen), go_router, dio, flutter_secure_storage. Refresh token moves from web storage to the platform secure store.
- Admin user management stays in the app because it is the only client.

## Decisions during the work (coordinator)

- The app offers all six server pet types; the React client offered three and would have overwritten the others on edit.
- The pet list shows no age: the list API has no birth date.
- A user suspended during use sees the session-expired message (the server answers AUTH-003 because the token is revoked); the suspension notice appears at the next login.
- PET-002 stays HTTP 401 on the server; the app refreshes the token only for authentication errors.
- Rate limiting (docs/09 §12-1) and hashed refresh tokens are deferred to TODO.md.
- Historical `.ai-collab/tasks/*` records keep their mentions of Codex and hospital features.

## Closure (2026-12-23)

| Part | Result |
|---|---|
| A | Spring 238 tests; V16 on empty and V15 databases; backend items 100 of 101 PASS, rate limit not implemented (TODO.md). REVIEW-001, 002, 005 |
| B | 143 unit and widget tests; 30 integration items and 17 device items on an Android emulator (API 34). REVIEW-003, 004, 006 |
| C | `frontend/`, its Compose service and CORS removed; docs/01-13, README, AGENTS.md, TODO.md updated |

Open: iOS build and check (Mac), physical device, Notion sync, items in TODO.md.

## Follow-up (2026-12-23): vulnerabilities cleared by upgrading, Mac guide

User request: fix vulnerabilities by version upgrades; the user does iOS on a MacBook, so check that no md file would mislead work there.

- Spring Boot 3.5.16 -> 4.2.1 (Framework 7.1.1, Security 7.2.1, Tomcat 11.0.30, Hibernate 7.4.18, Flyway 12, Jackson 3) and `opentelemetry-api>=1.45.2`. OSV scan: 203 packages, 0 vulnerable.
- One regression found and fixed: Jackson 3 rejects an omitted primitive boolean (`neutered`); `fail-on-null-for-primitives: false` keeps the contract.
- Checked: Spring 238 tests, pytest 38, backend items on real PostgreSQL 100 of 101 PASS (N2-21 not implemented), a database created by the old build starts on the new one, 84 requests compared between old and new servers. Only difference: characters after the JSON body now return 400 VALIDATION-001 (was 201); accepted.
- Not rerun: the Android integration test (the app did not change; it must run before 21:00 JST).
- SETUP.md §6 and app/README.md describe the Mac work.
