---
name: next-issue
description: Select and complete the next workable issue end-to-end - queue selection, branch, TDD implementation, validation, PR - then stop at the human gate. Use when told to work the queue, pick up the next issue, "grab the next ticket", or handed a specific issue number to implement.
---

# Next Issue

One issue, one branch, one PR, then stop. Tracker specifics, the queue
mechanism, branch naming, and the definition of done live in `AGENTS.md` -
this skill is the order of operations and the stop conditions, re-read fresh
at the moment they apply.

## Process

### 1. Select

If the user handed you an issue number, that is the issue. Otherwise use the
queue mechanism `AGENTS.md` describes and take its top item. **Never
hand-list issues to find work** - the queue encodes priority, blocking, and
in-flight state you would otherwise re-derive wrong.

### 2. Preflight

Read the full issue body and all comments. Confirm it is actually workable:
carries the grabbable marker, is not blocked, has no open PR already. If the
acceptance criteria are ambiguous or you discover an unrecorded blocker,
**comment on the issue and stop** - do not invent scope, do not push through.

### 3. Branch

Cut the branch from up-to-date `main` (fetch first), named per the
`AGENTS.md` convention with the issue number in it.

### 4. Implement

Invoke the `tdd` skill. The issue's acceptance criteria are the approved
spec and the ordered test list - do not re-confirm scope, do not build ahead
of the bullets.

### 5. Validate

Run the project's full validation command and get it green; run any
per-loop checks (typecheck, lint) `AGENTS.md` calls out during the cycle,
not only at the end. **Never weaken or skip an invariant test to get green.**
If validation stays red after honest effort, comment your findings on the
issue and stop - a red PR is worse than a documented blocker.

### 6. Open the PR and stop

PR body: summary + the issue's acceptance-criteria checklist + the closing
keyword linking the issue. Then stop:

- **Never merge or approve** - the human test-and-merge is the gate.
- **Never grab a second issue in the same invocation** - the next iteration
  starts from a fresh `main` after the human acts.

## Stop conditions (any one of these ends the run)

1. Ambiguous acceptance criteria → comment and stop.
2. Unrecorded blocker discovered mid-slice → comment and stop.
3. Validation red after honest effort → comment findings and stop.
4. PR opened → stop.
