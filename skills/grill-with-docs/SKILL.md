---
name: grill-with-docs
description: Grilling session that challenges your plan against the existing domain model, sharpens terminology, and updates documentation (CONTEXT.md, ADRs, INVARIANTS.md) inline as decisions and project-local laws crystallise. Use when user wants to stress-test a plan against their project's language and documented decisions.
---

<what-to-do>

Interview me relentlessly about every aspect of this plan until we reach a shared understanding. Walk down each branch of the design tree, resolving dependencies between decisions one-by-one. For each question, provide your recommended answer.

Ask the questions one at a time, waiting for feedback on each question before continuing.

If a question can be answered by exploring the codebase, explore the codebase instead.

</what-to-do>

<supporting-info>

## Domain awareness

During codebase exploration, also look for existing documentation:

### File structure

Most repos have a single context:

```
/
├── CONTEXT.md
├── docs/
│   └── adr/
│       ├── 0001-event-sourced-orders.md
│       └── 0002-postgres-for-write-model.md
└── src/
```

If a `CONTEXT-MAP.md` exists at the root, the repo has multiple contexts. The map points to where each one lives:

```
/
├── CONTEXT-MAP.md
├── docs/
│   └── adr/                          ← system-wide decisions
├── src/
│   ├── ordering/
│   │   ├── CONTEXT.md
│   │   └── docs/adr/                 ← context-specific decisions
│   └── billing/
│       ├── CONTEXT.md
│       └── docs/adr/
```

Create files lazily — only when you have something to write. If no `CONTEXT.md` exists, create one when the first term is resolved. If no `docs/adr/` exists, create it when the first ADR is needed.

## During the session

### Challenge against the glossary

When the user uses a term that conflicts with the existing language in `CONTEXT.md`, call it out immediately. "Your glossary defines 'cancellation' as X, but you seem to mean Y — which is it?"

### Sharpen fuzzy language

When the user uses vague or overloaded terms, propose a precise canonical term. "You're saying 'account' — do you mean the Customer or the User? Those are different things."

### Discuss concrete scenarios

When domain relationships are being discussed, stress-test them with specific scenarios. Invent scenarios that probe edge cases and force the user to be precise about the boundaries between concepts.

### Cross-reference with code

When the user states how something works, check whether the code agrees. If you find a contradiction, surface it: "Your code cancels entire Orders, but you just said partial cancellation is possible — which is right?"

### Update CONTEXT.md inline

When a term is resolved, update `CONTEXT.md` right there. Don't batch these up — capture them as they happen. Use the format in [CONTEXT-FORMAT.md](./CONTEXT-FORMAT.md).

`CONTEXT.md` should be totally devoid of implementation details. Do not treat `CONTEXT.md` as a spec, a scratch pad, or a repository for implementation decisions. It is a glossary and nothing else.

### Offer ADRs sparingly

Only offer to create an ADR when all three are true:

1. **Hard to reverse** — the cost of changing your mind later is meaningful
2. **Surprising without context** — a future reader will wonder "why did they do it this way?"
3. **The result of a real trade-off** — there were genuine alternatives and you picked one for specific reasons

If any of the three is missing, skip the ADR. Use the format in [ADR-FORMAT.md](./ADR-FORMAT.md).

### Capture invariants when a cross-cutting law surfaces

When grilling reveals a **project-local law** — a property that would be a bug if violated *regardless of any feature's requirements*, tested once and relied on everywhere — capture it as an invariant. Typical triggers: an identity key must stay stable, a class of data must never cross a boundary, an operation must be idempotent under a named key, a state transition must be impossible. This is the law that a *future, unrelated* slice could silently break — the reason it lives in a registry with a standing test, not in one feature's acceptance criteria.

Distinguish it from its neighbours:

- **Acceptance criterion** ("user can submit a draft order") → belongs on the issue, not here.
- **ADR** ("we use Postgres") → a decision, not a law.
- **Aspiration** ("inputs should be validated") with no test → a comment. Either write the test or skip the line.

A law quantifies over all future code, but a test only checks the cases it names — an enforcing test that hard-codes today's known cases stays green while tomorrow's new surface violates the law. Before writing the test, find what makes the law *mechanically* checkable:

- **Chokepoint.** Every instance of the law's subject flows through one seam. The invariant test is then two parts: the seam obeys the law, and a structural bypass test that nothing else in the codebase reaches the underlying capability (forbidden imports/APIs outside the sanctioned module). If no chokepoint exists, the invariant isn't enforceable yet — the first task is the refactor that creates the seam, not the test.
- **Enumerated surface.** When the law ranges over a listable set (collections, routes, message types), derive the list from the code and iterate over it, with a known-set assertion — so a new member either auto-enrolls in coverage or fails the suite loudly, instead of escaping it silently.
- **Known gaps.** Where coverage is genuinely partial, mark each uncovered surface with a `test.todo`-style entry in the invariant's test file so every run prints the debt. The registry line must never silently claim more than the test checks.

Capture it the moment it surfaces, the same way you update `CONTEXT.md` — don't batch it. **Write the enforcing test in `tests/invariants/` first, then add the one-line entry to `INVARIANTS.md`**: if the test does not exist, the line does not exist. If a law later stops holding, delete the line and its test in the same commit. Use the format in [INVARIANTS-FORMAT.md](./INVARIANTS-FORMAT.md).

</supporting-info>