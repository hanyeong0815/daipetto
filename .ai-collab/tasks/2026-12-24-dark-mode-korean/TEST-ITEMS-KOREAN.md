# Test items: Korean

Android emulator (Pixel_8, API 34), debug APK with `API_BASE_URL=http://10.0.2.2:18081`, scratch database `daipetto_ko1`, port 18081, analysis 18082. App language: `adb shell cmd locale set-app-locales com.daipetto.app --locales ko` (`ja`, or empty for the system language). Default rate limits for KT-05. Data: Korean and Japanese pet names, one user with every kind of content, one administrator.

| ID | Criterion | Steps | Expected result | Actual result | Verdict |
|---|---|---|---|---|---|
| KT-01 | KO-01 | ko: every screen: login, register, home, pets, detail, form, health records and form, vaccinations and form, analysis with chart, notifications, settings, withdrawal, user management with filter and actions | Only Korean fixed text; user data unchanged; natural line breaks; nothing clipped | All fixed UI text Korean, nothing clipped, user data unchanged; but words break mid-syllable and legal pages keep Japanese placeholders (D1, D2) | FAIL |
| KT-02 | KO-01 | ko: date picker, logout dialog, delete dialog, snack bars, validation errors of every form | Korean, including month and weekday names | 3 date pickers, dialogs, snack bars, validation of each form Korean incl. month/weekday (wrapping: D1) | PASS |
| KT-03 | KO-01 | ko: content descriptions in the uiautomator dump of home, analysis, pet detail, user management | No Japanese outside user data | home, analysis, pet detail, user management: no Japanese outside user data | PASS |
| KT-04 | KO-02 | ko, real API: duplicate email, wrong login, suspended login, wrong withdrawal password, administrator changing itself or a removed pet opened from an old screen | Korean message for each; the matching Japanese message with ja | duplicate email, wrong login, suspended, wrong withdrawal password, removed pet: Korean; ja shows matching Japanese. Demoted admin on old screen: 접근 권한이 없습니다 (ko only). Self-change (USER-005) unreachable: no menu on own row | PARTIAL (USER-005 and the ja message of the demoted administrator not run) |
| KT-05 | KO-02 | ko: 6 wrong logins in a minute; server stopped | Korean rate limit and connection messages | 6 wrong logins: Korean limit message (ja after switch); API stopped: Korean connection message | PASS |
| KT-06 | KO-03 | ko: reminders with pet `モモ`, pet `タマの助`, Korean pet and vaccine names, inserted with the server's format | Converted, except the name with の, which stays as sent | モモ, 초코, 모모 reminders converted; タマの助 body stays Japanese as sent (title is Korean) | PASS |
| KT-07 | KO-05 | ko: both legal pages, signed out and signed in | Korean, first line says that the Japanese text prevails, scrolls to the end | both pages, signed out and in: Korean, prevail note first, scroll to end | PASS |
| KT-08 | KO-01 | Form with typed text and a visible error; switch the app language ko -> ja -> ko | Text stays, labels and error change language, still signed in | ko->ja->ko: typed text stays, label and error change, signed in | PASS |
| KT-09 | KO-06 | ko, font scale 2.0: home, analysis, vaccinations, settings, withdrawal, user management | No overflow or clipping; buttons reachable | no overflow/clipping, buttons reachable, 0 "overflowed" in logcat (wrapping: D1) | PASS |
| KT-10 | KO-07 | System settings of the app, language | Japanese and Korean offered; the choice applies and survives a restart | 한국어 and 日本語 offered; each applies and survives force-stop | PASS |
| KT-11 | KO-08 | ja: screenshots of login, home, pet detail, analysis, settings against the previous build with the same data | Identical | login, home, pet detail, analysis, settings: no pixel difference vs HEAD 02414eb (prev.apk, built from git archive; dm/new.apk no longer existed) | PASS |
| KT-12 | KO-01 | System language de, then ko, no app language set | Japanese, then Korean | de-DE first, no app locale: Japanese; ko-KR first: Korean | PASS |
| KT-13 | regression | `app/integration_test/run.py` | All pass | All tests passed (11, 30 E2E PASS), exit 0 | PASS |

## Defects after the run

- D1 (KT-01), line breaks inside words: accepted as a known limit, see TASK.md. The verdict FAIL stays, because the item expected natural line breaks.
- D2 (KT-01), Japanese blanks in the legal pages: intended, see TASK.md.
- D3, "기한 지남: 3일 지남": changed to "기한 초과: 3일 지남". Not run again on the emulator.
- D4, "중지": kept, see TASK.md.
- D5, filter chips of the user management screen touched the screen edge (older than this task): padding added. Not run again on the emulator.
- The wording for a missing weight score changed after the APK was built (review K-2).

## Test review

Reviewer: `test-reviewer` (opus), 2026-12-24. Verdict: SUFFICIENT for Android, no app defects.

- KT-R1 to KT-R6 (automated tests too weak): fixed in `app/test/l10n_test.dart`. Injected faults for R1, R2 and R6 now fail the tests.
- KT-R7 (evidence): the dumps for KT-03 and the German home screen of KT-12 were not saved; a unit test covers the German case.
- No emulator rerun for the changes after the APK was built: layout probed by the reviewer at widths 320 and 360, text scales 1 and 2.
