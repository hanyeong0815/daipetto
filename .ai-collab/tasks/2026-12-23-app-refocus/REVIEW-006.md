# Review 6: 2026-12-23-app-refocus, execution of the app items

- Reviewer: test-reviewer (opus). Input: TEST-ITEMS-APP.md, results/app-*.md, `app/integration_test`, evidence in `<scratchpad>/run-app-*`
- Verdict: **INSUFFICIENT**. The E results are proven, but the E-31 fix is incomplete (AR-01, AR-02) and some D items have no result on the final code (AR-03)

## Evidence checked

- Complete E runs on the current `app/lib`: `final2.log` 30/30 PASS (11 flows, 7:08) and `runpy.log` (started by `run.py`) 30/30 PASS (7:09), E-31 included. SQL checks repeated after `final2`: same as the first run and as expected.
- The assertions were read in full; none found that cannot fail. E-31 failed before the fix and passes after it.
- Scratch copy of the current `app/`: `flutter analyze` no issues, 139 tests passed.
- D-12 method accepted: both token types match the pattern, and the device `grep` has a positive control. Plain `eyJ` also matches identifiers in the debug build.
- D-15 release part, run by the reviewer on the 02:02 release APK: no `usesCleartextTraffic`, `networkSecurityConfig` or `debuggable`; `allowBackup`=false.

## Findings

| ID | Severity | Finding | Disposition |
|---|---|---|---|
| AR-01 | P2 | After the 403, 「再試行」 that fails with a connection error shows the old user list again. Riverpod keeps the old value through each error, and `keepsData` looks only at the latest one. A 500 takes the same path, as does `AsyncStateView` (both read, not run). Reproduced with a widget test. The data must stay hidden until a load succeeds | open |
| AR-02 | P2 | A suspend or role change rejected with 403 only shows a message; the list with e-mail addresses stays. `_run` in `admin_user_screen.dart` reloads on 400, 404 and 409, not 403. Reproduced with a widget test | open |
| AR-03 | P2 | D items ran on builds older than the 03:02 changes. D-10 has no passing result; D-03 and D-07 cover screens changed since (banner, password field); D-14 and D-15 used the 02:02 release APK; the D-17 record is still FAIL and D-15 still "not run" | open |
| AR-04 | P3 | `run.py` checks the name of the `--psql` database, not that the API on `--port` uses it. With the port of a development server, 31 accounts are written there before the SQL step. Check that the first account exists through `--psql` before going on | open |
| AR-05 | P3 | Home health and vaccination sections, the notification count and the pet detail title and edit button read the old value without `keepsData`. Only the user's own data, so not a release blocker | open |

401 and 410 need no change in `keepsData`: an ended session goes to login, PET-002 (401) after a successful load needs an ownership change that the API does not offer, and the API does not return 410.

The integration test can stay: no secrets (random password per run), start command in `run.py` and linked from docs/11, device time zone restored. Its data stays in the disposable database.

## Rerun after the fixes

New widget tests for AR-01 and AR-02; the E run; D-03, D-07, D-10, D-14, D-15, D-17.

Not checked: iOS, a physical device, most D screenshots, the D items on the final build.

## Disposition (main session)

- AR-01, AR-02: fixed (`hidesData`, also in `AsyncStateView`; a denied action reloads the list), with the reviewer's probes as tests.
- AR-04: fixed: `run.py` refuses port 8080 and checks that the API uses the `--psql` database.
- AR-05: pet detail fixed. The home sections and the notification count are accepted (own data only).

## Code review of these fixes (opus feature reviewer, tree `248179b0`): ACCEPTED

| ID | Severity | Finding | Disposition |
|---|---|---|---|
| F4-01 | P3 | Pet detail title and edit button return after a 404 followed by another error | fixed, test added |
| F4-02 | P3 | The overlay style also changed the navigation bar | fixed: status bar fields only |
| F4-03 | P3 | `run.py` accepted a physical device and 8080 as second port; time zone restore order | fixed |

## Rerun

- E: 30/30. D-07, D-10, D-14, D-15, D-17: PASS. D-03: behavior as expected, outdated banner text in the item corrected (see results/app-D.md). AR-03 closed.
- Left as is: offline, home repeats the connection message in each failed section.
