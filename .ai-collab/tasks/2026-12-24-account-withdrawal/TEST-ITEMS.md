# Test items: 2026-12-24-account-withdrawal

Spec: `TASK.md` (W-01 to W-12). Expected values come from the spec and its Clarifications (cited as C1-C8). IDs are stable: WT-68 was dropped (same as WT-16), WT-77 to WT-80 were added in review. `Actual result` / `Verdict` are filled by the runner.

## Batches and order

| Batch | Items | Level | Database / port | Server limits | Wave |
|---|---|---|---|---|---|
| B1 data, tokens, admin | WT-01..13, 78 | standard | daipetto_wd1 / 18081 | raised | 1 |
| B2 errors, rate limit, rollback, legacy | WT-14..28 | standard | daipetto_wd2 / 18083 | **default** | 1 |
| B3 ordered interleavings | WT-29..41, 77, 79, 80 | standard | daipetto_wd3 / 18084 | raised | 1 |
| B4 random concurrency rounds | WT-42..49 | standard | daipetto_wd1 (recreated) / 18081 | raised | 2 |
| B5 reminder job | WT-50..55 | standard | daipetto_wd2 (recreated) / 18083 + harness | raised | 2 |
| B6 single commands (app unit tests, one-call API) | WT-56..67 | **very simple** (B6 only) | daipetto_wd3 (recreated) / 18084; app tests need none | raised | 2 |
| B7 legal text | WT-69 | standard | none | - | any |
| E Android emulator (separate) | WT-70..76 | standard | daipetto_wd1 / 18081 | raised | 3 |

B1-B5 are one Python 3 (stdlib only) script each, about one minute after server start (B2 up to two, because it must align to clock minutes). B6 is one command per item.

## Environment

- Helper: `C:/Users/yoeha/AppData/Local/Temp/claude/s/493427414308/scratchpad/env/env.sh` (`E`). Never use database `daipetto` or port 8080.
- Once, before wave 1, by one runner only: `E jar` (builds the current working tree; an `app.jar` from before the row-lock fix is stale, so always rebuild and record its time), `E role`, `E db daipetto_wd1|wd2|wd3`.
- Server, raised limits: `AUTH_RATE_LIMIT_PER_ACCOUNT=100000 AUTH_RATE_LIMIT_PER_IP=100000 bash E spring <port> <db>`. B2: the same without the two variables (make sure they are unset).
- Stop with `E stop <port>`; recreate a database with `E dropdb` + `E db`. `E cleanup` only after every batch has finished.
- From Python on Windows call Git Bash by full path (`C:/Program Files/Git/bin/bash.exe`), not bare `bash`. SQL: pipe into `E psql <db>` (`-At`, stops on error). For a held lock keep that process open with `Popen`: write `BEGIN; SELECT ... FOR UPDATE;`, later `COMMIT;`.
- The helper starts the JVM with `-Duser.timezone=Etc/GMT-14`; the application overrides it to Asia/Tokyo.
- Do not run B1-B5 across 09:00 JST: the scheduled reminder job fires in every running server.
- Setup calls: `POST /api/v1/users {email,password,nickname}` -> 201; `POST /api/v1/auth/login` -> `data.accessToken`, `data.refreshToken`; `POST /api/v1/pets {name,petType:"DOG",...}`; `POST /api/v1/pets/{id}/health-records`; `POST /api/v1/pets/{id}/vaccinations {vaccineName,scheduledDate}`. Administrator: register, then `UPDATE users SET role='ROLE_SYSTEM_ADMIN'`.
- `W` = `POST /api/v1/users/me/withdrawal {"password": ...}` with the user's access token. `snapshot(U)` = all rows of U in users, refresh_tokens, notifications, pets, health_records, vaccinations (`row_to_json`, ordered by id).

### How the reminder job is triggered

There is no endpoint, and the cron `0 0 9 * * *` (Asia/Tokyo) is a literal in `VaccinationReminderScheduler`, so it cannot be changed by configuration. Use a small harness outside the repository that starts the application from the built jar and calls `SendVaccinationRemindersUseCase` once per stdin line. In a scratch folder:

```java
// Trigger.java
import java.io.*; import java.time.LocalDate; import java.util.TimeZone;
import org.springframework.boot.SpringApplication;
import koh.portfolio.springapi.SpringApiApplication;
import koh.portfolio.springapi.application.vaccination.usecase.SendVaccinationRemindersUseCase;
import koh.portfolio.springapi.common.time.ServerTime;

public class Trigger {
    public static void main(String[] args) throws Exception {
        TimeZone.setDefault(TimeZone.getTimeZone(ServerTime.ZONE_ID));
        var context = SpringApplication.run(SpringApiApplication.class, "--server.port=0");
        var job = context.getBean(SendVaccinationRemindersUseCase.class);
        var in = new BufferedReader(new InputStreamReader(System.in));
        System.out.println("READY");
        while (in.readLine() != null) {
            try { System.out.println("SENT " + job.execute(LocalDate.now(ServerTime.ZONE_ID))); }
            catch (Exception e) { e.printStackTrace(); System.out.println("ERR " + e); }
        }
        context.close();
    }
}
```

