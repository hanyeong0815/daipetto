# Reviews

| Round | Reviewer | Verdict |
|---|---|---|
| Code 1 | `reviewer` | CHANGES_REQUESTED: H-01 (P2) the privacy policy did not say that administrators see account data; H-02 (P3) the proxy guidance allowed a setting that can bypass the limit; H-03 (P3) stale lines in docs/04 and docs/10 |
| Code 2 | `reviewer` | ACCEPTED, all resolved, nothing new |
| Tests 1 | `test-reviewer` | CHANGES_REQUESTED, no product defect: T-01 (P2) no recorded output for the PostgreSQL checks; T-02 (P2) no test fixed the default limits; T-03 (P2) IPv6 login grouping untested; T-04 (P3) window length; T-05 (P3) incomplete batch record; T-06 (P3) 429 while signed in and the remaining form fields untested |
| Tests 2 | `test-reviewer` | ACCEPTED, confirmed by mutation. C-01 (CI) runs after the push |

T-01 to T-06 were fixed by the main session: see TEST-ITEMS.md, `SpringApiApplicationTests`, `AuthRateLimiterTest`, `session_test.dart`, `screens_test.dart`.

V17 itself has no automated test, because the unit tests run on H2 without Flyway. The evidence is the PostgreSQL run.
