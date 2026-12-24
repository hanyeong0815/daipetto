# Test items: 2026-12-23-app-refocus (backend)

Scope: TASK.md Part A plus regression of every remaining Spring endpoint. Criterion `EX-01` = TASK.md practice-gap exclusion. Batch = ID prefix (S1, S2 simple; N1, N2, N3 standard); batches can run at the same time.

Items: S1 24, S2 19, N1 11, N2 24, N3 23; total 101 (N2-21 is not executed).

## Shared setup

- Script: `<scratchpad>/env/env.sh`, below `env.sh`. Commands: `role`, `db <name>`, `dropdb <name>`, `psql <db>` (SQL on stdin, `-At` output), `spring <port> <db> [analysisPort] [flywayTarget]`, `analysis <port> <db>`, `stop <port>`.
- The script uses its own scratch DB role and passes every variable explicitly. The jar runs from the scratchpad and analysis-api runs from a copy, so no `.env` is involved. Never read `.env` files.
- The coordinator freezes the source, builds the jar and starts the main servers: Spring 18081, analysis-api 18082, DB `daipetto_refocus`. Runners never stop them.
- Ports: N1 uses 18083, N3-21 uses 18084. Never 8080 or database `daipetto`. Runners stop only the 18083/18084 server they started. Only the coordinator runs cleanup (servers, scratch DBs, role, snapshots, logs).
- Gradle runs only in S2-01.
- Fixture JWT secret and internal key are in the script; use them at run time and never copy them into results. Do not record passwords or tokens.
- Each batch registers its own users with email prefix `<batch>-` (e.g. `n2-a-<ts>@example.com`) unless an item needs a specific email; never touch another batch's accounts. System admin `adm_s1` / `adm_s2` / `adm_n2`: register, then `UPDATE users SET role='ROLE_SYSTEM_ADMIN' WHERE email=...` for that account only.
- "200"/"201" responses also require `success=true`; errors require `success=false` with the code.
- Spring starts with `-Duser.timezone=Etc/GMT+12`, so "today is JST" fails if the JST setting breaks. This works only before 21:00 JST: run date items before then, and not across 00:00 or 09:00 JST (the reminder scheduler would add notifications).
- Reminder: no HTTP trigger, and the cron is fixed at 09:00 JST. Covered by the automated tests (S2-04, H2) and by N1-11 on real PostgreSQL.

## SEED (N1, on the V15 schema, explicit ids, then setval the identity sequences)

- Fill every NOT NULL column, including `reservations.reservation_datetime`, `notifications.title`/`message` and `refresh_tokens.token`/`expires_at`.
- users: 1 ROLE_SYSTEM_ADMIN; 2 ROLE_USER; 3 ROLE_HOSPITAL_ADMIN ACTIVE; 4 ROLE_USER SUSPENDED; 5 ROLE_HOSPITAL_ADMIN SUSPENDED with deleted_at. All updated_at = 2026-01-01 00:00; password = one bcrypt hash of the fixture password, made with `CREATE EXTENSION pgcrypto` and `crypt(..., gen_salt('bf',12))`.
- refresh_tokens: 1 active (user 2), 1 revoked (user 3). pets: 2 of user 2 (one deleted). health_records: 2. vaccinations: SCHEDULED (with reminded_date), COMPLETED, CANCELLED.
- hospitals: 2 (one SUSPENDED); hospital_business_hours: 2; hospital_schedules: 6 (one BLOCKED); hospital_admins: user 3 and user 5.
- reservations: one each REQUESTED, APPROVED, REJECTED, COMPLETED, CANCELLED (distinct schedules), plus one soft-deleted.
- notifications: 1 VACCINATION (vaccination_id set, unread); 2 VACCINATION read with read_at; 3 RESERVATION_APPROVED with reservation_id; 4 RESERVATION_REJECTED with reservation_id; 5 TREATMENT_COMPLETED with reservation_id; 6 TREATMENT_COMPLETED with reservation_id NULL; 7 RESERVATION_APPROVED with reservation_id NULL.

## Items

