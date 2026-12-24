# Review 5: 2026-12-23-app-refocus, late Spring changes, web client removal, documents

- Reviewed code: tree `a3cb8062`, opus reviewer who had not seen the work before
- Verdict: CHANGES_REQUESTED, documents and records only; no defect in the Spring change
- Reviewer's runs: 236 Spring tests; own PostgreSQL with V1-V16; concurrent registration 3 × 5 (one 201, four USER-001); no e-mail or password in the log; preflight gets no CORS header

| ID | Severity | Finding | Disposition |
|---|---|---|---|
| FR-01 | P2 | docs/09 §7-2 still lists CORS methods | removed |
| FR-02 | P2 | docs/09 §22 says the app lockfile is not scanned | corrected |
| FR-03 | P2 | `docs/report/` was not ignored | ignored; `.vscode/settings.json` is the user's file and is left unstaged |
| FR-04 | P2 | PC paths with the user name in records | replaced by `<scratchpad>` and `<repo>` |
| FR-05 | P3 | `bootRun` without the `local` profile | corrected in AGENTS.md and docs/10 |
| FR-06 | P3 | Wrong port name in the domain skill | corrected |
| FR-07 | P3 | PostgreSQL branch of the duplicate e-mail check has no test | test added (e-mail constraint and another constraint) |
| FR-08 | P3 | Status 実装中 | docs/01 and docs/11 updated; the app test result follows the runs |
