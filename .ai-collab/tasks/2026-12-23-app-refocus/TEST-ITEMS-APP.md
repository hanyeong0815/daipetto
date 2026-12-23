# Test items: 2026-12-23-app-refocus (Flutter app, Part B)

Scope: TASK.md Part B, `app/` against the real API on an Android emulator. Expectations come from TASK.md (with its decisions) and docs/02, 05, 07, 08, 09. iOS is not testable on this machine.

Items: E 30 (standard), D 17 (standard 12, simple 5), total 47.

## Shared setup

- One emulator, Pixel_8 (android-34, x86_64). Spring `http://10.0.2.2:18081` with a 1-minute access token, analysis-api 18082, DB `daipetto_refocus`. Never port 8080, database `daipetto`, or `.env` files. Do not record passwords or tokens.
- **Locks.** Emulator lock: held for the whole E run and for each D item that uses the device. Build lock: only one `flutter` build or test in `app/` at a time (E run, D-14, D-17). The E run replaces and then uninstalls the app, so D installs its APK again afterwards.
- Device-wide settings (time zone, font scale, airplane mode, rotation, `wm`) are changed only while holding the emulator lock and restored in a `finally` / `trap`, also after a failure.
- **Separate accounts.** A login revokes the other sessions of the same user, so E and D never share a user.
- `D` = JST today, computed by the test from UTC+9, not with the app's `jst.dart`. Do not run across 00:00 or 09:00 JST (date change, reminder scheduler).
- SQL runs on the host with `env.sh psql daipetto_refocus`. The server has no access log: count refreshes with `refresh_tokens` rows (each refresh adds one).

Kind E: `app/integration_test/app_flow_test.dart`, target 3 minutes (one 65 s wait).

- Run: `flutter test integration_test/app_flow_test.dart -d emulator-5554` with `--dart-define` for `API_BASE_URL`, the run suffix `<ts>`, the fixture password and the seeded ids. The file stays in the repository: no scratchpad path, password or fixed id in it; it fails with a clear message when a define is missing.
- Before the run: `settings put global auto_time_zone 0`, `cmd alarm set-timezone Etc/GMT+12`; the test first asserts that the device date is D-1 (true until 21:00 JST). Restore GMT and `auto_time_zone` afterwards.
- The test wraps the real `HttpClientAdapter` (`httpAdapterProvider`, retry disabled as in `main.dart`) to record method, path, status and code, and to hold or redirect chosen requests. It clears secure storage at the start.
- "Elsewhere" = a direct HTTP call from the test with the app's latest access token; reload a screen first if that token is older than 45 s. Never log in again as the user of the app.
- SQL checks run after the test, so they show final states only; intermediate states are read through the API.
- One `testWidgets` per flow, item ID in each `reason:`. After a failure the rest of that flow is BLOCKED. Order: (1) E-01, 02; (2) E-03; (3) E-16, 17, 21, 10, 11, 33; (4) E-18 to 20; (5) E-04, 05, 07 to 09, 12 to 15; (6) E-06, 28, 22; (7) E-25, 24; (8) E-29 to 31; (9) E-32.
- E-33: start Spring with `env.sh spring 18084 daipetto_refocus 1` before the run and stop it afterwards (memory).

Kind D: `app-18081.apk` from the scratchpad `env/`, `adb install -r`, screenshots or dumps as evidence. D-15 to D-18 need no device.

Seed (host script: API, plus SQL for roles, status and notifications), emails `app-<name>-<ts>@example.com`:

- `uA`: exactly 3 pets. `P1`: birth date D minus 1 year, no records. `P2`: records D-20 4.00 kg, D-10 4.20 kg with a symptom, D 4.40 kg; vaccination `Rabies` COMPLETED on D. `P3`: no records; vaccinations `V-past` D-1, `V-today` D, `V-next` D+1 (`reminded_date` set), `V-409` D+30. 6 unread VACCINATION notifications with different `created_at`, one at `<D> 00:30:00`, none later than now.
- `uB`: pet `B-secret`, 1 unread notification. `uE`: no data. `uS`: plain user. `adm`, `adm2`: ROLE_SYSTEM_ADMIN. `app-page-01-<ts>` to `app-page-25-<ts>` with nickname `app-page-<ts>-NN`; number 03 suspended.
- D only: `dA` (2 pets, one with a 50-char name; records, one overdue vaccination, 1 unread notification), `dAdm` (ROLE_SYSTEM_ADMIN).

## Items: kind E (integration)

| ID | Criterion | Runner | Precondition | Steps | Expected result | Actual result | Verdict |
|---|---|---|---|---|---|---|---|
| E-01 | B-02 SC-002, B-07 | standard | No user with this email | Register `app-new-<ts>@...` (password, confirmation, nickname, both agreements). Register the same email again | First: 201, back on login with `会員登録が完了しました。ログインしてください。`. Second: 409, `既に登録済みのメールアドレスです。`, input kept. SQL: 1 row, `ROLE_USER`, `ACTIVE`, password starts with `$2` | | |
| E-02 | B-02 SC-001 | standard | E-01 user | Login with a wrong password, then the correct one | First: 401, `メールアドレスまたはパスワードが正しくありません。`, no `/auth/refresh` call, still on login. Second: 200, home shows `こんにちは、<nickname>さん！` | | |
| E-03 | B-07, B-09 empty | standard | Logged in as `uE` (no data) | Open home, pets, notifications. Create one pet; open its health, vaccinations, analysis | Home: app description, `ペットを登録する`, `未読の通知 0件`; pets `ペットが登録されていません。`; notifications `通知はありません。…`. New pet: health and vaccination empty messages; analysis `体重の記録がまだありません。`, `評価：データ不足` without a score, `ワクチン接種予定や接種の履歴がまだありません。`. No error, no spinner left | | |
| E-04 | B-02 SC-004/005, six types | standard | `uA` | Create a pet: type `うさぎ`, name 50 chars, breed 100, birth date D (check D+1 in the picker), gender, weight 999.99, neutered, microchip 15 | D+1 not selectable; 201; listed on pets and home without restart. SQL: `pet_type`=RABBIT, `birth_date`=D, every other column equals the input, `user_id`=uA | | |
| E-05 | B-02 SC-005/006 | standard | E-04 pet | Edit: new name; clear breed, birth date, weight, microchip; gender 未設定; save. Delete: cancel the dialog, then confirm | Edit 200; detail shows `未登録` for the cleared fields, type still `うさぎ`, neutered still `済み`. Cancel sends no request. Confirm: 200, gone from list and home. SQL: cleared columns NULL, `pet_type`=RABBIT, `neutered`=true, `deleted_at` set | | |
| E-06 | B-02 ownership, B-03 | standard | `uA` logged in; uB's pet id | Push `/pets/{B}`, then its `/edit`, `/health`, `/vaccinations`, `/analysis` | `飼い主が異なります。` on detail and edit; `存在しないペット、または他のユーザーのペットです。` on the others (each analysis section); each with `再試行`. `B-secret` never shown; still logged in. No `/auth/refresh` is caused by a PET-002 response (one after an AUTH-001 is allowed). SQL: uB rows unchanged | | |
| E-07 | B-02 SC-007, B-05 | standard | `P1` without records | Add a record: default date, weight 4.5, symptom 255 chars, memo 1000 chars; tap save twice without pumping in between | Default date D (device date is D-1); exactly 1 POST (201); listed. SQL: 1 row, `recorded_date`=D, weight 4.50, full texts | | |
| E-08 | B-02 SC-007, B-05 | standard | E-07 record | Edit: check D+1 in the picker; clear symptom and memo; weight 4.6; save | D+1 not selectable; 200; the list shows 4.6 kg without symptom and memo. SQL: `symptom`, `memo` NULL, weight 4.60, `recorded_date`=D | | |
| E-09 | 404 elsewhere | standard | E-08 record shown in the list | Open its edit form, delete the record elsewhere, save; close the form | `存在しない健康記録です。` in the form, input kept; after closing (discard) the record is gone from the list. SQL: no new row | | |
| E-10 | B-09, B-05 | standard | `P2` | Open analysis; expand the record list | Reference-value notice. `最新 4.4 kg`, `最初の記録からの変化 +0.4 kg`, `変化率 +10.0%`, chart present, 3 records, newest first. `60 / 100点`, `評価：注意`, `対象期間 <D-29> 〜 <D>`, `減点 30点` (体重の変化), `減点 10点` (症状の頻度). `Rabies`: `推奨（前回の接種の1年後） <D + 1 year>`, `前回の接種日 <D>`, not overdue | | |
| E-11 | B-05, B-02 SC-016 | standard | `P3` as seeded | Open vaccinations | In this order: `V-past` `1日超過`, `V-today` `今日`, `V-next` `あと1日`, `V-409` `あと30日` | | |
| E-12 | B-02 SC-016, B-05 | standard | `P3` | Add a vaccination with a 100-char name and the default date | Default date D; 201; listed as `今日`. SQL: `SCHEDULED`, `scheduled_date`=D, full name, `reminded_date` NULL | | |
| E-13 | B-02 SC-016, B-05 | standard | `P3` | Complete `V-today`: check D+1 in the picker, keep the default date | D+1 not selectable; moves to 完了 with `接種日 <D>`. SQL: `COMPLETED`, `completed_date`=D | | |
| E-14 | B-02 SC-016 | standard | `P3`; seed set `reminded_date` of `V-next` | Cancel `V-next` (confirm), re-register with D+5, delete (confirm). After each step GET the list elsewhere | CANCELLED; then SCHEDULED with `scheduledDate`=D+5 and `あと5日` in the app; then absent from the API and the app. SQL: `reminded_date` NULL, `deleted_at` set | | |
| E-15 | 409 elsewhere | standard | `V-409` shown as scheduled | Complete it elsewhere; tap 中止 in the app and confirm | `現在の状態では変更できません。`; the list reloads and shows it under 完了. SQL: `COMPLETED` | | |
| E-16 | B-02 SC-003, B-05 | standard | `uA` as seeded | Open home; tap the `V-past` entry | Nickname, 3 pets, `未読の通知 6件`; scheduled entries in order `1日超過`, `今日`, `あと1日`, `あと30日`; `Rabies` (completed) absent; the tap opens the vaccinations of `P3` | | |
| E-17 | B-02 SC-003 health summary | standard | `uA` as seeded | Read 健康の記録 on home; tap the `P2` card | `P2`: `体重 4.4 kg（<D>）`, `前回より +0.2 kg`, `症状 …（<D-10>）`; `P1`, `P3`: `健康記録はまだありません。`; the tap opens the health records of `P2` | | |
| E-18 | B-02 SC-012, B-05 | standard | 6 unread; home shown | Mark the newest notification read elsewhere, then select the notification tab | A new GET is sent on selection; newest first; that one has no `未読`, 5 have; title, message; the seeded one shows `<D> 00:30` although the device date is D-1 | | |
| E-19 | B-02 SC-012 | standard | E-18 state | Tap one unread twice; return to home | 1 PATCH (200); its `未読` disappears; home shows `未読の通知 4件` | | |
| E-20 | B-02 SC-012 mark all | standard | E-19 state; 4 unread | Tap `すべて既読にする`; return to home | Exactly 4 PATCH (all 200), no `未読`, button gone, home 0件. SQL: all 6 of uA `is_read` with `read_at`; uB's notification still unread | | |
| E-21 | B-02 SC-004/006, B-05 | standard | `P1` with birth date D minus 1 year | Open the pet list, then its detail | List: name, type, breed, weight, no age (decision). Detail: `年齢` is exactly `1歳` (the device date would give `11か月`) | | |
| E-22 | B-03 | standard | `uA` on home; wait 65 s | Pull to refresh home | At least 3 requests get 401 AUTH-001, exactly 1 POST `/auth/refresh` (200), every request then succeeds, never the login screen. The old refresh token, sent elsewhere afterwards, gets 401 AUTH-003 and the app keeps working | | |
| E-24 | B-04, B-03 | standard | `uA`, all tabs visited | Logout from the account menu (cancel once, then confirm); check secure storage; login `uB`; visit all tabs; logout and login `uB` again at once; open pets | Cancel does nothing. Login screen; no stored refresh token; `/auth/logout` 200 for uA before the uB login request. uB starts on home and sees only uB data; no uA name or pet on any frame. After the quick re-login pets load. SQL: uA 0 active tokens, uB exactly 1 | | |
| E-25 | B-04, B-07 loading | standard | `uA`; adapter holds GET `/pets/{P2}` and `/notifications` | Open `P2` and reload notifications; logout; login `uB`; release the held uA responses; pump 2 s | While held, `P2` shows a progress indicator, not an empty or error state. After release (the test asserts both were delivered) uB screens still show only uB data, no message, uB stays logged in | | |
| E-28 | B-02 SC-015 permission | standard | `uA` | Open the account menu; push `/admin/users` | No `ユーザー管理` entry; home is shown; no `/admin/users` request | | |
| E-29 | B-02 SC-015 | standard | `adm`; 25 page users, `app-page-03` suspended | Open user management; search `app-page-<ts>`; next page; filter 停止中; search a string that matches nobody; search the email of `adm` | Unfiltered: 20 cards per page. Search: `該当 25名`, page `1 / 2` with 20, `2 / 2` with 5, ID order. Filter: request has `status=SUSPENDED&page=0`, only `app-page-03`. No match: `該当するユーザーはいません。`. Own card shows `（自分）` and no action menu | | |
| E-30 | B-02 SC-015 | standard | `adm`; the test logged in as `app-page-01` elsewhere | Suspend `app-page-01` (cancel once, then confirm), activate it; promote `app-page-02`, then demote it. After each step GET the user list elsewhere with the `adm2` token | Cancel sends nothing; every dialog shows nickname and email of the target. SUSPENDED and the refresh token of `app-page-01` gets 401 AUTH-003; then ACTIVE; ROLE_SYSTEM_ADMIN; ROLE_USER. The card label follows each time | | |
| E-31 | B-02 permission lost during use | standard | `adm` on user management; `adm2` token | Demote `adm` elsewhere; pull to refresh; restore the role of `adm` elsewhere | `アクセス権限がありません。`; no user cards; still logged in; no `/auth/refresh` caused by the 403 | | |
| E-32 | B-03, B-04 session ended by the server | standard | `uS` on home; `adm2` token | Suspend `uS` elsewhere; open pets; then log in as `uS` | 401, exactly 1 `/auth/refresh` (401 AUTH-003), no loop; login screen with `ログインの有効期限が切れました。もう一度ログインしてください。` (decision); no stored refresh token. Login: `利用停止中のアカウントです。`. SQL: 0 active tokens of uS | | |
| E-33 | B-07, B-09 analysis-api down | standard | `uA`; second Spring on 18084 without analysis-api; the adapter sends only `/analysis/` paths to 18084 | Open `P2` analysis; open health and vaccinations; stop redirecting; press each `再試行` | 3 sections each show `分析サービスを利用できません。時間をおいて再度お試しください。`; the other screens work; still logged in; each retry loads its section (values of E-10) | | |