`unzip -q app.jar -d x`, then `javac -encoding utf-8 -d x/t -cp "x/BOOT-INF/classes;x/BOOT-INF/lib/*" Trigger.java`, then `java -cp "x/t;x/BOOT-INF/classes;x/BOOT-INF/lib/*" Trigger` with the same environment variables `E spring` sets (DB_NAME = the batch database, DB_USERNAME=daipetto_scratch, DB_PASSWORD=scratch-local-only, SPRING_PROFILES_ACTIVE=local, DB_HOST=127.0.0.1, JWT_SECRET, INTERNAL_API_KEY). Read stdout until `READY`, `SENT n` or `ERR`, skipping log lines. The harness also serves as the HTTP server if started with a fixed `--server.port`; B5 instead runs `E spring 18083 daipetto_wd2` next to it for the API calls.

## B1: data, tokens, admin (standard)

Run order: 01-10, 78, 12, 13, then 11 (it registers the old email again). Take WT-12's "before" list before WT-01.

Fixture (used by all B1 items). Every erased text of A (email, nickname, pet names, microchip, symptom, memo, notification text) contains a unique marker; B uses other markers. Users A (target) and B (unrelated), same shape: pet P1 (active; breed, birthDate, gender, weight, neutered, 15-digit microchip); pet P2 with a health record, then deleted via `DELETE /api/v1/pets/{id}`; on P1 record R1 (weight, symptom, memo) and R2 (same, then deleted via API); vaccinations V1 SCHEDULED, V2 COMPLETED, V3 CANCELLED, V4 SCHEDULED then deleted, V5 SCHEDULED on P2 (create before deleting P2); two notifications by SQL referencing V1 (one read); two logins (one revoked token) plus one expired token row by SQL. Keep A's last access and refresh token. Take `snapshot(A)`, `snapshot(B)`, then A calls `W`.

| ID | Criterion | Runner | Precondition | Steps | Expected result | Actual result | Verdict |
|---|---|---|---|---|---|---|---|
| WT-01 | W-01 | standard | fixture | A: `W` with the right password | 200, `success=true`, `code=null`, `data=null`, message `退会しました。` | 200, `success=true`, code and data null, message `退会しました。` | PASS |
| WT-02 | W-01 | standard | after WT-01 | SELECT A's users row | 1 row (not deleted). email matches `^withdrawn-[0-9a-f-]{36}@withdrawn\.invalid$`; nickname `退会済みユーザー`; password differs from before and starts `$2`; deleted_at = updated_at, not NULL; role, status, created_at unchanged | 1 row; email, nickname and password replaced as specified; deleted_at = updated_at; role, status, created_at unchanged | PASS |
| WT-03 | W-01 | standard | after WT-01 | count refresh_tokens and notifications of A | 0 and 0 (active, revoked, expired, read, unread all gone) | tokens 3 -> 0, notifications 2 -> 0 | PASS |
| WT-04 | W-01 | standard | after WT-01 | SELECT A's pets incl. P2 | P1, P2 both name `退会済み`, microchip_number NULL, deleted_at not NULL. P1 deleted_at = users.deleted_at; P2 deleted_at unchanged from snapshot. pet_type, breed, birth_date, gender, weight, neutered, created_at unchanged | both pets `退会済み`, microchip NULL; P1 deleted_at = user's, P2's unchanged; other columns unchanged | PASS |
| WT-05 | W-01 | standard | after WT-01 | SELECT A's health_records | all rows present (incl. R2 and P2's): symptom NULL, memo NULL; weight, recorded_date, deleted_at, pet_id unchanged | 3 rows, symptom and memo NULL; other columns unchanged | PASS |
| WT-06 | W-01 | standard | after WT-01 | SELECT A's vaccinations | V1, V4, V5 = `CANCELLED`; V2 `COMPLETED`, V3 `CANCELLED`; vaccine_name, scheduled_date, completed_date, deleted_at unchanged | V1, V4, V5 SCHEDULED -> CANCELLED; V2, V3 and other columns unchanged | PASS |
| WT-07 | W-01 | standard | after WT-01 | diff `snapshot(B)`; B calls `GET /users/me`, refresh with own token | snapshot identical (every column); both 200 | snapshot identical; 200, 200 | PASS |
| WT-08 | W-04 | standard | after WT-01 | old access token: `GET /users/me`, `GET /pets`, `POST /pets`, `POST /auth/logout`, `W` | each 401 `AUTH-001`; no new pet row | 5 x 401 AUTH-001; no new pet row | PASS |
| WT-09 | W-04 | standard | after WT-01 | `POST /auth/refresh` with A's old refresh token | 401 `AUTH-003`; A has 0 token rows | 401 AUTH-003; 0 rows | PASS |
| WT-10 | W-04 | standard | after WT-01 | login: (a) old email + old password, (b) unknown email, (c) the new withdrawn email + old password | all 401 `AUTH-001`; bodies identical; no token row created | 3 x 401 AUTH-001, bodies identical, no token row | PASS |
| WT-11 | W-05 | standard | after WT-01 | register A's old email, log in; `GET /pets`, `GET /notifications`, `GET /pets/{P1}`, `GET /pets/{P1}/health-records`, `GET /pets/{P1}/vaccinations`; diff A's old rows | 201 with a new userId; `[]`, `[]`; 404 `PET-001`; 403 `HEALTH-002`; 403 `VACCINATION-002`; old rows unchanged. Then this new account withdraws: 200 and the two withdrawn emails differ | 201 with a new ID; [], [], 404 PET-001, 403 HEALTH-002, 403 VACCINATION-002; old rows unchanged; second withdrawal 200, emails differ | PASS |
| WT-12 | W-06 | standard | administrator; taken before and after A's `W`, before WT-11 | `GET /admin/users?size=100`, also `keyword=`<old email>, `keyword=退会済み`, `keyword=withdrawn.invalid`, `status=ACTIVE` | totalElements of the unfiltered and the `status=ACTIVE` list each drop by exactly 1; A's userId in no result; the three keyword searches return 0 | all 3 -> 2, ACTIVE 3 -> 2; not listed; keywords 0, 0, 0 | PASS |
| WT-13 | W-06 | standard | after WT-01 | administrator: `PATCH /admin/users/{A}/suspend`, `/activate` (C4), `/role {"role":"ROLE_SYSTEM_ADMIN"}` | each 404 `USER-003`; A's row unchanged | 3 x 404 USER-003; row unchanged | PASS |
| WT-78 | W-01 | standard | after WT-01, before WT-11 | for every table in schema `public`: count rows whose `row_to_json(t)::text` contains one of A's markers | 0 in every table (control: the same query on the state before `W` finds them in users, pets, health_records and notifications) | 0 hits in 7 tables; before: users 1, pets 2, health_records 3, notifications 2, refresh_tokens 1 | PASS |

