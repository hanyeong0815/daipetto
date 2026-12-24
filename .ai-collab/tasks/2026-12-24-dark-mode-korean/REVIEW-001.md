# Reviews: dark mode

| Round | Reviewer | Verdict |
|---|---|---|
| Code 1 | `reviewer` | CHANGES_REQUESTED: M-01 (P2) month label of the light date picker at 4.21:1 and missing from the contrast test; M-02 (P3) unrecorded change under the gesture bar; M-03 (P3) no test for the iOS launch colors |
| Code 2 | `reviewer` | ACCEPTED, all closed; the new tests fail when the values are changed |
| Tests | `test-reviewer` | SUFFICIENT for Android API 34: DT-01 to DT-09 PASS. iOS unproven |

Seen once during the run and not part of this change: after a forced stop right at the start the next start said that the login had expired. Probably the app was killed between the server rotating the refresh token and the app saving the new one. Tracked in TODO.md.
