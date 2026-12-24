# Review 2: 2026-12-23-app-refocus, Part A (Spring fixes)

- Reviewed code: tree `38c545fd` against `8f3e5a06`
- Reviewer: independent opus agent
- Verdict: ACCEPTED (no open P0–P2)

| ID | Severity | Finding | Disposition |
|---|---|---|---|
| R2-01 | P3 | docs/09 §11-2 omits the email limit | fixed |
| R2-02 | P3 | Tomcat 10.1.62 attributed to the 2026-10-25 work | fixed: separate dated entry |
| R2-03 | P3 | `.dockerignore` misses the local `.claude` folder | fixed |
| R2-04 | P3 | Literal `%` and `_` in the user search undocumented | fixed |

All round 1 findings sent to fix are solved. Known limits: emails are case-sensitive; unknown-email logins cost about 0.3 s CPU, which raises the value of the deferred rate limit.

Condition set by the reviewer: N2-23 (registration race on PostgreSQL) must pass before Part A closes, because the 409 depends on the driver's message text.