## B2: errors, rate limit, rollback, legacy (standard, default limits: 5 per account, 30 per IP per minute)

Limits use fixed clock minutes: start each counted sequence early enough to finish inside one minute, and give every item its own user unless stated. Keep logins plus refreshes under 30 per clock minute. Schedule: start at second 0-5 of a minute and create all users and tokens; run WT-19, 20 and 22 from about second 25 while the other items run in parallel with their own users; run WT-21 at the start of the next minute. A sequence that crossed a minute boundary is void: rerun it.

| ID | Criterion | Runner | Precondition | Steps | Expected result | Actual result | Verdict |
|---|---|---|---|---|---|---|---|
| WT-14 | W-02 | standard | user with pet, record, vaccination, token | `W` with wrong password; diff snapshot; then `GET /users/me` and refresh | 400 `USER-006` (not 401, no `AUTH-` code); snapshot identical; both 200 | 400 USER-006; nothing changed; 200, 200 | PASS |
| WT-15 | W-02 | standard | two users, each with a password of exactly 72 bytes (`a1` + 70 chars) | `W` with (a) user 1: 100 wrong chars, (b) user 2: the 72-byte password plus one char | (a) 400 `USER-006`, nothing changes; (b) 200 (BCrypt compares the first 72 bytes; accepted, C6) or 400 `USER-006`, record which; never 500 | (a) 400 USER-006, nothing changed; (b) 200, withdrawn (accepted, C6) | PASS |
| WT-16 | W-03 | standard | system administrator with a pet | `W` with right password; diff snapshot | 409 `USER-007`; identical; old tokens still work | 409 USER-007; nothing changed; 200, 200 | PASS |
| WT-17 | W-03 | standard | second administrator | demote the first via `PATCH /role ROLE_USER`; first calls `W` with the old access token | role change 200; `W` 200; users.deleted_at set | 200, 200; deleted_at set | PASS |
| WT-18 | W-03 | standard | system administrator | `W` with wrong password; diff snapshot | 400 `USER-006` (C3); identical | 400 USER-006; nothing changed | PASS |
| WT-19 | W-07 | standard | users U1, U2; same minute | U1: 6 x `W` wrong password; U2: 1 x wrong | U1: 5 x 400 `USER-006`, 6th 429 `AUTH-007`; U2: 400 `USER-006` | 5 x 400 USER-006, 6th 429 AUTH-007; U2 400 USER-006; same minute | PASS |
| WT-20 | W-07 | standard | after WT-19, same minute | U1 `W` with right password; then log in U1 again and `W` with the new token; diff snapshot | both 429 `AUTH-007` (keyed by user ID, not token); login 200; nothing withdrawn | 429 AUTH-007 with the old and the new token; login 200; nothing changed; same minute | PASS |
| WT-21 | W-07 | standard | after WT-20 | wait for the next clock minute; U1 `W` right password | 200 | 200 in the next minute | PASS |
| WT-22 | W-07 | standard | 7 users, same minute | 5 wrong `W` each (35 from one IP), then one login | 35 x 400 (no 429); login 200 (withdrawal attempts do not use the IP budget) | 35 x 400 USER-006, login 200; same minute | PASS |
| WT-23 | W-01 | standard | user who only registered and logged out (no pets, records, notifications) | log in, `W` | 200; users row anonymized; 0 token rows | 200; anonymized; 0 token rows | PASS |
| WT-24 | W-01 | standard | user A with data; trigger on the scratch DB raising on `BEFORE UPDATE OF email ON users` for A | `W`; diff snapshot; drop trigger; `W` again | first 500 `SERVER-001` and snapshot identical (all six tables: one transaction), old token and refresh token still work; second 200 | 500 SERVER-001, nothing changed, old tokens work; second 200 (trigger error confirmed in the log) | PASS |
| WT-25 | W-01 | standard | user with data and at least one notification; hold the notification lock (see B3), so that vaccinations, records and pets are already written | send `W`, wait until its backend waits on a lock, `pg_terminate_backend` that pid, release; diff; `GET /users/me` | 500 `SERVER-001`; snapshot identical (the earlier writes are rolled back); `GET` 200 | blocked, backend terminated, 500 SERVER-001; nothing changed; GET 200 | PASS |
| WT-26 | W-01, W-04 | standard | user with data and a notification; notification lock held | send `W` and close the client after 1 s (lost response), release, wait 3 s; retry `W` | WT-02..06 checks hold for this user (never partial); retry 401 `AUTH-001` | client timeout while blocked; WT-02..06 checks all hold; retry 401 AUTH-001 | PASS |
| WT-27 | W-01 | standard | user with data | record `now() AT TIME ZONE 'Asia/Tokyo'` before and after `W` | users.deleted_at and updated_at, and the pets.deleted_at set by it, lie between the two, with 2 s tolerance for clock difference (JST, not the JVM start zone GMT+14, not UTC) | all three timestamps inside the window without needing the tolerance (JST) | PASS |
| WT-28 | W-04 | standard | legacy state: a user whose `deleted_at` was set by SQL only (email, tokens kept) | login with right password; `GET /users/me` with old access; refresh with old token, and `GET /users/me` with any access token it returns | login 401 `AUTH-001`, no token row added by it; `GET` with the old and with any new access token 401 `AUTH-001`; no 500. The refresh status is recorded, not judged (C5) | login 401, token rows 1 -> 1; old access 401; refresh 200 (recorded), its access token 401 AUTH-001 | PASS |

