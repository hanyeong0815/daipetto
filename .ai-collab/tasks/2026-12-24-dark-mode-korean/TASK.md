# Task: dark mode and Korean

- Task ID: 2026-12-24-dark-mode-korean
- Status: dark mode VERIFIED on Android, iOS not built; Korean VERIFIED on Android
- User request (2026-12-24): finish the remaining work that needs no outside account
- Branches: `feat/app/dark-mode` from `feat/spring/account-withdrawal`, then `feat/app/korean`

## Decisions

- Both follow the device settings. No switch inside the app and no stored setting: Android 13+ and iOS let the user choose a language per app in the system settings, and the theme follows the system. Add an in-app switch only when users ask for it.
- Japanese is the default for every language other than Korean.
- The device language list is matched in order (Flutter default): a list of English, then Korean gives Korean.
- No new dependency except what `flutter gen-l10n` requires (`intl`, at the version pinned by flutter_localizations).
- Two intended changes in light mode (exceptions to DM-05): the area under the gesture bar shows the app background instead of black on Android 10 to 14, and the month label of the date picker is darker, because the Material default has a contrast of only 4.21:1.
- Snack bars use the Material inverse colors: light in dark mode, dark in light mode.
- Accepted exception to DM-02: behind the scrim of an open dialog in light mode the status bar icons have a contrast of 2.84:1. The platform draws the icons, the previous build is the same, and they return when the dialog closes.
- Known limit: when the language changes while a dialog, date picker or snack bar is open, its text keeps the old language until it closes.
- Known limit: Flutter breaks Korean lines between syllables, also inside words. It has no setting for word-based breaking; inserting invisible joiners into every string would harm copying and screen readers.
- The blanks ［ ］ of the legal draft keep their Japanese names until the user fills them in.
- Exception to KO-08: the filter chips of the user management screen got side padding, which also changes the Japanese screen.
- 中止 is "중지", so that it differs from the "취소" button of the same dialog.

## Acceptance criteria

### Dark mode

| ID | Expected result |
|---|---|
| DM-01 | With the device in dark mode every screen, dialog, date picker, snack bar and the weight chart use a dark scheme; switching while the app is open keeps the screen and its input |
| DM-02 | Text contrast is at least 4.5:1 (3:1 for large text and icons) for every color pair in use, checked by a test for both schemes |
| DM-03 | Status bar and navigation bar icons are readable in both modes |
| DM-04 | The native launch screen does not flash white in dark mode, on Android and iOS |
| DM-05 | The light appearance is unchanged |

### Korean

| ID | Expected result |
|---|---|
| KO-01 | With a Korean device, all fixed text in the app is Korean, including tooltips, semantics labels, validation messages, dialogs, the date picker and connection errors |
| KO-02 | Server errors are shown in Korean by error code; an unknown code shows a general Korean message. With Japanese the server message is shown as before |
| KO-03 | The vaccination reminder shows in Korean, with pet name, vaccine name and date from the server text; a text that does not match the known form is shown as it is |
| KO-04 | Both languages have the same keys and placeholders, checked by a test. No Japanese text remains in lib/ outside the language files, except where listed with a reason |
| KO-05 | The terms and privacy policy have a Korean translation that says the Japanese text prevails |
| KO-06 | Long Korean text and text scale 2 do not overflow |
| KO-07 | iOS and Android declare both languages, so the per-app language setting appears |
| KO-08 | Japanese text and behavior are unchanged |

## Exclusions

- Translating what users typed, the API itself, docs/, and server logs.
