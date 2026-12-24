# Results: runner app-D (kind D, standard)

PASS 11, FAIL 1, BLOCKED 0 (12 items). D-13, D-15 to D-18 are another runner's.

| ID | Actual | Verdict |
|---|---|---|
| D-01 | relaunches reached home; token rows 3->5, active 1; after logout+relaunch: login screen, back -> com.google.android.apps.nexuslauncher, active tokens 0; 8/8 checks. Evidence: D-01-relaunch1/2.png, D-01-logout.png, D-01-relaunch-after-logout.png, D-01-back.png | PASS |
| D-02 | offline start showed connection message + 再試行/ログアウト; retry reached home; 4/4 checks. Evidence: D-02-offline.png, D-02-retry.png | PASS |
| D-03 | offline refresh banner '更新できませんでした。…'; form message 2.2s after save, input kept; rows 3->4; 8/8 checks. Evidence: D-03-home-offline.png, D-03-pet-offline.png, D-03-form-offline.png, D-03-form-saved.png | PASS |
| D-04 | login screen 2.5s after confirm and again after relaunch online; server active tokens of dA: 1 (not judged); 2/2 checks. Evidence: D-04-offline-logout.png, D-04-relaunch.png | PASS |
| D-05 | back from detail/health/vaccinations/analysis, edited and untouched forms, 3 tab roots; SQL unchanged Mugi/4/2; 21/21 checks. Evidence: t2b.log, D-05-*.png | PASS |
| D-07 | register fields ['メールアドレス', 'パスワード（英字と数字を含む8文字以上）', 'パスワード確認', 'ニックネーム']; keyboard top [1200, 1428, 1517] px of 2400; overflow lines 0; 18/18 checks. Evidence: t3-07.log, D-07-*.png | PASS |
| D-08 | date picker labels ['閉じる', '日付の選択\n12月23日(水)', '入力に切り替え', '年を選択\n2026年12月', '2026年12月23日水曜日, 今日', '前月', '来月', '1, 2026年12月1日火曜日']; font scale 2.0: home, account menus, delete dialog, 2 date pickers, filter sheet, user menu; overflow lines 0; 23/23 checks. Evidence: t3b.log, D-08-*.png | PASS |
| D-09 | pet form input kept in landscape and back; 720x1280@320 home/pet form/health form/analysis/user management; overflow lines 0; 10/10 checks. Evidence: t3b.log, D-09-*.png | PASS |
| D-10 | 22 screens/overlays: no unlabelled clickable node (empty text fields carry the label in hintText, which uiautomator dump omits; read with a UiAutomation helper). 未読 and …日超過 present as text; health '<date>の記録を編集/削除', 'Rabiesを削除', 'このペットを削除' name the target. NG: the pet detail edit button is only '編集' (app/lib/features/pets/pet_detail_screen.dart, tooltip: '編集'). Evidence: t3b.log, D-10-scan.json, D-10-*.png | FAIL |
| D-12 | logcat 3686 lines: eyJ 0, 'Bearer ' 0, password 0. Logged in, 8 app files (run-as): password 0, JWT-shaped (eyJ.eyJ.sig) 0 (positive control on device matches; app access/refresh tokens have that shape). Literal 'eyJ' only in the debug build's kernel_blob.bin (Dart source identifiers such as keyJ), 'Bearer ' only in kernel_blob.bin and isolate_snapshot_data (source code of the header); secure storage files contain neither. Evidence: t2.log, D-12-files.txt, x2.py, x3.py | PASS |
| D-14 | no define: only "API_BASE_URL が指定されていません。--dart-define=API_BASE_URL=https://... を付けてビルドしてください。"; with https://daipetto.invalid: login screen, login shows the connection message, app alive; 5/5 checks. Evidence: t4.log, build.log, build-*.log, release-*.apk, D-14-*.png | PASS |
| D-19 | "D19-57811" shown on resume; home unread 1->2; token rows 8->9, active 1; 5/5 checks. Evidence: D-19-before/resume/home.png | PASS |

## Environment

- Emulator Pixel_8 (`emulator-5554`, API 34), debug APK `env/app-18081.apk`; release APKs built by this run from the working tree (`--target-platform android-x64`).
- Spring 18081 (1-minute access tokens), analysis 18082, DB `daipetto_refocus`. `env/app.jar` was built at 01:29, before the health record ordering change in the working tree.
- Fixtures: `dA`, `dAdm` seeded by `seed.py`. Device settings restored.
- Scripts and screenshots (temporary): `<scratchpad>/run-app-D/` (`lib.py`, `t1.py` to `t4.py`, `hint/H.java`).

## Rerun on the final code

D-07, D-10, D-14, D-15, D-17 PASS; D-03 FAIL (expected wording only). Fresh DB and fixtures; final APKs from `<scratchpad>/env/`.

| ID | Actual | Verdict |
|---|---|---|
| D-03 | Offline: home and notifications keep data with an error banner and 再試行; unopened pet shows the connection message with 再試行; save message after 2.2 s, input kept; second save works; rows 3->4; never logged out. NG: the expected text `更新できませんでした。…` is no longer shown, the banner holds only `サーバーに接続できません。…` (shared `ErrorBanner`, `app/lib/core/widgets/async_state_view.dart`). The item wording and the app differ. Evidence: rerun.log, D-03-*.png | FAIL |
| D-07 | 18/18: focused fields above the keyboard, submit reachable, no `overflowed by`. Evidence: rerun.log, D-07-*.png | PASS |
| D-10 | 22 screens/overlays, no unlabelled clickable (hintText read with the UiAutomation helper). `ペット情報を編集`, `Rabiesの接種完了`, `Rabiesを中止`, `Rabiesを削除`, record edit/delete with date; 未読 and 日超過 as text. Evidence: rerun.log, D-10-scan.json | PASS |
| D-14 | Prebuilt release APKs. No define: only the `API_BASE_URL` text, no login. `https://api.example.com` (instead of `daipetto.invalid`): login screen, connection message, no crash. Evidence: D-14-*.png | PASS |
| D-15 | `aapt2 dump xmltree`: release has no `usesCleartextTraffic`, `networkSecurityConfig` or `debuggable`, `allowBackup`=false; debug has `usesCleartextTraffic`=true. Evidence: D-15-*.txt | PASS |
| D-17 | `flutter analyze`: No issues found; `flutter test`: 143 passed, none skipped; `flutter build apk --debug` built; exit 0. Evidence: D-17.log | PASS |

Earlier screen observations (screenshots obs-*.png, D-03-home-offline.png, D-14-nodefine.png):

1. Password requirement: fully readable as helper text. Resolved.
2. Configuration error screen: padded. Resolved. Its status bar is still a grey band (separate `MaterialApp` in `main.dart`).
3. Admin filter chips at 2.0: spaced. Resolved.
4. Offline home: the same connection message still repeats (banner, vaccination card, health card). Card alignment is now consistent. Partly resolved.
5. Status bar on login, register and offline screens: transparent with readable dark icons; home too. Navigation bar handle is visible on login and home. Resolved.
6. Vaccination buttons name the vaccine. Resolved.


The evidence files of the first run (old table) were moved to `<scratchpad>/run-app-D/first/`; the file names are unchanged. The rerun evidence is in `<scratchpad>/run-app-D/`.

## Decision on D-03 (main session)

The app is right and the expected text was outdated: review round 2 (F2-02) replaced the local text by the shared banner, which shows the reason and 「再試行」, as docs/05 states. All other checks of D-03 passed (9 of 10). The item was corrected; the FAIL above stays as history.
