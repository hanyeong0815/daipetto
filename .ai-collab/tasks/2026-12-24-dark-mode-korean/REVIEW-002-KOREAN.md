# Review 002: Korean

Reviewer: `reviewer` (opus), 2026-12-24. Verdict: ACCEPTED, no P0-P2.

| ID | Severity | Finding | Decision |
|---|---|---|---|
| K-1 | P3 | An open dialog keeps its old title after a language switch | Known limit, recorded in TASK.md |
| K-2 | P3 | Awkward Korean for a weight that is not scored | Fixed |
| K-3 | P3 | docs/10 does not list `intl` | Fixed |

Open: iOS is not built; `developmentRegion` is `en`, so check the language list on iOS (app/README.md).