## Items: kind D (device)

| ID | Criterion | Runner | Precondition | Steps | Expected result | Actual result | Verdict |
|---|---|---|---|---|---|---|---|
| D-01 | B-03, B-04 | standard | Logged in as `dA` | Force-stop and relaunch twice. Then logout, force-stop, relaunch, press back | Both relaunches reach the home of `dA` without login (the second proves that the rotated token was saved). SQL: each relaunch adds 1 token row, exactly 1 active. After logout: login screen, no previous data; back leaves the app; 0 active | | |
| D-02 | B-07 offline at start | standard | `dA` logged in, force-stopped, airplane mode on | Launch; airplane mode off; `再試行` | `サーバーに接続できません。通信環境を確認してください。` with `再試行` and `ログアウト`, not the login screen, no crash; retry reaches home | | |
| D-03 | B-07 offline in use | standard | `dA` on home; airplane mode on | Pull to refresh; open a pet that was not opened before; go back. Airplane mode off, open the health form, fill it, airplane mode on, save; airplane mode off, save again | Home keeps its data and shows `サーバーに接続できません。通信環境を確認してください。`; the pet shows the connection message with `再試行`; the form shows it within 15 s and keeps the input; the second save works. SQL: exactly 1 new row. Never logged out | | |
| D-04 | B-04 offline logout | standard | `dA` logged in; airplane mode on | Logout, force-stop, airplane mode off, relaunch | Login screen at once, and again after relaunch. The server token may stay active until it expires: record the count, do not judge it | | |
| D-05 | B-02 back and unsaved input | standard | Logged in as `dA` | System back from pet detail, health, vaccinations, analysis; from an edited pet form and an edited health form (cancel, then discard); from an untouched form; from each tab root | Back to the previous screen. Edited: `入力内容を破棄しますか？`; cancel keeps the input, `破棄する` closes, nothing saved (SQL). Untouched closes at once. Tab root: launcher; reopening shows the app signed in. Never login or splash | | |
| D-07 | B-02 keyboard | standard | Login, register, pet form, health form | Focus the lowest text field first, then the others | The focused field is above the keyboard; the submit button is reachable by scrolling; `adb logcat -d` has no `overflowed by` | | |
| D-08 | B-02 font scale 2.0 | standard | Font scale 2.0; long pet name; `dA` and `dAdm` | Home, delete dialog, date picker, account menu, admin filter sheet and user menu (the screens themselves are covered by widget tests) | All actions readable and reachable; no `overflowed by` in logcat. Reset to 1.0 | | |
| D-09 | B-02 rotation, small display | standard | Pet form with input | Rotate and back (`accelerometer_rotation 0`, `user_rotation 1`, then 0). `wm size 720x1280`, `wm density 320`: home, pet form, health form, analysis, user management | Input kept after both rotations; everything reachable by scrolling; no `overflowed by` in logcat. `wm size reset`, `wm density reset`, rotation settings restored | | |
| D-10 | B-02 accessibility labels | standard | Every screen with data | `uiautomator dump` per screen (repeat the first one: Flutter builds semantics only after an accessibility client connects) | Every clickable node has text or content-desc; edit and delete buttons name their target; `未読` and `…日超過` are present as text | | |
| D-12 | B-03 token exposure | standard | `adb logcat -c`; debug APK | Login, use, relaunch, logout; `adb logcat -d`. Login again; `run-as com.daipetto.app` and grep all app files for `eyJ` | Logcat has no `eyJ`, `Bearer `, or fixture password. While logged in no app file contains a plain-text JWT. Record only match counts | | |
| D-13 | B-06 backup off | simple | App installed | `adb shell dumpsys package com.daipetto.app` | The package is found; its flags do not contain `ALLOW_BACKUP` | | |
| D-14 | B-06 release build | standard | No E run and no other build in `app/` | `flutter build apk --release --target-platform android-x64` twice: without a define, and with `--dart-define=API_BASE_URL=https://daipetto.invalid`. Copy each APK to the scratchpad, clear app data, install, launch; on the second try to log in | First: only the text `API_BASE_URL が指定されていません。…`, no login. Second: login screen, no crash; login shows `サーバーに接続できません。通信環境を確認してください。` | | |
| D-15 | B-06 no cleartext in release | simple | Second APK of D-14 | `aapt2 dump xmltree --file AndroidManifest.xml <apk>`; the same on the debug APK | Release: no `usesCleartextTraffic`, no `networkSecurityConfig`, no `debuggable`; `allowBackup`=false. Debug (control): `usesCleartextTraffic`=true | | |
| D-16 | B-01 ids | simple | Debug APK | `aapt2 dump badging <apk>`; list `app/`; grep `PRODUCT_BUNDLE_IDENTIFIER` in `app/ios/Runner.xcodeproj/project.pbxproj` | package `com.daipetto.app`, INTERNET, label `Daipetto`; platform folders only `android` and `ios`; bundle id `com.daipetto.app` (tests: `.RunnerTests`) | | |
| D-17 | B-08 | simple | After the E run; no other build in `app/` | In `app/`: `flutter analyze && flutter test && flutter build apk --debug` | Exit 0, `No issues found!`, all tests pass, none skipped, APK produced | | |
| D-18 | Exclusion | simple | - | `grep -rn -e symptoms/summary -e /hospitals -e /reservations app/lib` | No match | | |
| D-19 | B-02 resume refetch, B-03 | standard | `dA` on the notification tab, 1 minute token | HOME key; insert a notification for `dA` with SQL; wait 65 s; bring the app back (no pull to refresh); then open home | The new notification appears without a pull; home count is +1; still logged in. SQL: exactly 1 new token row | | |

