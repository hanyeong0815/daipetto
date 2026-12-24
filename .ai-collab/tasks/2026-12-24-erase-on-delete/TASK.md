# Task: Erase personal text on delete and on withdrawal

- Task ID: 2026-12-24-erase-on-delete
- Status: VERIFIED
- User request (2026-12-24): "그 방식대로 수정하고 pr해줘" — when something is deleted in the app, erase the name, microchip number, symptom, memo, breed and vaccine name at once; on withdrawal also erase breed and vaccine names. Not recoverable.
- Branch and base: `feat/spring/erase-on-delete`, on top of `feat/spring/register-limit-legal` (PR #28, unmerged)

## Behavior

Rows stay (logical delete). `削除済み` replaces NOT NULL text.

| Operation | Effect, in one transaction |
|---|---|
| Delete pet | `lockForSessionUpdate(userId)` first, then read the pet. Vaccinations of the pet: `vaccine_name='削除済み'`, `deleted_at=coalesce(deleted_at, now)`. Health records of the pet: `symptom`, `memo` NULL, `deleted_at=coalesce(...)`. Pet: `name='削除済み'`, `breed`, `microchip_number` NULL, `deleted_at`. Notifications of the pet's vaccinations: rows deleted |
| Delete health record | `symptom`, `memo` NULL with `deleted_at` |
| Delete vaccination | `vaccine_name='削除済み'` with `deleted_at` (still conditional on `deleted_at IS NULL`; 0 rows = VACCINATION-001), then its notifications deleted |
| Withdraw | as before, plus `breed` NULL and `vaccine_name='削除済み'` for all rows, deleted ones included |
| `V18__erase_deleted_text.sql` | the same erasure for rows deleted earlier: deleted pets (name `退会済み` stays for withdrawn users) with their children, deleted records, deleted vaccinations; their notifications deleted. Live data unchanged |

Lock order: user, vaccinations, health records, pets, notifications. A single vaccination delete takes no user lock: the row lock serializes it with the reminder, which marks the row before it inserts the notification.

## Acceptance criteria

| ID | Expected result |
|---|---|
| B-01 | After each operation no erased value is left in any table; other pets, records and users are unchanged |
| B-02 | A PATCH, pet update, creation, reschedule or reminder running at the same time as a delete leaves no erased text and no notification behind, and no deadlock |
| B-03 | Error codes of the delete APIs are unchanged; the second of two concurrent pet deletes gets PET-001. Changed by review E-03: the loser of two concurrent record deletes gets HEALTH-001 instead of 200 |
| B-04 | V18 erases old deleted rows and leaves live rows alone |
| B-05 | The app texts (ja, ko), the policy and the docs state this behavior; the app reloads notifications after a schedule is deleted |

## Exclusions

Physical deletion of rows, backups, erasure by an administrator.

## Closure

- Spring 267 tests, `flutter analyze` clean, 183 app tests. Review ACCEPTED in round 2 ([REVIEW-001.md](REVIEW-001.md)).
- PostgreSQL 16.15, scratch database, V17 to V18 through Flyway: all 29 checks passed (old rows, deletes, withdrawal, half-way delete against PATCH, create, update, delete and reminder, 12-pet storm). No 5xx, no deadlock. HTTP codes of the racing calls were the expected domain codes.
- Not run: the scheduler itself (its SQL was imitated), reschedule against delete, a device. Test items were written and run by the main session, without separate test agents.
