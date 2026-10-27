---
name: to-prd
description: Use when the user asks for a PRD from the current conversation, or after a grilling session has resolved the design and the next step is to publish a spec.
---

# To PRD

## Overview

Synthesize the current conversation context and codebase understanding into a PRD and publish it to the project issue tracker.

**Core principle:** Do NOT interview the user - they've already been grilled. The intent is already resolved.

## When to Use

- After `grill-me` or `grill-with-docs`
- User asks for a PRD from the current context
- Prototype work or design discussion has crystallised and needs a spec

**Don't use when:** the design still has open branches. Re-grilling here is the failure mode.

## Setup

The issue tracker and its interface are documented in `AGENTS.md` (here: GitHub Issues via `gh-axi`). Ask once if ambiguous.

## Process

1. Explore the repo if you haven't already. Use the domain vocabulary from `CONTEXT.md` throughout, and respect ADRs in the area you're touching.

2. Sketch the modules to build or modify. Favor deep modules: small interface, complex implementation, rarely changes. Confirm the module list with the user and ask which need tests.

3. Write the PRD using the template below and publish it to the issue tracker. Do NOT apply the `ready-for-agent` label: that label marks queue-grabbable slices with behavioral acceptance criteria, and a PRD in the coding agent's queue is a bug. The PRD is the parent that `to-issues` consumes.

## Gotchas

- **Do not re-interview.** This skill runs after `grill-me` / `grill-with-docs` / prototype work; the intent is already resolved. Asking more discovery questions is the failure mode.
- **No file paths or code snippets in the PRD.** They go stale. The one exception: a prototype-produced snippet that encodes a decision more precisely than prose (state machine, reducer, schema, type shape) - inline only the decision-rich parts.
- **Use canonical terms from `CONTEXT.md`.** If the user uses a synonym, use the canonical form and note the alias in the PRD if it matters.

<prd-template>

## Problem Statement

The problem that the user is facing, from the user's perspective.

## Solution

The solution to the problem, from the user's perspective.

## User Stories

A numbered list, `US-NN`, one story per distinct observable capability:

US-1. As an <actor>, I want <capability>, so that <benefit>

One story per behavior, not per permutation - no near-duplicates, no
speculative actors. This list is the coverage spine: `to-issues` maps every
slice against it, and slices reference stories by ID ("Covers: US-3, US-7"),
so distinctness and stable IDs matter more than volume.

## Implementation Decisions

A list of implementation decisions that were made. This can include:

- The modules that will be built/modified
- The interfaces of those modules that will be modified
- Technical clarifications from the developer
- Architectural decisions
- Schema changes
- API contracts
- Specific interactions

Do NOT include specific file paths or code snippets. They may end up being outdated very quickly.

Exception: if a prototype produced a snippet that encodes a decision more precisely than prose can (state machine, reducer, schema, type shape), inline it within the relevant decision and note briefly that it came from a prototype. Trim to the decision-rich parts - not a working demo, just the important bits.

## Testing Decisions

A list of testing decisions that were made. Include:

- A description of what makes a good test (only test external behavior, not implementation details)
- Which modules will be tested
- Prior art for the tests (i.e. similar types of tests in the codebase)

## Out of Scope

A description of the things that are out of scope for this PRD.

## Further Notes

Any further notes about the feature.

</prd-template>