## B3: ordered interleavings (standard)

Method: hold a row lock from psql, send request 1, poll `pg_stat_activity` until it waits on a lock, send request 2, poll again (when it is expected to wait), then `COMMIT`. "User lock" = `SELECT id FROM users WHERE id=:a FOR UPDATE`. "Notification lock" = `SELECT id FROM notifications WHERE user_id=:a FOR UPDATE` (stops the withdrawal after vaccinations, records and pets are written but before it commits; the user needs at least one notification row, or nothing blocks). The waiting withdrawal still holds the user row, so requests that take the user lock queue behind it. Fresh user per item, items one after another.

Count waiters with `SELECT count(*) FROM pg_stat_activity WHERE datname=current_database() AND wait_event_type='Lock'`: 1 after request 1, 2 after request 2 (3 where two rivals are sent). Send the next request only when the count is reached. If a rival answers, or the count is not reached within 5 s, before the release, the item fails: the serialization is missing. No response may be 500 in any item.

| ID | Criterion | Runner | Precondition | Steps | Expected result | Actual result | Verdict |
|---|---|---|---|---|---|---|---|
| WT-29 | W-08 | standard | user lock | `W`, then login, release | `W` 200; login 401 `AUTH-001`; 0 token rows | 200; 401 AUTH-001; 0 token rows | PASS |
| WT-30 | W-08 | standard | user lock | login, then `W`, release | both 200; 0 token rows; the new refresh token gives `AUTH-003`, the new access token 401 | 200, 200; 0 token rows; new refresh AUTH-003, new access 401 | PASS |
| WT-31 | W-08 | standard | user lock | `W`, then refresh, release | `W` 200; refresh 401 `AUTH-003`; 0 token rows | 200; 401 AUTH-003; 0 token rows | PASS |
| WT-32 | W-08 | standard | user lock | refresh, then `W`, release | both 200; 0 token rows; the rotated tokens are unusable | 200, 200; 0 token rows; rotated tokens rejected | PASS |
| WT-33 | W-08 | standard | user lock | `W`, then `POST /pets`, release | `W` 200; pet 401 `AUTH-001`; no new pet row | 200; 401 AUTH-001; 0 pet rows | PASS |
| WT-34 | W-08 | standard | user lock | `POST /pets`, then `W`, release | 201 and 200; the new pet is `退会済み`, microchip NULL, deleted | 201, 200; pet `退会済み`, microchip NULL, deleted | PASS |
| WT-35 | W-08 | standard | user lock | two `W`, release | first 200; second 404 `USER-003` (C2; it was authenticated before the first one committed); email, password and deleted_at come from one withdrawal (deleted_at = updated_at) | 200; 404 USER-003; deleted_at = updated_at | PASS |
| WT-36 | W-03 | standard | user lock; administrator | `W`, then role -> `ROLE_SYSTEM_ADMIN`, release | `W` 200; role change 404 `USER-003`; row is `ROLE_USER`, withdrawn | 200; 404 USER-003; ROLE_USER, withdrawn | PASS |
| WT-37 | W-03 | standard | user lock; administrator | role -> `ROLE_SYSTEM_ADMIN`, then `W`, release | role change 200; `W` 409 `USER-007`; nothing anonymized | 200; 409 USER-007; not anonymized | PASS |
| WT-38 | W-01, W-08 | standard | notification lock; `W` waiting | `POST /pets/{P1}/health-records` with symptom and memo (must wait on the user row), release | `W` 200; create 403 `HEALTH-002`; no new record row; no memo or symptom left (C1) | 200; 403 HEALTH-002; no new row; memo and symptom NULL | PASS |
| WT-39 | W-01, W-08 | standard | notification lock; `W` waiting | `PATCH /health-records/{R1}` with a new memo, `PATCH /pets/{P1}` with a new name and microchip, release | `W` 200; PATCH record 403 `HEALTH-002`, PATCH pet 404 `PET-001`; memo NULL, name `退会済み`, microchip NULL | 200; record 403 HEALTH-002, pet 404 PET-001; texts and microchip stay erased | PASS |
| WT-40 | W-01, W-09 | standard | notification lock; `W` waiting | `POST /pets/{P1}/vaccinations` (future date; must wait on the user row), release | `W` 200; create 403 `VACCINATION-002`; no new vaccination row; 0 `SCHEDULED` (C1) | 200; 403 VACCINATION-002; no new row; 0 SCHEDULED | PASS |
| WT-41 | W-01 | standard | notification lock; `W` waiting; one CANCELLED and one SCHEDULED vaccination | `PATCH .../reschedule` on the CANCELLED one (waits on the user row) and `/complete` on the SCHEDULED one (waits on the vaccination row), release | `W` 200; reschedule 403 `VACCINATION-002`; complete 409 `VACCINATION-003`; both rows `CANCELLED`, completed_date NULL | 200; reschedule 403 VACCINATION-002; complete 409 VACCINATION-003; both CANCELLED, completed_date NULL | PASS |
| WT-77 | W-06, W-08 | standard | user lock; administrator | `W`, then `PATCH /admin/users/{A}/suspend`, release | `W` 200; suspend 404 `USER-003`; status still `ACTIVE`; 0 token rows | 200; 404 USER-003; ACTIVE; 0 token rows | PASS |
| WT-79 | W-01, W-08 | standard | user lock | `POST health-records` with symptom and memo, then `W`, release | create 201; `W` 200; the new row exists with memo and symptom NULL, weight kept (C1) | 201, 200; new row kept with memo and symptom NULL, weight kept | PASS |
| WT-80 | W-01, W-09 | standard | user lock; one CANCELLED vaccination | `POST vaccinations` (future date), `PATCH .../reschedule` on the CANCELLED one, then `W` (3 waiters), release | 201, 200, 200; both rows `CANCELLED` (C1) | 201, 200, 200; all rows CANCELLED | PASS |

