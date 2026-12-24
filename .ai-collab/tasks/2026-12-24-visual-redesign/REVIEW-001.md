# Reviews: visual redesign

| Round | Reviewer | Verdict |
|---|---|---|
| Code 1 | `reviewer` | CHANGES_REQUESTED: R1-01 (P2) two-digit days cut off in the date picker at large text; R1-02 (P2) no screen shows the license list; R1-03 (P2) missing consents not marked when a text field is also invalid; R1-04 (P3) red panel not tested; R1-05 (P3) outdated comment; R1-06 (P3) app name breaks inside the word at 2.0x |
| Code 2 | `reviewer` | ACCEPTED, round 1 closed. R2-01 (P3) days cut off at 320 px and R2-02 (P3) app picker calls not tested: both fixed afterwards by the main session (cap 1.3, scale checks in `l10n_test.dart`), not reviewed again |

Seen once in a full run and fixed here: the test for a logout that exceeds the wait time used a fixed delay and logged out before the token refresh had started. The app code was correct.

## Round 2

| Round | Reviewer | Verdict |
|---|---|---|
| Design 1 | `design-reviewer` | CHANGES_REQUESTED: D-01 (P1) list and details showed another "current" weight than home; D-02 to D-10 (P2); D-11 to D-21 (P3). All fixed |
| Design 2 | `design-reviewer` | CHANGES_REQUESTED: only D-22 (P2), no chevron on the health and analysis tiles. Fixed as asked by the main session and checked in a new screenshot, not reviewed again. P3: D-23, D-24, D-25 fixed, D-27 and D-29 partly; open: D-26 (indent of the retry button on home), D-27 (height of the ハムスター tile at 2.0x), D-28 (Korean baselines 2 dp apart), D-29 (hanging indent in the privacy policy) |
| Code 1 | `reviewer` | CHANGES_REQUESTED: R3-01, R3-02 (P2) two integration flows did not match the new screens; R3-03 to R3-06 (P3). All fixed |
| Code 2 | `reviewer` | ACCEPTED. R3-07 (color name in docs/05) and R3-08 (word joiners in the spoken label) fixed afterwards |
