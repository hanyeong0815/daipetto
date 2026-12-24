# Task protocol

How work is recorded, reviewed and accepted. Roles and models are in [CLAUDE.md](../CLAUDE.md), project rules in [AGENTS.md](../AGENTS.md), environment rules in [SETUP.md](SETUP.md).

## When to create a task folder

Create `.ai-collab/tasks/<YYYY-MM-DD-topic>/` for work that needs review or outlives one session. Small edits need no folder. Finished folders are history: do not rewrite them.

```text
TASK.md          scope, acceptance criteria, decisions, status (main session)
TEST-ITEMS.md    test items and results
REVIEW-001.md    findings and verdict of each review round
```

Start from the [templates](templates/). Records are in English and contain no secrets, personal data or full console logs.

## Cycle

1. **Specify.** The main session writes TASK.md with testable acceptance criteria and exclusions.
2. **Implement.** An implementation agent changes the code and its tests, and reports files, commands and results.
3. **Review.** `reviewer` gets TASK.md, the exact diff and the report. The code under review stays unchanged until the review ends.
4. **Fix.** The implementation agent fixes confirmed findings and a new review round follows. If the same change fails review twice, `senior-dev` takes over.
5. **Test.** `test-designer` writes items; `test-reviewer` checks coverage and expected values; the runners execute; `test-reviewer` compares results with actual behavior. A failed item goes back to step 4.
6. **Close.** Sync documents, record the evidence, and ask the user to approve the commit.

The main session checks each finding against the code before sending it on. It may reject one with a recorded reason, but only the user accepts a material risk or a scope change.

| Status | Meaning |
|---|---|
| PLANNED | Scope and criteria recorded |
| IMPLEMENTING | Code is changing |
| IN_REVIEW | Code is frozen for review or test |
| VERIFIED | Review ACCEPTED and required tests passed on the same code |
| CLOSED | Delivered. If review was skipped, record the reason and never call it VERIFIED |
| BLOCKED | The missing input and the unblock condition are recorded |

## Findings and evidence

- P0: critical failure. P1: must fix now. P2: normal defect. P3: minor. P0–P2 are fixed before VERIFIED; a P3 may stay with a reason.
- A finding has a stable ID, `file:line`, trigger, effect and evidence. A missing practice gap (AGENTS.md §10) is not a finding.
- Evidence is the command, the directory and the actual result. Separate what you ran from what another agent reported. If something was not run, say so.
- Passing mocks do not prove SQL, constraints or concurrency.
- A changed diff invalidates the earlier acceptance of the parts it touches.

## Parallel work

Agents that run at the same time write to separate files and use separate databases, ports and build outputs. Never reset, clean or overwrite changes you did not make. Commit, push, merge, deploy and external messages need the user's approval; a task record grants none of them.