## B4: random concurrency rounds (standard)

20 rounds per item, 8 rounds in parallel, fresh user per round (seed via API). Send `W` and the rival request with a random start offset of -0.1 to +0.7 s. Count every HTTP status/code per item; if the rival never succeeded or never failed (WT-42 to 46, 48), report the item as not exercised and rerun once with another offset range (the B3 items cover the main orders deterministically).  After all rounds check the invariant by one SQL over all withdrawn users.

| ID | Criterion | Runner | Precondition | Steps | Expected result | Actual result | Verdict |
|---|---|---|---|---|---|---|---|
| WT-42 | W-08 | standard | 20 users | `W` vs login | `W` 20 x 200; login 200 or 401 `AUTH-001`; 0 token rows; every returned access token gets 401 afterwards | 40 rounds (first 20 gave only 401, rerun with -0.1 to +0.3 s): W 40 x 200; login 2 x 200, 38 x 401 AUTH-001; 0 token rows; returned access tokens 401 | PASS |
| WT-43 | W-08 | standard | 20 logged-in users | `W` vs refresh | `W` 200; refresh 200 or 401 (`AUTH-003`/`AUTH-001`); 0 token rows | W 20 x 200; refresh 5 x 200, 15 x 401 AUTH-003; 0 token rows; rotated tokens rejected | PASS |
| WT-44 | W-08 | standard | 20 users | `W` vs `POST /pets` | `W` 200; pet 201 or 401; no pet of a withdrawn user with deleted_at NULL, other name, or microchip | W 20 x 200; pet 3 x 201, 17 x 401 AUTH-001; 0 live or unerased pets | PASS |
| WT-45 | W-01, W-08 | standard | 20 users with a pet | `W` vs 3 x `POST health-records` (memo, symptom) and 2 x `POST vaccinations`, spread over the window | `W` 200; records 201, 403 `HEALTH-002` or 401; vaccinations 201, 403 `VACCINATION-002` or 401; rows in the DB = number of 201; 0 memo or symptom and 0 `SCHEDULED` under withdrawn users (C1) | W 20 x 200; records 201/403/401 = 5/30/25, vaccinations 4/16/20; rows = number of 201; 0 texts, 0 SCHEDULED | PASS |
| WT-46 | W-01, W-08 | standard | 20 users with a pet and record | `W` vs `PATCH health-records` (memo) | `W` 200; PATCH 200, 403 `HEALTH-002`, 404 `HEALTH-001` or 401 `AUTH-001`; no memo left. (401 added after the run: W-04 requires it once the withdrawal has committed, and WT-44 and 45 already allowed it; the item had omitted it) | W 20 x 200; PATCH 9 x 200, 8 x 403 HEALTH-002, 3 x 401 AUTH-001 (sent 0.54 to 0.6 s after W, later than every 403); 0 memo or symptom left. The runner reported FAIL against the first wording | PASS |
| WT-47 | W-08 | standard | 20 users | two `W` at once | exactly one 200 per round; the other 404 `USER-003` or 401 `AUTH-001` (C2) | 20 rounds: one 200, the other 404 USER-003 | PASS |
| WT-48 | W-03 | standard | 20 users, administrator | `W` vs role -> `ROLE_SYSTEM_ADMIN` | per round either (`W` 200, role 404 `USER-003`) or (role 200, `W` 409 `USER-007`); no row with both deleted_at and `ROLE_SYSTEM_ADMIN` | 18 x (200, 404 USER-003), 2 x (409 USER-007, 200); 0 withdrawn administrators | PASS |
| WT-49 | W-08 | standard | after WT-42..48 | wait 2 s; `SELECT deadlocks FROM pg_stat_database WHERE datname=current_database()`; grep the Spring log for `deadlock detected`, `40P01`, `CannotAcquireLock`, `Unexpected exception`; count HTTP 500 | 0 deadlocks, 0 matching log lines, 0 x 500 (report each count) | 0 deadlocks, 0 log lines, 0 x 500 in 794 calls | PASS |

