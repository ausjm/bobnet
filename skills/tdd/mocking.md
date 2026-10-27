# Mocking

Mock at **system boundaries only** - external APIs, time/randomness, sometimes the DB or filesystem (prefer a real test DB).
Never mock your own classes, internal collaborators, or anything you control; if you're reaching for that, the design is too coupled - inject the dependency instead.

Prefer specific operations over one generic fetcher, so each mock returns one shape with no conditional logic:

```typescript
// GOOD - each independently mockable
const api = { getUser: id => ..., createOrder: data => ... };
// BAD - mock must branch on endpoint
const api = { fetch: (endpoint, opts) => ... };
```

## Traps

**Mock at the right level.** Mock the slow/external operation, not a high-level method whose side effects the test relies on - or the behavior under test silently vanishes:

```typescript
// BAD: mocking the whole manager skips the config write the test needs,
//      so the duplicate is never detected
await addServer(config);
await addServer(config); // should throw - won't
// GOOD: mock only the slow server startup; the dedupe path stays real
```

If you don't know what side effects a test depends on, run it against the real implementation first, then mock minimally.

**Mirror the real shape.** A mock with only the fields your test reads fails silently when downstream code touches one you omitted. Mock the complete response as the real API returns it.

**Don't assert on the mock.** Checking that a `*-mock` element rendered, or that a mock was called, tests the mock, not your code. Assert on observable behavior.

**Setup outgrowing the test** is the signal to drop the mock and use the real component.
