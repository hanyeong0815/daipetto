# Task: Sign-up limit per IP and legal texts for Japan and Korea

- Task ID: 2026-12-24-register-limit-legal
- Status: VERIFIED
- User request (2026-12-24): add the sign-up limit and revise the wording together, assuming a release in Korea as well as Japan; check both laws closely. The user carries the responsibility.
- Branch and base: `feat/spring/register-limit-legal` from `develop` (b52e1a4)

## Acceptance criteria

| ID | Expected result |
|---|---|
| A-01 | The 6th valid sign-up request from one IP (IPv6: one /64) within a clock minute gets 429 AUTH-007 and creates no user; another IP is not affected |
| A-02 | Sign-up also counts toward the 30 per minute shared by login and refresh |
| A-03 | IP addresses and e-mail addresses leave memory within 2 minutes, also without a new request |
| A-04 | Sign-up needs three checks: age 16 or over, consent to the terms, privacy policy read. Nothing is sent while one is missing |
| A-05 | The ja and ko texts say the same, match what the code stores, and cover the articles below |

## Exclusions

Server-side age check, storing the consent, sending notices, erasing data deleted in the app before withdrawal, web pages, and access logs. Release questions are in TODO.md.

## Decisions (main session defaults; the user can change them)

- Minimum age 16: above the Korean limit (under 14) and the coming Japanese one (under 16, 2026 amendment, not in force yet). No guardian consent flow exists.
- The privacy policy is confirmed, not consented to: the processing rests on contract and legitimate interest.
- The two languages are equal; the version favorable to the user applies.
- Liability for the operator's own negligence is not limited.

## Sources (statute texts read on 2026-12-24)

| Text | Basis |
|---|---|
| Terms 2 | JP Civil Code 4, 5; KR Civil Act 4, 5; KR PIPA 22-2 |
| Terms 5, 7 | KR Terms Act 6, 9, 10; JP Consumer Contract Act 3, 10 |
| Terms 8 | JP Consumer Contract Act 8; KR Terms Act 7 |
| Terms 9 | JP Civil Code 548-4; KR Terms Act 6 |
| Terms 10 | JP Act on General Rules 11; JP Code of Civil Procedure 3-4, 3-7(5); KR Private International Law 42, 47; KR Terms Act 3, 5, 14 |
| Privacy 1, 2 | JP APPI 17, 18, 21; KR PIPA 15(1), 16, 22(3), 30(1); Decree 31(1) |
| Privacy 3 | KR PIPA 22-2 |
| Privacy 4, 5 | JP APPI 22; KR PIPA 21, 30(1)3-2 |
| Privacy 6, 7 | JP APPI 25, 27, 28; KR PIPA 17, 26, 28-8; Decree 29-10, 31(1)2, 31(1)4 |
| Privacy 8 | JP APPI 23, 32(1), Order 10; KR PIPA 29; Decree 31(1)3 |
| Privacy 9 | KR PIPA 30(1)7 |
| Privacy 10-12 | JP APPI 32-35, 38; KR PIPA 31, 35-38; Decree 41, 43, 44; PIPC guide 2026 (items 16, 18, 20) |
| Privacy 13 | KR PIPA 30(2), 30(3); PIPC guide 2026 (item 24) |

Not settled by the texts: whether the operator is a telecommunications business operator (KR Telecommunications Business Act 2, 22(5); Protection of Communications Secrets Decree 41(2)2, 3 months of access records).

## Closure

- Review: two rounds. Code ACCEPTED. Legal wording: round 2 left M-01 (P2), M-02, M-03 (P3); the wording the reviewer named as the condition for ACCEPTED was applied as given.
- Automated tests: Spring 262 passed (H2), Flutter 182 passed, `flutter analyze` clean.
- Real server on PostgreSQL 16.15 (scratch database, before the scheduler pool size was added): six invalid sign-ups 400 and not counted; seven valid ones 201 x5, 429 AUTH-007 x2; another IP 201; login still 200; refresh refused after 30 requests in total; next minute 201; the database held exactly the accepted users. Heap dumps held the IP and e-mail keys right after the requests and none 121 s later without a new request.
- Not run: the sign-up screen on a device or emulator, iOS.
- Not legal advice: the open questions for a specialist are in TODO.md.
