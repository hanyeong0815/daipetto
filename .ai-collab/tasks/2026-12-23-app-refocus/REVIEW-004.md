# Review 4: 2026-12-23-app-refocus, Part B (Flutter app, second round)

- Reviewed code: tree `e08212aa`, the same two opus reviewers

## Core, auth, platform: ACCEPTED

C-01 to C-08 fixed. 17 mutations: 11 killed; the survivors are redundant guards or unreachable from the UI, except C2-01.

| ID | Severity | Finding | Disposition |
|---|---|---|---|
| C2-01 | P3 | No test for a logout after a timed-out logout | fixed: the timeout test logs out again and expects the server call |
| – | accepted limit | An already sent logout can revoke a later login of the same user; a server token can outlive an offline logout | recorded in docs/09 |

## Feature screens: CHANGES_REQUESTED (second time, so `senior-dev` takes over)

F-01 to F-10 fixed apart from leftover wording. All 10 invalidation mutations now fail a test.

| ID | Severity | Finding | Disposition |
|---|---|---|---|
| F2-01 | P2 | Same-day health records have no defined order; home can show the wrong latest weight and sign of change | senior-dev (app and Spring query) |
| F2-02 | P3 | Home and notifications bypass the shared error banner | senior-dev |
| F2-03 | P3 | A failed refresh removes the admin list | senior-dev |
| F2-04 | P3 | Mark-all keeps sending while offline | senior-dev |
| F2-05 | P3 | Three behaviors without a test | senior-dev |
| F2-06 | P3 | Leftover wording in docs/05 and home | senior-dev |

## Round 3, feature screens (after `senior-dev`, tree `a3cb8062`): ACCEPTED

F2-01 to F2-06 fixed; 137 tests. Removing the unused `setState` was confirmed to be safe.

| ID | Severity | Finding | Disposition |
|---|---|---|---|
| F3-01 | P3 | A repeated failure is silent for screen readers | fixed: the banner text changes while retrying |
| F3-02 | P3 | Old label in the docs/05 diagram | fixed |
| – | accepted | No regression test for the vaccination and pet order (H2 returns id order anyway); analysis sections and the vaccination card show the error in place of old data, with retry | recorded here |