| ID | Criterion | Runner | Precondition | Steps | Expected result | Actual result | Verdict |
|---|---|---|---|---|---|---|---|
| S1-01 | A-01 | simple | user u1 token | GET /api/v1/hospitals and GET /api/v1/hospitals/1 with Bearer | 404, code COMMON-001, success=false (both) | see results/S1.md | PASS |
| S1-02 | A-01 | simple | u1 token | GET then POST /api/v1/hospitals/1/schedules; GET /api/v1/hospitals/1/business-hours | 404 COMMON-001 (all three, not 405) | see results/S1.md | PASS |
| S1-03 | A-01 | simple | u1 token | GET and POST /api/v1/reservations; PATCH /api/v1/reservations/1/cancel | 404 COMMON-001 (all) | see results/S1.md | PASS |
| S1-04 | A-01 | simple | system admin adm_s1 token | GET /api/v1/admin/reservations; PATCH /api/v1/admin/reservations/1/{approve,reject,complete}; GET and POST /api/v1/admin/hospitals; GET /api/v1/admin/hospitals/mine; POST /api/v1/admin/hospitals/1/{admins,business-hours,schedules,schedules/generate} | 404 COMMON-001 (all 11, not 405 or 403) | see results/S1.md | PASS |
| S1-05 | EX-01 | simple | u1 token, own pet | GET /api/v1/analysis/pets/{petId}/symptoms/summary (Spring); same path under /internal/v1 on analysis-api with X-Internal-Api-Key | 404 COMMON-001 (both) | see results/S1.md | PASS |
| S1-06 | A-05 | simple | none | POST /api/v1/users {email, password(8+, letters+digits), nickname} | 201, success=true, data.userId number; DB users row role=ROLE_USER, status=ACTIVE, password is a bcrypt hash (not the plain text) | see results/S1.md | PASS |
| S1-07 | A-05 | simple | S1-06 user | POST /api/v1/users with the same email | 409 USER-001; no second row | see results/S1.md | PASS |
| S1-08 | A-05 | simple | none | POST /api/v1/users: (a) email "abc" (b) password 7 chars (c) password 101 chars (d) nickname 51 chars (e) nickname "" (f) body {} | each 400 VALIDATION-001, no row inserted | see results/S1.md | PASS |
| S1-09 | A-05 | simple | none | POST /api/v1/users with password exactly 8 and exactly 72 ASCII chars (letters and digits), nickname exactly 50 chars; login with each | 201 (both); login 200 (both) | see results/S1.md | PASS |
| S1-10 | A-05 | simple | none | POST /api/v1/users, one violation at a time: password "abcdefgh"; "12345678"; 73 ASCII chars with letters and digits; "a1" + 24 Japanese characters (26 chars, 74 UTF-8 bytes) | each 400 VALIDATION-001 (docs/09 5-2), no row inserted | see results/S1.md | PASS |
| S1-11 | A-05 | simple | u1 | GET /api/v1/users/me | 200; data has userId, email, nickname, role="ROLE_USER", status="ACTIVE"; no password field | see results/S1.md | PASS |
| S1-12 | A-05 | simple | none | GET /api/v1/users/me: (a) no header (b) "Bearer garbage" (c) valid access token with the FIRST signature character changed (the last one carries unused bits) (d) expired access token signed with the fixture secret | 401 AUTH-001 (all) | see results/S1.md | PASS |
| S1-13 | A-05 | simple | u1 | POST /api/v1/auth/login correct credentials | 200; accessToken, refreshToken, role="ROLE_USER" | see results/S1.md | PASS |
| S1-14 | A-05 | simple | u1 | login with wrong password; login with unknown email; login as u1 with a 100-char password | 401 AUTH-001 (all, never 500), identical body; no refresh_tokens row added for u1 | see results/S1.md | PASS |
| S1-15 | A-05 | simple | u1 token | GET /api/v1/auth/login; POST /api/v1/pets with Content-Type text/plain; POST /api/v1/pets with body "{bad" | 405 COMMON-002; 415 COMMON-003; 400 VALIDATION-001 | see results/S1.md | PASS |
| S1-16 | A-05 | simple | u1 has two pets | GET /api/v1/pets | 200; data is an array of exactly own non-deleted pets with id, name, petType, weight, breed | see results/S1.md | PASS |
| S1-17 | A-05 | simple | fresh user | GET /api/v1/pets and GET /api/v1/notifications | 200, data=[] (both) | see results/S1.md | PASS |
| S1-18 | A-05 | simple | u1 | POST /api/v1/pets {name:"Momo",petType:"CAT"} only | 201 data.petId; GET detail: neutered=false; birthDate, gender, weight, breed, microchipNumber null; createdAt within 5 min of JST now, ends +09:00, no fraction of seconds | see results/S1.md | PASS |
| S1-19 | A-05 | simple | u1 | POST /api/v1/pets with name 50 chars, weight 999.99, breed 100 chars, microchipNumber 15 chars; then weight 0 | 201 (both). Name of 50 chars accepted (docs/07 5-3) | see results/S1.md | PASS |
| S1-20 | A-05 | simple | u1 | POST /api/v1/pets, one violation at a time: name "" ; name 51; petType missing; petType "FISH"; gender "X"; weight -0.01; weight 1000; weight 1.234; breed 101; microchipNumber 16; birthDate "2023-13-01" | each 400 VALIDATION-001; no row inserted | see results/S1.md | PASS |
| S1-21 | A-05 | simple | none | POST /api/v1/users with an email of 255 chars (local part 64; domain labels 63.63.58.com), then 256 chars (third label 59) | 201; 400 VALIDATION-001, no row | see results/S1.md | PASS |
| S1-22 | A-05 | simple | u1 | GET /api/v1/users/me with and without a token; inspect the response headers | both: X-Content-Type-Options nosniff, X-Frame-Options DENY, Cache-Control contains no-store | see results/S1.md | PASS |
| S1-23 | A-05 | simple | u1 | GET /swagger-ui/index.html and /v3/api-docs, without then with a token | without: 401 AUTH-001 (both); with: 404 COMMON-001 (both) | see results/S1.md | PASS |
| S1-24 | A-05 | simple | none | without a token: every pet, health-record, vaccination and notification endpoint | 401 AUTH-001 (all) | see results/S1.md | PASS |
| S2-01 | A-06 | simple | run in the background at batch start; only S2-04 waits for it; nobody else runs gradle | cd spring-api; ./gradlew clean test | BUILD SUCCESSFUL, 0 failed tests | see results/S2.md | PASS |
| S2-02 | A-02 | simple | branch checkout | git diff --stat f5fba8c -- spring-api/src/main/resources/db/migration; git status --short same path | only V16__remove_hospital_features.sql is new; V1..V15 unchanged | see results/S2.md | PASS |
| S2-03 | A-01 | simple | source tree | grep -riE with the pattern in the code block below the table, on spring-api/src with --exclude-dir=migration | no match except absence assertions in NotificationControllerTest and AdminUserControllerTest (list them in Actual result) | see results/S2.md | PASS |
| S2-04 | A-05 | simple | S2-01 done; no rerun | read spring-api/build/test-results/test/*.xml for VaccinationServiceTest, VaccinationPersistenceAdapterTest, VaccinationReminderSchedulerTest | all three executed, 0 failed, 0 skipped; SCHD-T002 (service) and SCHD-T001/T003/T004/T005 (adapter) are listed; scheduler: cron 09:00 Asia/Tokyo and "today" in JST | see results/S2.md | PASS |
| S2-07 | A-05 | simple | u2 token | POST /api/v1/pets/{own}/health-records, one violation at a time: weight -1; weight 1000; weight 1.234; symptom 256 chars; recordedDate "x" | each 400 VALIDATION-001 | see results/S2.md | PASS |
| S2-08 | A-05 | simple | u2 own pet | POST health record with symptom 255 chars, weight 999.99 | 201 data.healthRecordId | see results/S2.md | PASS |
| S2-09 | A-05 | simple | u2 own pet | POST health record with memo of 1000 chars, then 1001 chars | 201; 400 VALIDATION-001 (docs/07 16: memo max 1000) | see results/S2.md | PASS |
| S2-10 | A-05 | simple | u2 own pet | POST health record {} (all omitted) | 201; list shows recordedDate = current JST date (compare with TZ=Asia/Tokyo date, not UTC), weight/symptom/memo null | see results/S2.md | PASS |
| S2-11 | A-05 | simple | u2 own pet | POST vaccination, one violation at a time: vaccineName "" ; "   " ; 101 chars; scheduledDate missing; scheduledDate "2026-02-30" | each 400 VALIDATION-001 | see results/S2.md | PASS |
| S2-12 | A-05 | simple | u2 SCHEDULED vaccination | PATCH complete with completedDate = JST tomorrow | 400 VALIDATION-001; status stays SCHEDULED | see results/S2.md | PASS |
| S2-13 | A-05 | simple | u2 SCHEDULED vaccination | PATCH complete with no body | 200; list: status COMPLETED, completedDate = JST today | see results/S2.md | PASS |
| S2-14 | A-05 | simple | u2 CANCELLED vaccination | PATCH reschedule with {} and with no body | 400 VALIDATION-001 (both); stays CANCELLED | see results/S2.md | PASS |
| S2-15 | A-05 | simple | u2 own pet | GET /api/v1/analysis/pets/{petId}/weight?from=2026-05-02&to=2026-05-01 | 400 ANALYSIS-002 | see results/S2.md | PASS |
| S2-16 | A-05 | simple | u2 own pet | GET .../weight?from=abc | 400 VALIDATION-001 | see results/S2.md | PASS |
| S2-17 | A-05 | simple | u2 own pet, no records, no vaccinations | GET weight, health-score, vaccination/next | 200; points=[] and summary=null; score=null and grade="NO_DATA"; items=[] | see results/S2.md | PASS |
| S2-18 | A-05 | simple | - | GET analysis-api /internal/v1/health (with key); GET an analysis path without key and with a wrong key | 200 status UP; 401 INTERNAL-001 (both) | see results/S2.md | PASS |
| S2-19 | A-05 | simple | u2 token | GET /api/v1/pets/abc; GET /api/v1/pets/999999999 | 400 VALIDATION-001; 404 PET-001 | see results/S2.md | PASS |
| S2-20 | A-04 | simple | adm_s2 (system admin), target user | PATCH /api/v1/admin/users/{id}/role {"role":"ROLE_HOSPITAL_ADMIN"}; {"role":"BOSS"}; {} | 400 VALIDATION-001 (all); DB role unchanged | see results/S2.md | PASS |
| S2-21 | A-05 | simple | copy of analysis-api app/ and tests/ in the scratchpad (no .env) | python -m pytest in the copy, with a virtual environment under analysis-api that has pytest | 0 failed, 0 skipped | see results/S2.md | PASS |
| N1-01 | A-02 | standard | new empty DB daipetto_mig_empty | `env.sh spring 18083 daipetto_mig_empty`, wait for start, then psql: flyway_schema_history, \dt, \d notifications, \d users; `env.sh stop 18083` | startup OK (Flyway + ddl-auto validate); 16 rows versions 1..16 all success=true; no tables hospitals, hospital_business_hours, hospital_schedules, reservations, hospital_admins; notifications has no reservation_id column and no fk_notifications_reservation; users, refresh_tokens, pets, health_records, notifications, vaccinations exist | see results/N1.md | PASS |
| N1-02 | A-02 | standard | new DB daipetto_mig_data | `env.sh spring 18083 daipetto_mig_data 18082 15`, then `env.sh stop 18083`; apply the SEED (above) with psql; save the pre-snapshot (psql COPY of every kept table ordered by id, notifications without reservation_id, plus history checksums) | history max version 15; all seed inserts succeed; snapshot files written | see results/N1.md | PASS |
| N1-03 | A-02 | standard | N1-02 seeded DB | `env.sh spring 18083 daipetto_mig_data` (no flywayTarget) | startup OK; history row 16 success=true; checksums of 1..15 identical to the snapshot; log shows no Flyway validation or Hibernate schema error | see results/N1.md | PASS |
| N1-04 | A-03 | standard | after N1-03 | select to_regclass for the five dropped tables; information_schema for notifications.reservation_id and constraint fk_notifications_reservation | all NULL / no rows | see results/N1.md | PASS |
| N1-05 | A-03 | standard | after N1-03 | select id,user_id,vaccination_id,notification_type,title,message,is_read,created_at,read_at from notifications order by id | exactly rows 1 and 2 (VACCINATION), every column equal to the snapshot; rows 3-7 gone (3 types via reservation_id; TREATMENT_COMPLETED and RESERVATION_APPROVED with NULL reservation_id) | see results/N1.md | PASS |
| N1-06 | A-03 | standard | after N1-03 | select id,role,status,updated_at,deleted_at from users order by id | 5 rows; users 3 and 5 (former ROLE_HOSPITAL_ADMIN, incl. the suspended+deleted one) now ROLE_USER with updated_at within 5 min of JST now (not UTC); status and deleted_at unchanged; users 1,2,4 identical to snapshot (incl. updated_at) | see results/N1.md | PASS |
| N1-07 | A-03 | standard | after N1-03 and before N1-09 (its logins add tokens) | diff the post COPY of refresh_tokens, pets, health_records, vaccinations (incl. reminded_date) against the pre-snapshot | identical, same row counts | see results/N1.md | PASS |
| N1-08 | A-02 | standard | after N1-03 | restart jar on the same DB | starts; no new history row; Flyway validate passes | see results/N1.md | PASS |
| N1-09 | A-04 | standard | after N1-03, user 3 has seeded password hash of a fixture password | login as user 3; GET /api/v1/users/me; GET /api/v1/notifications as user 2 | login 200; role ROLE_USER; notifications 200 returns only the kept rows with type VACCINATION; GET /api/v1/admin/users as user 1 (system admin) 200 | see results/N1.md | PASS |
| N1-10 | A-03 | standard | after N1-03 | insert a new notification and a new user with psql/API after migration (register + login on 18083) | register 201, login 200; identity sequences continue without conflict | see results/N1.md | PASS |
| N1-11 | A-05 | standard | after N1-10, `env.sh stop 18083`; on daipetto_mig_data, vaccinations SCHEDULED at JST today-1, today, today+7, today+8 on a live pet, plus one at today on a deleted pet | scratchpad Java class run on the classpath of the extracted app.jar (port 18083, DB daipetto_mig_data, not from the repository): start SpringApiApplication, call SendVaccinationRemindersUseCase.execute(JST today) from 2 threads at once, then once more; stop it | the two parallel calls create exactly 2 notifications in total (today and today+7), user_id = pet owner, type VACCINATION; reminded_date = scheduled_date for those two only; the last call returns 0 and adds nothing | see results/N1.md | PASS |
| N2-01 | A-05 | standard | user a | login; POST /api/v1/auth/refresh {refreshToken} | 200; refreshToken differs from the old one (access tokens issued in the same second can be identical); new access token works on /users/me; DB: old row revoked=true, exactly one revoked=false, its expires_at = JST now + 14 days (within 5 min) | see results/N2.md | PASS |
| N2-02 | A-05 | standard | after N2-01 | refresh again with the OLD refresh token; then refresh with the new one | old: 401 AUTH-003; new: still 200 (reuse does not revoke the current token; docs define no family revocation) | see results/N2.md | PASS |
| N2-03 | A-05 | standard | user a | GET /users/me with the refresh token as Bearer; POST refresh with the access token as refreshToken; refresh with "garbage"; refresh with {}  | 401 AUTH-001; 401 AUTH-003; 401 AUTH-003; 400 VALIDATION-001 | see results/N2.md | PASS |
| N2-04 | A-05 | standard | user a logged in | psql set expires_at='2020-01-01' on the active token; POST refresh | 401 AUTH-004 | see results/N2.md | PASS |
| N2-05 | A-05 | standard | user a logged in | POST /auth/logout with access token and no body; then refresh with the last refresh token; logout without a token | 200 data.isLogout=true; refresh 401 AUTH-003; no active row in DB; logout without token 401 AUTH-001 | see results/N2.md | PASS |
| N2-06 | A-05 | standard | user a | login twice sequentially; refresh with the first token | 401 AUTH-003; second token refreshes 200 | see results/N2.md | PASS |
| N2-07 | A-05 | standard | user a; real PostgreSQL; 20 repetitions | login, then send 2 (and in 5 of the reps 10) parallel refresh requests with the same token | every rep: exactly one 200, all others 401 AUTH-003, no 5xx; afterwards exactly 1 row revoked=false for the user | see results/N2.md | PASS |
| N2-08 | A-05 | standard | user b; 20 repetitions, alternate which request is sent first, 0-20 ms offset | login, then fire refresh and logout in parallel | every rep: logout 200; refresh is 200 or 401 AUTH-003; afterwards 0 active refresh rows and, if refresh returned a new token, using it gives 401 AUTH-003; no 5xx | see results/N2.md | PASS |
| N2-09 | A-05 | standard | user c; 20 repetitions | fire 2 logins of the same user in parallel | every rep: both 200; exactly 1 active refresh row; exactly one of the two returned tokens refreshes (other 401 AUTH-003); no 5xx | see results/N2.md | PASS |
| N2-10 | A-05 | standard | user d, adm_n2 | login d; adm_n2 PATCH /admin/users/{d}/suspend (no body); d uses old access token; d login; d refresh | suspend 200; /users/me 401 AUTH-001 immediately; login 403 AUTH-002; refresh 401 AUTH-003 (docs/07 3-2); DB: 0 active rows | see results/N2.md | PASS |
| N2-11 | A-05 | standard | user d suspended | PATCH suspend again; PATCH activate; activate again; d refresh with old token; d login | all admin calls 200; old refresh token 401 AUTH-003; login 200; old unexpired access token works again (stateless) | see results/N2.md | PASS |
| N2-12 | A-05 | standard | suspended user | login with a WRONG password; login with an unknown email; login with the correct password | 401 AUTH-001 twice with identical bodies (no account state revealed); correct password 403 AUTH-002 | see results/N2.md | PASS |
| N2-13 | A-05 | standard | user e; 10 repetitions | fire login (or refresh) of e in parallel with adm_n2 suspending e; offsets spread over 0-500 ms (BCrypt delays login); check the DB after both responses and before reactivating; record outcome counts, and if all reps end the same way widen the offsets and repeat | after suspend returns 200 there is never an active refresh row for e; the login/refresh is 200 or 401/403, never 5xx | see results/N2.md | PASS |
| N2-14 | A-04 | standard | adm_n2, user f with access token | PATCH f role ROLE_SYSTEM_ADMIN; f calls GET /api/v1/admin/users with the SAME access token; PATCH back to ROLE_USER; f calls again | role change 200; first call 200; after demotion 403 AUTH-005 | see results/N2.md | PASS |
| N2-15 | A-05 | standard | adm_n2 | PATCH suspend, activate, role on own userId | 400 USER-005 (all three); own DB row unchanged | see results/N2.md | PASS |
| N2-16 | A-05 | standard | user g (ROLE_USER) and no token | GET /admin/users and PATCH suspend/activate/role of another user | ROLE_USER 403 AUTH-005 (all); no token 401 AUTH-001; DB unchanged | see results/N2.md | PASS |
| N2-17 | A-05 | standard | adm_n2; one user soft-deleted via psql | PATCH suspend, activate, role on userId 999999999 and on the soft-deleted user; GET /users/me with the access token that user got before the deletion | 404 USER-003 (all admin calls); /users/me 401 AUTH-001 | see results/N2.md | PASS |
| N2-18 | A-05 | standard | 12 users n2page-01..12@..., one suspended, one system admin, one soft-deleted | GET /admin/users?keyword=N2PAGE&size=5&page=0 and page=2 | case-insensitive match; sorted by userId ascending; soft-deleted absent; totalElements 11, totalPages 3, size 5, number 0 then 2; items have userId,email,nickname,role,status,createdAt(+09:00); no password | see results/N2.md | PASS |
| N2-19 | A-05 | standard | same users | keyword=n2page with role=ROLE_SYSTEM_ADMIN; role=ROLE_USER; status=SUSPENDED; role=ROLE_HOSPITAL_ADMIN; status=X | totalElements 1, 10 (includes the suspended one), 1, and only matching users; last two 400 VALIDATION-001 | see results/N2.md | PASS |
| N2-20 | A-05 | standard | same users | keyword=n2page with page=-1; size=0; size=101; no size; page=99 | number=0; size=20; size=100; size=20; content=[] with correct totalElements | see results/N2.md | PASS |
| N2-21 | A-05 | standard | none | do not execute | rate limit of docs/09 12-1 is not implemented and is recorded in TODO.md. Verdict: NOT_IMPLEMENTED (not a failure) | see results/N2.md | NOT_IMPLEMENTED |
| N2-22 | A-05 | standard | users n2_w1@... and n2xw1@..., nicknames without "n2" | GET /admin/users?keyword=n2_w1; keyword=n2%25w1 (URL-encoded %) | first: only n2_w1; second: content=[] (`_` and `%` match literally) | see results/N2.md | PASS |
| N2-23 | A-05 | standard | real PostgreSQL; 10 repetitions, new email each | 5 parallel POST /api/v1/users with the same email | every rep: one 201, four 409 USER-001, one row, no 5xx | see results/N2.md | PASS |
| N2-24 | A-05 | standard | adm_n2; user g's pet | adm_n2 GETs the pet, its health records, its vaccinations and its weight analysis | 401 PET-002; 403 HEALTH-002; 403 VACCINATION-002; 403 ANALYSIS-001 (admins see only their own pets, docs/07 14) | see results/N2.md | PASS |
| N3-01 | A-05 | standard | user A with pet; user B | B: GET, PATCH (valid full body), DELETE /api/v1/pets/{A pet} | 401 PET-002 (all); A's row unchanged | see results/N3.md | PASS |
| N3-02 | A-05 | standard | A pet | A: PATCH full body changing all fields; then PATCH with only name+petType; then PATCH {} and PATCH {"name":null,"petType":"CAT"} | first 200 and detail shows all new values; second 200 with birthDate, gender, weight, breed, microchipNumber = null and neutered=false (full replace); last two 400 VALIDATION-001 and nothing changes | see results/N3.md | PASS |
| N3-03 | A-05 | standard | A pet with health record, vaccination | A DELETE pet; then GET/PATCH/DELETE pet; GET and POST health-records and vaccinations of it; analysis weight; PATCH and DELETE its existing record; complete, cancel, DELETE its existing vaccination | delete 200, DB deleted_at set, not in list; pet ops 404 PET-001; records (list, POST, PATCH, DELETE) 403 HEALTH-002; vaccinations (list, POST, complete, cancel, DELETE) 403 VACCINATION-002; analysis 403 ANALYSIS-001 | see results/N3.md | PASS |
| N3-04 | A-05 | standard | A pet with one record | B: GET list, POST on A pet; PATCH and DELETE A record | 403 HEALTH-002 (all four); DB unchanged. Also PATCH/DELETE id 999999999: 404 HEALTH-001; POST/GET on pet 999999999: 403 HEALTH-002 | see results/N3.md | PASS |
| N3-05 | A-05 | standard | A record with weight, symptom, memo, recordedDate | PATCH {} ; PATCH each field as explicit null; PATCH {"memo":"new"} | 200; {} and nulls change nothing; only memo changes in the last | see results/N3.md | PASS |
| N3-06 | A-05 | standard | A record | PATCH {"symptom":"","memo":""}; then PATCH {"weight":-1} and {"weight":1000} and {"memo": 1001 chars} | symptom and memo become null, weight and date kept; invalid ones 400 VALIDATION-001 with no change | see results/N3.md | PASS |
| N3-07 | A-05 | standard | A pet, records dated D-2, D, D-1 | GET list; DELETE one; GET; PATCH and DELETE the deleted one | list sorted by recordedDate descending; deleted one absent (DB deleted_at set); 404 HEALTH-001 on both | see results/N3.md | PASS |
| N3-08 | A-05 | standard | A pet with vaccination; B | B: GET list and POST on A pet; complete, cancel, reschedule, DELETE A vaccination | 403 VACCINATION-002 (all); DB unchanged. id 999999999: 404 VACCINATION-001 | see results/N3.md | PASS |
| N3-09 | A-05 | standard | A pet | POST two vaccinations with later date first; GET list | 201 data.vaccinationId; status SCHEDULED, completedDate null; sorted by scheduledDate ascending | see results/N3.md | PASS |
| N3-10 | A-05 | standard | A SCHEDULED vaccination | cancel; reschedule {scheduledDate}; complete {completedDate: JST today} | each 200; statuses CANCELLED, SCHEDULED (new date, reminded_date NULL in DB even if set via psql before reschedule), COMPLETED | see results/N3.md | PASS |
| N3-11 | A-05 | standard | A vaccinations: one SCHEDULED, one CANCELLED, one COMPLETED | reschedule on SCHEDULED; cancel and complete on CANCELLED; complete, cancel, reschedule on COMPLETED | 409 VACCINATION-003 (all six); rows unchanged | see results/N3.md | PASS |
| N3-12 | A-05 | standard | A vaccinations in each status | DELETE each; DELETE again; PATCH cancel on a deleted one | 200 each (any status); second delete and cancel 404 VACCINATION-001 | see results/N3.md | PASS |
| N3-13 | A-05 | standard | real PostgreSQL; 20 repetitions, new SCHEDULED vaccination each | fire complete and cancel in parallel | every rep: exactly one 200, other 409 VACCINATION-003; DB status equals the winner (completed_date set only if completed); no 5xx | see results/N3.md | PASS |
| N3-14 | A-05 | standard | A: psql insert 3 notifications (type VACCINATION, different created_at), B: 1 | A GET /api/v1/notifications | 200; only A's three, newest first; fields notificationId, type="VACCINATION", title, message, isRead=false, createdAt with +09:00 | see results/N3.md | PASS |
| N3-15 | A-05 | standard | N3-14 data | A PATCH /notifications/{id}/read twice | 200 both; is_read=true; read_at set and unchanged by the second call | see results/N3.md | PASS |
| N3-16 | A-05 | standard | N3-14 data | B PATCH read on A's notification; A PATCH read on 999999999 | 403 NOTIFICATION-002 and row unchanged; 404 NOTIFICATION-001 | see results/N3.md | PASS |
| N3-17 | A-05 | standard | A pet with health records incl. 2 on one day (4.0 first, then 4.6), B | A: GET weight, health-score, vaccination/next; B: same three on A's pet; no token | A: 200 success with data per docs/07 7-1 (that day has one point, weight 4.6); B: 403 ANALYSIS-001; no token 401 AUTH-001 | see results/N3.md | PASS |
| N3-18 | A-05 | standard | A pet: day JST today-29 weight 4.0, today weight 4.4, symptom on today; record today-30 with weight 8.0 and a symptom | GET health-score | WEIGHT_CHANGE value 10.0 (today-30 excluded), penalty 30, symptom days 1 (today-30 excluded) penalty 10; score=60, grade CAUTION, period from=JST today-29, to=today | see results/N3.md | PASS |
| N3-19 | A-05 | standard | A pet: records dated 2026-05-01 (4.3), 2026-05-10 (4.5), plus one deleted | GET weight?from=2026-05-01&to=2026-05-10; from=to=2026-05-01 | first: 2 points, summary count 2, first 4.3, latest 4.5, change 0.2, changeRate 4.7; second: 1 point (bounds inclusive); deleted absent | see results/N3.md | PASS |
| N3-20 | A-05 | standard | A pet: COMPLETED "rabies" completed JST today-366, SCHEDULED "mix" JST today, CANCELLED-only "x" | GET vaccination/next | 2 items ordered by nextDate: rabies source RECOMMENDED, nextDate = completed + 1 year (JST yesterday when no Feb 29 is in between), overdue true, daysUntil -1, vaccinationId null; then mix source SCHEDULED, nextDate today, overdue false, daysUntil 0, vaccinationId set; "x" absent | see results/N3.md | PASS |
| N3-21 | A-05 | standard | `env.sh spring 18084 daipetto_refocus 1` (nothing listens on port 1) | GET weight, health-score, vaccination/next for own pet; also B on A's pet | 503 ANALYSIS-003 (all three); B gets 403 ANALYSIS-001 (ownership first); GET /pets still 200; then `env.sh stop 18084` | see results/N3.md | PASS |
| N3-22 | A-05 | standard | real PostgreSQL; A record, new one each; 20 repetitions | PATCH {"weight":x} and PATCH {"memo":y} in parallel; then PATCH and DELETE in parallel | first: both 200 and both new values kept; then: DELETE 200, PATCH 200 or 404 HEALTH-001, row stays deleted; no 5xx | see results/N3.md | PASS |
| N3-23 | A-05 | standard | real PostgreSQL; new pet and vaccination each; 20 repetitions | two DELETE of the vaccination in parallel; then PATCH and DELETE of the pet in parallel | vaccination: one 200, one 404 VACCINATION-001; pet: DELETE 200, PATCH 200 or 404 PET-001, pet stays deleted; no 5xx | see results/N3.md | PASS |

S2-03 command (kept outside the table because `\|` under `-E` is a literal pipe and would never match):

```bash
grep -riE 'hospital|reservation|schedule_?id|business.?hours' spring-api/src --exclude-dir=migration
```

## Coverage review

Reviewed before execution by the test reviewer: READY_WITH_CORRECTIONS, all corrections applied by the reviewer (coordinator decision).

| Criterion | Items |
|---|---|
| A-01 | S1-01 to S1-04, S2-03 |
| A-02 | S2-02, N1-01 to N1-03, N1-08 |
| A-03 | N1-04 to N1-07, N1-10 |
| A-04 | S2-20, N1-09, N2-14, N2-19 |
| A-05 | all other items; reminders in S2-04 and N1-11 |
| A-06 | S2-01 |
| EX-01 | S1-05 |

- Added: real reservation-admin URLs, registration limits and race, security headers, swagger, missing token on every endpoint, reminders on real PostgreSQL, literal user search, admin access to other users' data, partial-update and delete races, analysis-api tests.
- Dropped: S2-05 and S2-06 (merged into S2-04), seed notification 8 (the app never creates such a row).
- Not covered: rate limit (not implemented, TODO.md), generic 500 handler over HTTP (automated test only), a copy of the user's real database.

Review after execution (test reviewer, 2026-12-23; scripts read in full, sample repeated on 18081 after its rebuild):

- S1: 24 PASS accepted. The scripts assert status, code and data; S1-17 to S1-19 print but do not assert `success=true` (the log shows it).
- S2: 19 PASS accepted. 235 Spring tests in the current XML, 0 failed or skipped. Date items ran while the UTC date was still the previous day.
- N1: 11 PASS accepted. Snapshots compared again; both reminder threads reached the claim UPDATE in 20/20 extra rounds.
- N2: 23 PASS accepted, N2-21 NOT_IMPLEMENTED. Session races were also forced through a held row lock (N2-08 and N2-13 in both orders).
- N3: 23 PASS accepted. N3-13, N3-22 and N3-23 were repeated in a forced order (results/N3.md, "Forced order"): both requests waited on the held row lock before COMMIT, and codes and DB state matched in 45/45 repetitions, including DELETE before PATCH (404 HEALTH-001).

## Environment and evidence

- Servers: Spring http://127.0.0.1:18081 (`-Duser.timezone=Etc/GMT+12`; restarted on a newer build after the first batch run) and analysis-api http://127.0.0.1:18082, DB `daipetto_refocus` on the `daipetto-postgres` container. N1 used 18083, N3-21 used 18084.
- Environment script: `<scratchpad>/env/env.sh`; Spring logs `spring-*.log` in the same folder.
- Result tables: `results/S1.md`, `S2.md`, `N1.md`, `N2.md`, `N3.md`.
- Scripts, under `<scratchpad>/`: `run-S1/s1.py`, `run-s2/run_s2.py`, `run-N1/run.py` (with `Rem.java`), `run-N2/n2.py` and `write.py`, `run-N3/n3.py` and `forced.py`. The scratchpad is temporary.
