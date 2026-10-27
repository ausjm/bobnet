---
name: grill-me
description: Use when the user wants to stress-test a plan or design, says "grill me", or has a half-formed idea that needs interrogation before any code is written.
---

# Grill Me

## Overview

Interview the user relentlessly about a plan or design until you reach shared understanding. Walk down each branch of the design tree, resolving dependencies between decisions one-by-one.

**Core principle:** Every question gets a recommended answer from you, asked one at a time, with the answer waited for before moving on.

## When to Use

- User says "grill me", "stress-test this", or asks you to challenge a plan
- A plan exists but has unresolved branches
- Before `to-prd` or `to-issues`

**Don't use when:** the codebase can answer the question. Explore the code instead of asking.

## How to ask

- One question at a time. No batching.
- Recommend an answer with every question.
- Resolve dependencies before moving to dependent decisions.
- If the code answers it, read the code and report; don't ask.