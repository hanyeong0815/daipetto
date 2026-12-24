# Reviews: visual redesign

| Round | Reviewer | Verdict |
|---|---|---|
| Code 1 | `reviewer` | CHANGES_REQUESTED: R1-01 (P2) two-digit days cut off in the date picker at large text; R1-02 (P2) no screen shows the license list; R1-03 (P2) missing consents not marked when a text field is also invalid; R1-04 (P3) red panel not tested; R1-05 (P3) outdated comment; R1-06 (P3) app name breaks inside the word at 2.0x |
| Code 2 | `reviewer` | ACCEPTED, round 1 closed. R2-01 (P3) days cut off at 320 px and R2-02 (P3) app picker calls not tested: both fixed afterwards by the main session (cap 1.3, scale checks in `l10n_test.dart`), not reviewed again |

Seen once in a full run and fixed here: the test for a logout that exceeds the wait time used a fixed delay and logged out before the token refresh had started. The app code was correct.
