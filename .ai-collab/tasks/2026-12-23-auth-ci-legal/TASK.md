# Task: login security, CI, draft terms and privacy policy

- Task ID: 2026-12-23-auth-ci-legal
- Coordinator and implementer: main session
- Status: IMPLEMENTED and reviewed; the CI workflow has not run yet; the user approved commit, push and a PR once verified (2026-12-24)
- User request (2026-12-23): chose "login security", "CI", "Notion sync" and "terms and privacy drafts" from a list
- Branch: `feat/spring/auth-hardening`, from `8d500cc` (PR #21). Merge #21 first

## Acceptance criteria and results

| ID | Expected result | Result |
|---|---|---|
| L-01 | Refresh tokens are stored only as SHA-256; tokens issued before V17 still work | PASS on PostgreSQL: old token refreshed (200), its reuse 401 AUTH-003, every row is 64 hex characters |
| L-02 | More than 5 logins per minute for one IP and email, or 30 login and refresh requests per IP, return 429 AUTH-007 | PASS on a running server: the 6th login and the 31st request were refused; works again in the next minute |
| L-03 | Session and concurrency behavior is unchanged | PASS: item batches S1, N2 and N3 with raised limits |
| L-04 | A 429 on refresh does not sign the user out of the app | PASS: `session_test.dart` |
| C-01 | CI builds and tests the three parts on every pull request | Not run yet |
| P-01 | The terms and the privacy policy open from the sign-up screen, and the input survives | PASS: `screens_test.dart`. Operator details are left as ［ ］ for the user |

## Decisions

- docs/09 planned 5 logins and 10 refreshes per minute. Mobile users share IP addresses, so the strict limit is per IP and email, with a loose limit per IP.
- Counting is in the process: one server instance. Sign-up is not limited.

## Review

See REVIEW-001.md and TEST-ITEMS.md.

## Notion sync (2026-12-23)

All 13 pages mirrored from docs/ by five `docs-sync` agents and compared by reading after a new fetch. The docs/ state includes this branch, so the pages describe it before the merge. Cosmetic leftovers: Notion links `TODO.md` and `AGENTS.md` as web addresses, and shows one `+` in page 10 as a bullet.
