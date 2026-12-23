# Review 1: 2026-12-23-app-refocus, Part A (Spring)

- Reviewed code: working-copy tree `8f3e5a06` against `refs/snapshots/2026-12-23-before`
- Reviewer: independent opus agent
- Verdict: CHANGES_REQUESTED

| ID | Severity | Finding | Disposition |
|---|---|---|---|
| R-01 | P2 | The only test of the generic 500 handler was deleted with the hospital tests | sent to fix |
| R-02 | P3 | `NotificationType.message` has no production caller | sent to fix |
| PE-01 | P2 | Registration password over 72 bytes makes BCrypt throw (500) | sent to fix |
| PE-02 | P2 | Login/refresh rate limit is designed (docs/09 §12-1) but not implemented | deferred: needs a design decision, recorded in TODO.md |
| PE-03 | P2 | No automated test of the real security chain | sent to fix |
| PE-04 | P3 | Login reveals suspension without the password; timing differs for unknown emails | sent to fix |
| PE-05 | P3 | Same-email registration race returns 500; email length unchecked | sent to fix |
| PE-06 | P3 | Security response headers disabled | sent to fix |
| PE-07 | P3 | Stale swagger permit and Capacitor/Vite CORS origins | swagger sent to fix; CORS goes with `frontend/` |
| PE-08 | P3 | Refresh tokens stored unhashed | deferred: recorded in TODO.md |
| PE-09 | P3 | No `.dockerignore` for spring-api, a local `.env` could enter an image | sent to fix |
| PE-10 | P3 | Dead code (`NoContentException`, two pet queries) | sent to fix |

PE items existed before this change. The coordinator confirmed R-02, PE-04 to PE-07, PE-09 and PE-10 by reading the code.

## Checks

| Check | Result | Run by |
|---|---|---|
| `./gradlew test --rerun` in spring-api | 223 tests, 0 failures | reviewer |
| BCrypt with a 73-byte password | throws `IllegalArgumentException` | reviewer |
| V1–V16 on an empty scratch PostgreSQL | applied; 6 tables left, `notifications.reservation_id` gone | coordinator |

## Not checked

V16 on V15 data, live HTTP, concurrency: see TEST-ITEMS-BACKEND.md.
