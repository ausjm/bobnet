---
name: to-issues
description: Break a plan, spec, or PRD into independently-grabbable issues on the project issue tracker using tracer-bullet vertical slices. Use when user wants to convert a plan into issues, create implementation tickets, or break down work into issues.
---

# To Issues

Break a plan into independently-grabbable issues using vertical slices (tracer bullets).

Tracker specifics and the label vocabulary live in `AGENTS.md`. All tracker reads and writes go through `gh-axi`.

## Process

### 1. Gather context

Work from whatever is already in the conversation context. If the user passes an issue reference (issue number, URL, or path) as an argument, fetch it with `gh-axi issue view` and read its full body and comments.

### 2. Explore the codebase (optional)

If you have not already explored the codebase, do so to understand the current state of the code. Issue titles and descriptions should use the project's domain glossary vocabulary, and respect ADRs in the area you're touching.

### 3. Draft vertical slices

Break the plan into **tracer bullet** issues. Each issue is a thin vertical slice that cuts through ALL integration layers end-to-end, NOT a horizontal slice of one layer.

Slices may be 'HITL' or 'AFK'. HITL slices require human interaction, such as an architectural decision or a design review. AFK slices can be implemented and merged without human interaction. Prefer AFK over HITL where possible.

<vertical-slice-rules>
- Each slice delivers a narrow but COMPLETE path through every layer (schema, API, UI, tests)
- End-to-end means reaching the behavior someone observes, not the persistence layer: if the slice produces data an existing feature consumes, "record written" is not the end of the path - the slice isn't complete until that consumer observably uses the new data, and the tracer criterion must land there
- A completed slice is demoable or verifiable on its own
- Prefer many thin slices over few thick ones
- Prefactors are separate blocking issues, never folded into a slice - a slice changes behavior, a prefactor changes structure only
</vertical-slice-rules>

**Prefactors.** When a slice needs groundwork to land cleanly - an extraction, a new seam, a rename ("make the change easy, then make the easy change") - emit that groundwork as its own issue and give the slice a native `blocked by` edge to it. A prefactor's acceptance criteria are behavior-preserving; its first criterion is always "Existing tests pass unchanged." Give a prefactor at least the priority of the slice it unblocks, so it isn't starved behind unrelated work. A prefactor is almost always AFK.

### 4. Quiz the user

Present the proposed breakdown as a numbered list. For each item, show:

- **Title**: short descriptive name
- **Type**: HITL / AFK
- **Blocked by**: which other items (if any) must complete first
- **User stories covered**: which user stories this addresses (if the source material has them)

Prefactors appear as their own rows; the slice they enable lists them under Blocked by.

Ask the user:

- Does the granularity feel right? (too coarse / too fine)
- Are the dependency relationships correct?
- Should any slices be merged or split further?
- Is any groundwork better split out as a prefactor?
- Are the correct slices marked HITL vs AFK?

Iterate until the user approves the breakdown.

### 5. Publish the issues to the issue tracker

For each approved item - prefactors and slices alike - publish with `gh-axi` using the template below. Publish in dependency order (blockers first) so you can set real blocking relationships.

Each published slice needs **three** things set; the coding agent's queue search (see `AGENTS.md`) reads all three:

- **Grabbable marker - the `ready-for-agent` label.** Stamp it on AFK slices and prefactors; **withhold it from HITL slices** so they never enter the agent's queue.
  `gh-axi issue edit <n> --add-label ready-for-agent`
- **Blocking relationships - set natively** (GitHub blocked-by), not as body text. The native edge is what makes an issue queryable as `is:blocked` and clears automatically when the blocker closes; GitHub renders the relationship in the issue UI, so there is no body "Blocked by" section to keep in sync. There is no dedicated subcommand yet - set edges through `gh-axi api` against GitHub's issue-dependencies endpoint (confirm the current endpoint in GitHub's docs before first use; don't guess).
- **Priority - exactly one `P0`-`P3` label** (`P0` = most urgent) on every grabbable slice. Exclusivity is enforced here, not by GitHub: adding a priority label means removing any sibling `P*` labels in the same edit.
  `gh-axi issue edit <n> --add-label P1 --remove-label P0,P2,P3`
  A prefactor takes **at least** the priority of the slice it unblocks, so it isn't starved behind unrelated work.

<issue-template>
## Parent

A reference to the parent issue on the issue tracker (if the source was an existing issue, otherwise omit this section).

## What to build

A concise description of this vertical slice - the end-to-end behavior, not layer-by-layer implementation. Avoid file paths and code snippets; they go stale fast. Exception: if a prototype produced a snippet that pins a decision more precisely than prose can (state machine, reducer, schema, type shape), inline just the decision-rich bits and note it came from a prototype.

## Acceptance criteria

One bullet per observable behavior, written as a spec sentence - what the system does through its public interface, never how. Each criterion must be independently verifiable: it becomes exactly one test in the coding agent's TDD loop. Order them so bullet 1 is the thinnest end-to-end path (the tracer bullet) and each later bullet adds one behavior or failure mode.

- [ ] <tracer: narrowest complete path through all layers>
- [ ] <next behavior>
- [ ] <edge or failure behavior>

For a prefactor, criteria are behavior-preserving and the first is always:

- [ ] Existing tests pass unchanged

Do not write implementation-shaped criteria ("exposes a PaymentService", "adds a users table") - they describe structure, not behavior, and breed tests coupled to internals.
</issue-template>

Do NOT close or modify any parent issue.
