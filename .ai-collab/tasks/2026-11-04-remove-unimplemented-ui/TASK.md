# Task: Remove UI for unimplemented features

- Task ID: 2026-11-04-remove-unimplemented-ui
- Coordinator (single writer): Claude Code
- Implementer: Claude Code
- Reviewer: none (review: skipped; Codex paused by the user on 2026-12-22, no ChatGPT subscription)
- Mode: implementation-and-review
- Status: IMPLEMENTING (review: skipped; awaiting user approval to commit)
- Updated at (ISO 8601 with timezone): 2026-12-22T00:00:00+09:00
- User request reference or concise authorized scope: User (2026-11-04): remove interfaces/UI for technologies not yet applied (OAuth etc.) from frontend and backend; pre-placed UI is harmful.
- Source checkout, branch, initial HEAD: E:/workspace/daipetto, `chore/frontend/remove-unimplemented-ui` from `chore/security-and-portability` f5fba8c
- Owned files/modules and concurrent work: frontend/src/pages/{Login,Register,PetRegister}Page.tsx, TODO.md; no concurrent work

## Requirements

| ID | Input/action | Expected observable result | Planned verification |
|---|---|---|---|
| AC-01 | SC-001 login screen | No Google/LINE buttons, no "or" divider, no dead `href="#"` forgot-password link | diff review, grep |
| AC-02 | SC-002 register screen | No Google/LINE buttons/divider; no dead terms chevron buttons; consent checkboxes still work | diff review |
| AC-03 | SC-005 pet register/edit | No photo-upload placeholder (image upload undecided, docs/05 already says 未実装) | diff review |
| AC-04 | Backend | No OAuth/social code or dependency exists in spring-api/analysis-api; nothing to remove | grep |
| AC-05 | Build | `tsc -b && vite build` passes | npm run build |

## Exclusions and constraints

Practice gap symptoms/summary untouched. Docs/05 SC-001/SC-002 never listed social login; no spec change. TODO.md design-undecided items (social login, image upload) remain open.

## Decisions

- Scope interpreted as all dead UI for unimplemented features found by searching (social login, password reset, terms detail, pet photo), per the user's "OAuth 등".

## Progress references

- Latest published handoff: HANDOFF-001.md
- Latest final review: none
- Next actor and action: user approves the commit; Claude Code commits, pushes and closes the task
- Blocker and unblock condition, if any: none

## Closure
