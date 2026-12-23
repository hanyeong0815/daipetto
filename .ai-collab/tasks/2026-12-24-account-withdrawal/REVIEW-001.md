# Reviews

| Round | Reviewer | Verdict |
|---|---|---|
| Code 1 | `reviewer` | CHANGES_REQUESTED: D-01 (P2), D-02 to D-04 (P3) |
| Code 2 | `reviewer` | ACCEPTED: D-01 to D-04 resolved; D-05, D-06 (P3, documents) |
| Test items | `test-reviewer` | SUFFICIENT after its corrections (79 items) |
| Test results B1 to B7 | `test-reviewer` | ACCEPTED: 71 PASS, 1 recorded only, 0 FAIL |
| Batch E (emulator) | main session, from the runner's table and two screenshots | 7 PASS |

| Finding | Content | Resolution |
|---|---|---|
| D-01 P2 | A health record created during the withdrawal kept its memo and symptom | User row lock before the pet is read. WT-38, WT-45, WT-79 pass on PostgreSQL |
| D-02 P3 | A vaccination created or rescheduled during the withdrawal could stay `SCHEDULED` | Same lock. WT-40, WT-41, WT-80 pass |
| D-03 P3 | A former administrator still saw "cannot withdraw" until the next login | The text says to log in again |
| D-04 P3 | No app test for a 401 during the withdrawal | Two tests added |
| D-05 P3 | docs/11 did not name the cases of D-01 and D-02 | Added to WD-T008 |
| D-06 P3 | docs named `FOR UPDATE`; Hibernate uses `FOR NO KEY UPDATE` | Corrected in docs/09 and docs/12 after reading the PostgreSQL statement log |

WT-46 was first reported as FAIL. The item had omitted 401, which W-04 requires once the withdrawal has committed; the reviewer corrected the item, not the product.