## Already covered by `app/test` (not repeated)

| Behavior | File |
|---|---|
| No refresh for a business 401, background revoke, next login waits for it, single refresh for parallel 401s, rejected vs. network refresh failure, no retry loop, old-session responses, logout with server error, serialized token writes | `session_test.dart` |
| JST day change at 15:00 UTC, invalid dates, release URL rules, router guards, timeout/connection texts, register input rules | `core_test.dart` |
| Login/register validation, suspended message, admin menu entry, offline retry screen | `screens_test.dart` |
| Pet validation, full-width weight, double tap, discard confirmation, edit reload, delete failure | `pets_test.dart` |
| Health record ordering, empty/error, edit body, double tap, delete 404 | `health_test.dart` |
| Vaccination sections, validation, cancel 409, re-register/delete requests | `vaccinations_test.dart` |
| Chart with 1 point or equal values, per-section analysis errors | `analysis_test.dart` |
| Read-once, failed read, mark all in groups of 4 with failures, refetch on tab selection | `notifications_test.dart` |
| Admin paging fallback, stale search response, self row | `admin_test.dart` |
| Partial failure on home, health summary (limit of 3, failure per pet), refetch on resume | `home_test.dart` |
| 2x text size per screen (widget level; D-08 checks the device) | most files |

## Coverage review

Reviewed before execution by the test reviewer: READY, corrections applied in this file.

| Criterion | Items |
|---|---|
| B-01 | D-16 |
| B-02 | E-01 to E-21, E-28 to E-31, D-05, D-07 to D-10, D-19 |
| B-03 | E-06, E-22, E-24, E-32, D-01, D-12, D-19 |
| B-04 | E-24, E-25, E-32, D-01, D-04 |
| B-05 | E-04, E-07, E-08, E-10 to E-13, E-16, E-18, E-21 |
| B-06 | D-13 to D-15 |
| B-07 | E-03, E-06, E-25, E-33, D-02, D-03; error and retry per screen in widget tests |
| B-08 | D-17 |
| B-09 | E-03, E-10, E-33 |
| Exclusion | D-18 |

- Dropped: E-23 (same path as E-32, saves 65 s), E-26 and E-27 (widget tests and D-03), D-06 (merged into D-05), D-11 (now E-33, no second APK). Added: D-19.
- Not covered: iOS, real TalkBack speech, a release build against a real https server, a save whose response is lost after the server stored it (no idempotency key).

## Environment and evidence