## B5: reminder job (standard)

Dates are JST today (`(now() AT TIME ZONE 'Asia/Tokyo')::date`). Start `E spring 18083 daipetto_wd2`, then the harness as above. Run in ID order (a trigger handles every due row in the database). Lock waits are counted as in B3. Do not run across 00:00 JST.

| ID | Criterion | Runner | Precondition | Steps | Expected result | Actual result | Verdict |
|---|---|---|---|---|---|---|---|
| WT-50 | W-09 | standard | B: SCHEDULED vaccinations at today-1, today, today+7, today+8 (JST); A: same, then withdraws | trigger once | `SENT 2`; B has notifications only for today and today+7; A has 0 | SENT 2; B today and today+7; A 0 | PASS |
| WT-51 | W-09 | standard | A with a due vaccination | trigger (A gets 1), then `W` | notifications of A: 1 before, 0 after; second trigger `SENT 0` | SENT 1, 1 -> 0 notifications; SENT 0 | PASS |
| WT-52 | W-09 | standard | due vaccination; user lock held | `W` (waits), trigger (waits), release | `W` 200; `SENT 0`; 0 notifications; reminded_date NULL; vaccination `CANCELLED` | both waited; 200; SENT 0; 0 notifications; CANCELLED, reminded_date NULL | PASS |
| WT-53 | W-09 | standard | due vaccination; user lock held | trigger (waits), `W` (waits), release | `SENT 1`; `W` 200; 0 notifications afterwards | both waited; SENT 1; 200; 0 notifications | PASS |
| WT-54 | W-09 | standard | 20 rounds: 5 new users with 2 due vaccinations each, plus 1 bystander user | per round send one trigger line and 5 `W` with random offsets (-0.2 to +0.8 s) | all `W` 200; no `ERR`; 0 notifications and 0 SCHEDULED for withdrawn users; bystanders have exactly one per vaccination; a last trigger gives `SENT 0`; the sum of `SENT` is above 40 and below 240 (otherwise one order never occurred: rerun with other offsets); deadlocks 0 (same checks as WT-49, harness log included); no 500 | 100 x 200; no ERR; 0 notifications, 0 SCHEDULED; bystanders 40 of 40 exactly once; last SENT 0; sum 182; 0 deadlocks, 0 x 500 | PASS |
| WT-55 | W-09 | standard | legacy state: user with `deleted_at` set by SQL, pet not deleted, vaccination SCHEDULED and due | trigger | recorded, not judged: C5 was changed before the run, because no code creates this state | SENT 1, 1 notification for the user | RECORDED |

