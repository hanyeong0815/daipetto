# Review record

## Round 1 (reviewer, two parts)

| ID | Sev | Finding | Action |
|---|---|---|---|
| RL-01 | P2 | app/README still called the Korean text a reference translation | fixed |
| RL-02 | P2 | No test protected `@Scheduled` on the clearing | annotation and rate asserted |
| RL-03 | P3 | A long reminder job could delay the clearing | scheduler pool size 2 |
| RL-04 | P3 | AGENTS.md, application.yml, docs/02, docs/03 omitted sign-up | fixed |
| L-01 | P2 | Purposes omitted e-mail notices | fixed |
| L-02 | P2 | "Anonymous" was promised while free text (breed, vaccine name) is kept | wording states it, withdrawal screen too; erasing it is the user's decision (TODO) |
| L-03 | P2 | "Administrators view only five items" could not be kept | fixed |
| L-04 | P2 | Mail provider missing from the processors | second block added |
| L-05 | P2 | The country blank covered only storage | separate blank for all handling countries |
| L-06..L-12 | P3 | Consent for changes, push wording, shared fault, vague items, legal retention, identity check, blanks | fixed |
| L-13 | P3 | Manual promises had no procedure; important terms not marked | TODO entry; articles 3, 5, 6, 8 marked |

Verdicts: CHANGES_REQUESTED (both).

## Round 2

| ID | Sev | Finding | Action |
|---|---|---|---|
| M-01 | P2 | Section 7 gave no refusal method or effect for mail | fixed with the proposed wording; basis question in TODO |
| M-02 | P3 | Phone number missing from the items | fixed |
| M-03 | P3 | Korean used one word for notices and reminders | fixed |

Verdicts: code and tests ACCEPTED; legal wording ACCEPTED once M-01 is applied as proposed (applied).
