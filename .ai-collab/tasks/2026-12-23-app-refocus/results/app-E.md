# Results: app-E (kind E, 30 items), 2026-12-23

Final run: 29 PASS, 1 FAIL (E-31), 0 BLOCKED. `flutter test` exit 1 (10 of 11 flows), 455 s for the command including build; flows ran 6 min 49 s (target 3 min not met). Evidence: `<S>` = `<scratchpad>/run-app-E/`: `final.log` (`E2E PASS <id>` lines), `final-sql.txt`, `e31-after-403.png`.

| ID | Actual (short, concrete) | Verdict |
|---|---|---|
| E-01 | 201 then login with message; second 409 with message, input kept. SQL 1 row, ROLE_USER, ACTIVE, `$2` | PASS |
| E-02 | wrong password 401 + message, no refresh, still on login; then 200 and greeting | PASS |
| E-03 | all empty messages, `未読の通知 0件`, `評価：データ不足`, no score, no spinner or retry | PASS |
| E-04 | D+1 disabled; 201; on pets and home; API values equal input (RABBIT, D, 999.99, MALE, neutered, 15 digits) | PASS |
| E-05 | PATCH 200; 6 fields `未登録`, うさぎ, 済み; cancel sends nothing; DELETE 200, gone. SQL cleared columns NULL, RABBIT, neutered, deleted_at set | PASS |
| E-06 | expected message and 再試行 on 5 screens (3 sections on analysis), B-secret never shown, no refresh. SQL uB pet unchanged | PASS |
| E-07 | default D; double tap: 1 POST 201; listed with full texts | PASS |
| E-08 | D+1 disabled; PATCH 200; 4.6 kg without symptom/memo. SQL D, 4.60, symptom NULL, memo NULL | PASS |
| E-09 | 404, `存在しない健康記録です。`, input kept; after discard record gone. SQL 1 record for P1 (deleted) | PASS |
| E-10 | all listed values, chart, 3 records newest first, Rabies D+1y not overdue | PASS |
| E-11 | V-past `1日超過`, V-today `今日`, V-next `あと1日`, V-409 `あと30日`, in order | PASS |
| E-12 | default D; 201; `今日`. SQL SCHEDULED, D, 100 chars, reminded_date NULL | PASS |
| E-13 | D+1 disabled; under 完了 with `接種日 D`. SQL COMPLETED, D | PASS |
| E-14 | CANCELLED, SCHEDULED D+5 `あと5日`, then absent from API and app. SQL reminded_date NULL, deleted_at set | PASS |
| E-15 | 409, `現在の状態では変更できません。`, moved to 完了. SQL COMPLETED | PASS |
| E-16 | nickname, 3 pets, 6件, order 1日超過/今日/あと1日/あと30日, no Rabies, tap opens P3 vaccinations | PASS |
| E-17 | P2 `体重 4.4 kg（D）`, `前回より +0.2 kg`, symptom D-10; P1, P3 empty; tap opens P2 records | PASS |
| E-18 | GET on tab selection; newest first; 1 without 未読, 5 with; title, message; `D 00:30` | PASS |
| E-19 | double tap: 1 PATCH 200; 4件 on home | PASS |
| E-20 | 4 PATCH all 200; no 未読, button gone, 0件. SQL 6 read with read_at; uB unread | PASS |
| E-21 | list without age; detail `1歳` | PASS |
| E-22 | 8x 401 AUTH-001, 1 refresh 200, all 8 resent 200 (17 calls), stayed on home; old token 401 AUTH-003; next pull all 200 | PASS |
| E-24 | cancel no request; no stored token; logout 200 before uB login; no uA data on any frame; re-login loads pets. SQL uA 0, uB 1 | PASS |
| E-25 | spinner while held; both responses delivered after uB login; only uB data, no snackbar, uB logged in | PASS |
| E-28 | no `ユーザー管理`; push ends on home; no admin request | PASS |
| E-29 | 20 cards; `該当 25名`, 1/2 (01-20), 2/2 (21-25); status=SUSPENDED&page=0 only 03; no-match text; own card `（自分）` without menu | PASS |
| E-30 | cancel sends nothing; dialogs show nickname and email; SUSPENDED + refresh 401 AUTH-003; ACTIVE; admin; user; labels follow | PASS |
| E-31 | 403 AUTH-005, message shown, logged in, no refresh, BUT all 20 user cards and `該当 25名` stay on screen with action menus | **FAIL** |
| E-32 | (pull needed, tab selection sends nothing) 401, 1 refresh 401 AUTH-003, login with expiry message, no stored token; login `利用停止中のアカウントです。`. SQL uS 0 active | PASS |
| E-33 | 3 sections with the message; health and vaccinations work; each 再試行 loads; E-10 values | PASS |

## E-31 failure

Reproduce: log in as a system admin, open ユーザー管理, demote that admin from another client, pull to refresh.
Response: `GET /api/v1/admin/users ... -> 403 AUTH-005`. Screen: red banner `アクセス権限がありません。` + 再試行 above the old list of 20 users (email addresses, `︙` menus). Expected: no user cards.
Cause: `app/lib/features/admin/admin_user_screen.dart` (line 246-255) renders `value.when(skipError: true, ...)` with a `PinnedHeaderSliver` banner for every error that has earlier data, without distinguishing 403. This came with the change of 01:42 (during this run series).

## Observations (not judged)

- E-32: after the rejected refresh one more `GET /api/v1/pets` goes out without a token (401 AUTH-001). No loop.
- `app/lib` was edited while testing (01:41-02:29; `core/widgets/async_state_view.dart` at 02:29, `home_screen.dart` at 02:11). The final build was started at 02:24:54, so a change saved after the build compiled is not covered. `AsyncStateView` also keeps old data on refresh errors: whether 403/404 should clear it on other screens was not tested.
- `lock-build` held by this runner was gone when the final run ended (`rmdir: No such file`): another process removed it.

## Environment and command

Emulator emulator-5554 (Pixel_8), device time zone Etc/GMT+12 (restored to GMT, auto_time_zone 1), Spring 18081 (1-minute access token), 18084, analysis 18082, DB daipetto_refocus. `env/app-18081.apk` reinstalled after every run. Test files: `app/integration_test/app_flow_test.dart`, `support.dart`.

```
bash <S>locked.sh final   # locks, seed.py + seed.sql, time zone, then:
flutter test integration_test/app_flow_test.dart -d emulator-5554 \
  --dart-define=API_BASE_URL=http://10.0.2.2:18081 --dart-define=ANALYSIS_DOWN_URL=http://10.0.2.2:18084 \
  --dart-define=E2E_SUFFIX=<ts> --dart-define=E2E_PASSWORD=<fixture> --dart-define=E2E_OTHER_PET_ID=<id>
bash <S>verify.sh
```

## Second complete run, final code (2026-12-23)

After the fix of E-31 (403 and 404 drop visible data) with a rebuilt server and app: **30 PASS, 0 FAIL**; flows 7 min 8 s; final SQL state as expected.

Third complete run through `app/integration_test/run.py` after the fixes of REVIEW-006: **30 PASS, 0 FAIL** (6 min 39 s). The small fixes F4-01 to F4-03 came after its build; the unit and widget tests (143) and the device items cover the app part.
