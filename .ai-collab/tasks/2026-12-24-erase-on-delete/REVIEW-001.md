# Review: erase-on-delete

Reviewer: `reviewer` (read only). Round 1: CHANGES_REQUESTED. Round 2: ACCEPTED.

| ID | Severity | Finding | Resolution |
|---|---|---|---|
| E-01 | P2 | The policy kept account-linked data for statistics, a purpose it did not list | Purpose (6) and its basis added; section 4 states the link and erasure on request |
| E-02 | P3 | The pet delete dialog read as full removal | Reworded |
| E-03 | P3 | 0 affected rows ignored on record delete | HEALTH-001 |
| E-04 | P3 | Notification reload, first deletion time and withdrawal of deleted rows untested | Tests added |
| E-05 | P3 | V18 sets `deleted_at` on children of withdrawn users, a new withdrawal does not | Recorded in docs/06 |
| E-06 | P3 | docs 02, 05, 08, 11 incomplete | Updated |
| E-07 | P3 | `.vscode/` untracked | Not committed |
| R2-01 to R2-03 | P3 | Contractor section omitted (6); ja and ko wording differed; TASK.md lacked E-03 | Fixed after acceptance (texts only) |
