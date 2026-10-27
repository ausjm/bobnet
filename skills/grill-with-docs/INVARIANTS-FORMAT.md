# INVARIANTS.md Format

## Structure

```md
# Project Invariants

Project-local laws enforced by `tests/invariants/`. One line per law. Delete the line when the law no longer holds.

INV-01 · Every Order is keyed by a server-issued UUID, never email. · tests/invariants/identity.test.ts
INV-02 · Money is stored as integer minor units, never float. · tests/invariants/money.test.ts
INV-03 · Submitting payment twice with the same idempotency key is a no-op. · tests/invariants/idempotency.test.ts
INV-04 · PII never leaves the service boundary in logs or LLM prompts. · tests/invariants/sensitivity.test.ts
INV-05 · Every refund writes an append-only audit row before returning. · tests/invariants/audit.test.ts
INV-06 · A failed charge leaves no Order in "paid" state. · tests/invariants/failure.test.ts
```

## Line format

```
INV-NN · {one-sentence law} · {path to the test that enforces it}
```

The middle dot `·` separates the three columns.
The test path is part of the line - if the path does not exist, the line does not exist.

## Rules

- **Cap at ~40 lines.** This is an index, not a spec. If you need more room, push the detail into the test.
- **One sentence per line.** A reader should know the law without opening the test.
- **Sequential numbering.** Scan for the highest existing `INV-NN` and increment by one. Do not reuse IDs after deletion - git history covers retired laws.
- **Use the project's domain vocabulary.** Pull canonical terms from `CONTEXT.md` so the invariant line and the codebase agree.
- **The line claims only what the test checks.** Prefer enforcing tests that own the only path (chokepoint plus a structural bypass check) or derive their surface from the code (enumerate and assert the known set) over hard-coded cases; mark known-uncovered surfaces with `test.todo`-style entries in the test file. Drift belongs in the runner output, never in a scope caveat on this line.

What qualifies, what doesn't, and when to delete are decision-time criteria and live in the skill's capture-invariants section, applied before this file loads.
The short form: a law is a bug if violated regardless of feature requirements, tested once and relied on everywhere; style conventions are linter rules, not invariants; deletion removes the line and its test in the same commit, with the message recording why.