## B6: single commands (very simple)

App items run in `E:/workspace/daipetto/app`; they are unit tests, so no server. API items: server on 18084 with one prepared user token.

| ID | Criterion | Runner | Precondition | Steps | Expected result | Actual result | Verdict |
|---|---|---|---|---|---|---|---|
| WT-56 | W-10, W-11 | simple | - | `flutter test test/screens_test.dart --plain-name "設定にアカウントを表示し、規約を開いて戻れる"` | 1 test passed | 1 passed | PASS |
| WT-57 | W-10 | simple | - | `flutter test test/screens_test.dart --plain-name "退会は確認してから1回だけ送り"` | 1 passed (validation, cancel, single send, message, no logout call) | 1 passed | PASS |
| WT-58 | W-10 | simple | - | `flutter test test/screens_test.dart --plain-name "退会の失敗は理由を示し"` | 1 passed (USER-006, AUTH-007, offline) | 1 passed | PASS |
| WT-59 | W-10 | simple | - | `flutter test test/screens_test.dart --plain-name "システム管理者には退会できない理由"` | 1 passed | 1 passed | PASS |
| WT-60 | W-10 | simple | - | `flutter test test/screens_test.dart --plain-name "設定と退会は文字サイズ2倍"` | 1 passed | 1 passed | PASS |
| WT-61 | W-10 | simple | - | `flutter test test/session_test.dart --plain-name "退会"` | 7 passed (success clears the token; failures keep the session; late success after logout) | 7 passed | PASS |
| WT-62 | W-01..09 | simple | - | in `spring-api`: `./gradlew test` | BUILD SUCCESSFUL, 0 failures | BUILD SUCCESSFUL, 258 tests, 0 failures (run by the main session; confirmed in the XML reports) | PASS |
| WT-63 | W-04 | simple | - | `W` without Authorization header | 401 `AUTH-001` | 401 AUTH-001 | PASS |
| WT-64 | W-02 | simple | user token | `W` body `{}` | 400 `VALIDATION-001`, message `パスワードを入力してください。` | 400 VALIDATION-001 with that message | PASS |
| WT-65 | W-02 | simple | user token | `W` body `{"password":"   "}` | 400 `VALIDATION-001` | 400 VALIDATION-001 | PASS |
| WT-66 | W-02 | simple | user token | `W` with no body, `Content-Type: application/json` | 400 `VALIDATION-001` | 400 VALIDATION-001 | PASS |
| WT-67 | API | simple | user token | `GET /api/v1/users/me/withdrawal` | 405 `COMMON-002` | 405 COMMON-002 | PASS |

## B7: legal text (standard)

| ID | Criterion | Runner | Precondition | Steps | Expected result | Actual result | Verdict |
|---|---|---|---|---|---|---|---|
| WT-69 | W-12 | standard | - | compare `app/lib/features/auth/legal_screen.dart` (terms art. 5, privacy 5 and 7) and the text of `withdrawal_screen.dart` with the TASK data table and the results of WT-02..06 | policy 5 and the screen name every erased item (email, nickname, password, pet name, microchip, symptom and memo, notifications) and the kept ones (species, breed, birth date, sex, weight, neutered; record date and weight; vaccination records); 設定 -> 退会 and irreversibility stated; policy 7 gives the contact route for suspended users. Current wording on breed and vaccine names is sufficient (C8) | all listed items and statements present (keyword script, and read by the test reviewer) | PASS |

## E: Android emulator (standard, after waves 1 and 2)

Debug build against the scratch server only: `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:18081` (the default points at 8080: do not use it). Screenshot per item.

