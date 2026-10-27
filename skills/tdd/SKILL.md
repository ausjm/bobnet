---
name: tdd
description: Test-driven development, red-green-refactor. Use when building a feature or fixing a bug test-first, or when handed an issue whose acceptance criteria are the test list.
---

# Test-Driven Development

Tests verify behavior through public interfaces, never implementation - a test that breaks when you refactor without a behavior change is testing the wrong thing. Detail: [tests.md](tests.md), [mocking.md](mocking.md).

The issue's acceptance criteria are the approved spec and your ordered test list. Don't re-confirm scope or interface, don't seek approval. For each bullet, top to bottom:

```
RED:   write the test for this bullet → run it → confirm it fails for the
       right reason (feature missing, not a typo or error)
GREEN: minimal code to pass → passes
```

One bullet at a time, minimal code, don't build ahead for later bullets. **Never write all the tests first** - bulk tests verify imagined behavior and couple to shape; each test should respond to what the last cycle taught. Bullet 1 is the tracer: the narrowest end-to-end path that proves the slice. For a bug fix, bullet 1 instead reproduces the reported behavior through the public interface, at the outermost layer that can express it - run it against unmodified code first, so the fix is proven against the real failure. Use the project's domain vocabulary; respect ADRs you touch. If the slice introduces a new resource class or a new crossing of a boundary that a law in `INVARIANTS.md` governs, extend that law's enforcing test in the same slice - an invariant test only guards the surfaces it knows about, and new surfaces drift outside it silently.

GREEN means the code satisfies the assertion as first written. If a test will only pass after you weaken its assertion - an exact match loosened to a contains/`.some()` scan, a broadened matcher, asserting a subset of the result - the code is wrong, not the test: stop and fix the code. A bent assertion turns the bug into spec. The one legitimate case is a test that deliberately asserts temporary scaffolding behavior awaiting a future slice: mark it with the tracking issue in its name or a comment, so a future agent flips it rather than preserves it.

When the suite is green, refactor (extract duplication, deepen modules), keeping tests on the public interface, rerunning tests after each step. **Never refactor while RED.**

If the first AC bullet is "Existing tests pass unchanged," it's a prefactor: skip RED/GREEN, restructure under the green suite keeping every test passing, then stop.
