# 結果: app-simple (D-13, D-15, D-16, D-17, D-18)

| ID | Actual | Verdict |
|---|---|---|
| D-13 | `dumpsys package com.daipetto.app` found the package. `flags=[ DEBUGGABLE HAS_CODE ALLOW_CLEAR_USER_DATA ]`, `pkgFlags` the same. No `ALLOW_BACKUP`. The installed build is the debug build. Output: `run-app-simple/` (scratchpad `run-app-simple-dumpsys.txt`) | PASS |
| D-15 | Release part not run: no release APK exists (no `*release*.apk` in the scratchpad or `app/build`), so the second APK of D-14 is missing. Debug control, `aapt2 dump xmltree` on `env/app-18081.apk`: `debuggable`=true, `allowBackup`=false, `usesCleartextTraffic`=true, no `networkSecurityConfig`. The control matches the expectation, but the release check is not done | 実行不可 |
| D-16 | `aapt2 dump badging`: `package: name='com.daipetto.app'`, `uses-permission: android.permission.INTERNET`, `application-label:'Daipetto'`. `app/` contains only `android/` and `ios/` as platform folders. `ios/Runner.xcodeproj/project.pbxproj`: `PRODUCT_BUNDLE_IDENTIFIER = com.daipetto.app` (app), `com.daipetto.app.RunnerTests` (tests) | PASS |
| D-17 | `flutter analyze` (Flutter 3.47.4, in `app/`) printed `2 issues found. (ran in 5.3s)`: two `info - Don't invoke 'print' in production code ... avoid_print` at `test\zz_probe_test.dart:33:7` and `:57:5`. The expected `No issues found!` is not met. The chain `analyze && test && build apk --debug` stopped there, so `flutter test` and `flutter build apk --debug` were not run. The file `app/test/zz_probe_test.dart` (mtime 01:42:22) is untracked, not part of the repo; it is not created by this runner. Log: scratchpad `run-app-simple/d17-analyze.log` | FAIL |
| D-18 | `grep -rn -e symptoms/summary -e /hospitals -e /reservations app/lib`: no match (exit 1) | PASS |

## 環境と証拠

- 実行日時: 2026-12-23 01:34 から 02:00 頃 (JST)。D 項目は JST の日付変更時刻 (00:00 / 09:00) をまたいでいない。
- Device: `emulator-5554` (`adb devices`: device). `adb` は `~/AppData/Local/Android/Sdk/platform-tools/adb`。
- Locks: `lock-emu` は D-13 の実行中だけ自分で取得し、rmdir で解放した。`lock-build` は D-17 の実行中だけ取得し、解放した。取得時に他の runner が保持していた lock は削除していない。
- Application code (`app/lib`) と `app/test` は変更していない。D-17 の FAIL は分析結果を記録したもので、修正はしていない。
- Scratchpad 証拠: `run-app-simple-dumpsys.txt`, `run-app-simple/d17-analyze.log`。
- 注記: D-17 の再実行は、`app/test/zz_probe_test.dart` が取り除かれた後に行う必要がある (`flutter test` / `flutter build apk --debug` は未実行)。
- 注記: D-15 の release 部分は、D-14 の release APK (2 回目) が存在するようになってから実行する。