| ID | Criterion | Runner | Precondition | Steps | Expected result | Actual result | Verdict |
|---|---|---|---|---|---|---|---|
| WT-70 | W-10, W-11 | standard | user signed in | account menu -> 設定 -> 利用規約, back, プライバシーポリシー, back (system back too) | email and nickname shown; both documents open and return to 設定 while signed in | 設定 shows email and nickname; 利用規約 and プライバシーポリシー open and return to 設定 signed in, by app-bar back and by system back | PASS |
| WT-71 | W-10 | standard | user signed in | 設定 -> 退会; read; enter wrong password with the real keyboard; confirm | erased and kept lists shown; error `パスワードが正しくありません。`; still signed in; submit button reachable above the keyboard | erased/kept lists shown; wrong password typed on Gboard keys: パスワードが正しくありません。, still signed in, row unchanged, 1 live token; button reachable above keyboard after scrolling (only its top edge visible before scrolling) | PASS |
| WT-72 | W-10 | standard | user with a pet | right password -> 退会する -> confirm; then system back; restart the app; try the old login | login screen with `退会が完了しました。ご利用ありがとうございました。` in non-error colour; back does not show signed-in screens; restart stays on login; login fails; DB row withdrawn | login screen with the completion message (grey, not error red); system back exits to the launcher; restart stays on login; old login refused; row withdrawn, pet 退会済み and deleted, 0 tokens | PASS |
| WT-73 | W-10 | standard | user lock held on the DB (request stays pending; the app times out after 10 s, so release within 5 s) | submit, tap again, press system back, release | progress shown; screen does not close; exactly one backend waits on a lock after the second tap; login screen with the completion message after release | progress shown; second tap: still 1 lock waiter; system back (keyboard closed) did not leave the screen; after release: completion message, row withdrawn. Release at 7.8 s, not within 5 s (app timeout is 10 s) | PASS |
| WT-74 | W-10 | standard | server stopped after sign-in | submit and confirm; restart server; reopen app | message `通信できず、退会できたか確認できませんでした…`; still signed in after reopening; users.deleted_at NULL | server stopped: 通信できず、退会できたか確認できませんでした…; after server restart and app reopen still signed in; deleted_at NULL | PASS |
| WT-75 | W-10 | standard | administrator signed in | 設定 -> 退会 | reason `システム管理者は退会できません。…` shown; no password field or button | administrator: reason shown, no password field, no button (also after scrolling) | PASS |
| WT-76 | W-10 | standard | font size largest | open 設定 and 退会 | no overflow or clipped text; all controls reachable | font_scale 2.0: settings, withdrawal (with keyboard, dialog, error) and admin variant wrap without clipping; controls reachable by scrolling; 0 overflow lines in logcat | PASS |

## Coverage review

| Criterion | Items |
|---|---|
| W-01 | 01-07, 23-27, 38-41, 45, 46, 78-80 |
| W-02 | 14, 15, 64-66 |
| W-03 | 16-18, 36, 37, 48 |
| W-04 | 08-10, 26, 28, 63 |
| W-05 | 11 |
| W-06 | 12, 13, 77 |
| W-07 | 19-22 |
| W-08 | 29-35, 38, 39, 42-47, 49, 77, 79 |
| W-09 | 40, 50-55, 80 |
| W-10 | 56-61, 70-76 |
| W-11 | 56, 70 |
| W-12 | 69 |

Not covered: the real 09:00 cron firing and a run at 00:00 JST (the job takes the date as an argument; the clock is not faked); several server instances (the limit is per process); iOS.

## Settled points

All former open points are settled by the Clarifications in TASK.md: C1 -> WT-38, 40, 41, 45, 79, 80; C2 -> WT-35, 47; C3 -> WT-18; C4 -> WT-13; C5 -> WT-28, 55; C6 -> WT-15; C7 -> WT-19 to 22; C8 -> WT-69.

## Environment and evidence

Run on 2026-12-24 (JST) against scratch PostgreSQL databases, with `app.jar` built at 00:33 JST after the last change under `spring-api/src/main`. The raw evidence stays outside the repository.

- B1 to B7: 71 PASS, 1 RECORDED (WT-55), 0 FAIL. Batch E: results pending.
- WT-63 to 67 ran on port 18082 with database daipetto_wd4 instead of 18084 with daipetto_wd3; same build.
- B3: the evidence names the holder, each waiter, its blocker and the blocked statement for all 16 items.
- B4: rounds overlapped where the rival got 403 (WT-45, 46) or `USER-003` in both-start-together rounds (WT-47). For WT-42, 43, 44 and 48 the codes alone do not show it per round; the ordered items in B3 prove those orders.
- Server logs: no deadlock. `ERROR` lines only in B2, from the failures that WT-24 and WT-25 cause on purpose.


Android regression (`app/integration_test/run.py`, 2026-12-24): all 11 tests passed. This is the first run after the Spring Boot 4 upgrade.
