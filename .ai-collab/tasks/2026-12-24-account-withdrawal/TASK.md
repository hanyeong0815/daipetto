# Task: account withdrawal (anonymize and keep)

- Task ID: 2026-12-24-account-withdrawal
- Status: VERIFIED (code review and test review accepted, 78 of 79 items PASS, 1 recorded only)
- User request (2026-12-24): build account deletion; keep the data after anonymizing it
- Branch and base: `feat/spring/account-withdrawal`, from `feat/spring/auth-hardening`

## API

`POST /api/v1/users/me/withdrawal`, body `{"password": "..."}`, signed-in user only, 200 with the usual `ApiResponse` envelope.

In one transaction, after `lockForSessionUpdate`:

| Data | What happens |
|---|---|
| users | email -> `withdrawn-<random UUID>@withdrawn.invalid`, nickname -> `退会済みユーザー`, password -> a value no password matches, `deleted_at` and `updated_at` = now |
| refresh_tokens | rows of the user deleted |
| notifications | rows of the user deleted (the text contains the pet name) |
| pets | name -> `退会済み`, microchip number -> NULL, `deleted_at` = now where it was NULL. Species, breed, birth date, sex, weight and neutered stay |
| health_records | memo and symptom -> NULL (free text). Date and weight stay. Rows already soft-deleted are included |
| vaccinations | unchanged except: vaccine name stays; `SCHEDULED` rows become `CANCELLED` |

## Acceptance criteria

| ID | Expected result |
|---|---|
| W-01 | Correct password: 200, and the table above holds in PostgreSQL, including pets and records that were already soft-deleted. Other users' rows are unchanged |
| W-02 | Wrong password: 400 `USER-006`, nothing changes. Not an `AUTH-` code or 401: the app treats those as a rejected session |
| W-03 | `ROLE_SYSTEM_ADMIN`: 409 `USER-007`, nothing changes (another administrator must first change the role) |
| W-04 | Afterwards the old access token gets 401, the old refresh token AUTH-003, and login with the old email AUTH-001, the same as an unknown email |
| W-05 | The same email can register again and sees none of the old data |
| W-06 | The user disappears from the administrator's list; suspend and role change return USER-003 |
| W-07 | Password attempts are limited: the 6th in a minute by one user is 429 AUTH-007 (`AuthRateLimiter`, keyed by user ID) |
| W-08 | Concurrent withdrawal with login, refresh, pet creation or a second withdrawal never leaves a usable token or an active pet under the withdrawn user |
| W-09 | No reminder is created for a withdrawn user, also when the reminder job runs at the same time |
| W-10 | App: account menu -> 設定 -> 退会. The screen states what is erased and what is kept, asks for the password and a final confirmation. Success clears the stored token and opens the login screen with a message. Wrong password shows an error and keeps the session. No double submission. Administrators see why they cannot withdraw |
| W-11 | App settings also open the terms and the privacy policy while signed in |
| W-12 | The privacy policy (§5, §7) and the terms describe the implemented behavior |

## Exclusions

- Restoring a withdrawn account, email confirmation, a web page for deletion requests (Google Play asks for a web link; goes to TODO.md).
- Suspended users cannot sign in, so they withdraw through the contact address.

## Decisions

- User decision: anonymize and keep. Pet name, microchip number, memo, symptom text and notifications are erased as well as email and nickname, because each can identify the owner; otherwise the kept data would not be anonymous.
- Pet creation takes the user row lock and rejects a withdrawn user, so that a request in flight cannot add a pet after the withdrawal.
- Migration only if the schema needs it; the next number is V18.
- Vaccine name and breed are free text too, but they are the statistical data that the user chose to keep. They stay; the privacy policy says so.
- Lock order for every path: user row first, then pets, records and vaccinations. The reminder job locks the users of its targets in ascending ID order.
- Open question for the review: a health record saved by a request in flight during the withdrawal can commit afterwards with its memo.

## Clarifications (main session, 2026-12-24)

1. A health record or vaccination saved while the withdrawal is in flight must not survive with its memo, symptom or `SCHEDULED` status. Either it commits first and is erased or cancelled, or it fails because the pet is gone (HEALTH-002, VACCINATION-002). This answers the open question above.
2. The losing second withdrawal gets USER-003, or 401 when its request arrives after the first one committed.
3. The password is checked before the role: an administrator with a wrong password gets USER-006.
4. `activate` on a withdrawn user returns USER-003 like suspend.
5. No code sets `deleted_at` on a user without anonymizing, so that state cannot arise. Such a row must only be refused by the authenticated API (401). Its login and refresh codes and reminders are not specified, and no code is added for it: WT-55 is recorded, not judged.
6. Passwords over 72 bytes cannot be registered. A longer input whose first 72 bytes are right may match; accepted.
7. The limiter is a fixed clock minute, as for login: up to twice the limit across a boundary. Blank passwords are rejected by validation and not counted.
8. The policy text about breed and vaccine names is sufficient as it is.
