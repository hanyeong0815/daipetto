# Review 007: Spring Boot 4 upgrade and Mac guide (2026-12-23)

Reviewer: `reviewer` (opus). Verdict: CHANGES_REQUESTED, one P2 in a document; no defect found in the Spring Boot 4 code. Fixes made by the main session, not re-reviewed.

| ID | Severity | Finding | Decision |
|---|---|---|---|
| R-01 | P2 | SETUP §6 sent agents on the Mac to port 8080, which §4 reserves for the user | Fixed: the user's run and the agent's run are separated |
| R-02 | P3 | README said JUnit 5 | Fixed |
| R-03 | P3 | A possible Keychain Sharing requirement on iOS was undocumented (not reproduced) | Fixed: note in SETUP §6 and app/README.md |
| R-04a | P3 | No test for an omitted `neutered` | Rejected: `PetControllerTest.create_pet_without_gender_success` omits it and failed before the setting was added |
| R-04b | P3 | SecurityChainTest did not check the JSON code | Fixed: AUTH-001 and AUTH-005 asserted |
| R-05 | P3 | `.codex/hooks*` is untracked and not ignored | Fixed: the user chose to back up and remove `.codex/`; it is git-ignored |
