---
name: drift-audit
description: Audit the accumulated codebase against its decision sources (brief/PRD decision rows, ADRs, INVARIANTS.md, glossary) and publish a prioritized findings file written for a fresh agent. Use when the user asks for an architecture review, a conformance audit, a "drift check", or to re-ground the code against the docs. Not for reviewing a single diff - that is code-review; this walks everything that has accumulated since the docs were written.
---

# Drift Audit

Per-slice work is locally green and globally drifting: each PR passes its own
tests while the sum diverges from the documented decisions. This skill
re-derives conformance from scratch and publishes what it finds.

**Report, never fix.** Every finding is a candidate issue for `to-issues`.
Changing code mid-audit contaminates the evidence and exceeds the mandate.

## Process

### 1. Enumerate the decision sources

Read the docs before the code, so the code is judged against the decisions
and not the other way around. The project's context section in `AGENTS.md`
names the sources; typically:

- the brief/PRD - every numbered decision row and open question
- `docs/adr/` - all of them, newest first (later ADRs supersede)
- `INVARIANTS.md` - each law *and* its enforcing test
- `CONTEXT.md` - canonical vocabulary
- any strategy doc - the "why" that code must not foreclose

### 2. Check every decision against code AND tests

Tests are claims, not truth: a test can enshrine the violation. For each
decision row, ADR consequence, and invariant line ask three questions - does
the code conform, does a test enforce it, and does that test assert the
decision or the bug?

Sweep for the recurring drift classes:

- **Contradicted decisions** - code does the opposite of a documented row.
- **Doc-vs-doc forks** - two sources disagree; this needs a human decision,
  never pick a side silently.
- **Invariant over-claim** - the registry line asserts more than its test
  checks; look for surfaces (new resource classes, new boundary crossings)
  the test has never heard of.
- **Bent assertions** - `.some()` over an exact match, broadened matchers,
  subset assertions: each is a bug accommodated instead of fixed.
- **Dead end-to-end paths** - data one feature writes that no consumer ever
  reads (the feature is a no-op regardless of its green tests).
- **Unmarked scaffolding tests** - tests asserting deliberately temporary
  behavior with no tracking-issue marker.
- **Cross-schema string contracts** - free-string fields that must match
  another schema's keys, with nothing validating the match.
- **Unhandled error paths** - background loops and pollers where one thrown
  error kills the process.

### 3. Publish the findings file

Write one dated markdown file at the repo root (or where the user directs).
**Self-sufficiency rule:** it will be read by a cold-start agent with none of
this session's context, so every item carries its own reasoning, `file:line`
evidence, fix direction, and test implications.

<findings-template>
# Recommendations - Drift Audit (<date>)

How to use this file: each item is a candidate issue; follow the repo
workflow in AGENTS.md. Nothing here has been implemented unless marked done.

## P0 - Correctness defects in existing code
## P1 - Design decisions needed before dependent code (flag to the builder; do NOT invent)
## P2 - Cheap now, unrecoverable later
## P3 - Smaller items

## Faulty-test summary (flip, don't preserve)
| Test | Problem |
</findings-template>

Priority rubric: **P0** = wrong behavior shipping today. **P1** = a fork only
a human can resolve, blocking dependent work - state the options and a
recommendation, never the answer. **P2** = alignment that costs little now
and a painful retrofit later. **P3** = hygiene. The faulty-test table exists
so a TDD-driven agent treats those tests as targets, not spec.

## Rules

- Cite `file:line` for every code claim; quote the doc row for every doc claim.
- If a P1 fork blocks a P0 fix, say so explicitly in both items.
- End by offering the natural next step: run the P0 section through `to-issues`.
