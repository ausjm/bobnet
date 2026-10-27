# Good and Bad Tests

Test observable behavior through the public interface - what a caller cares about, not how it's built.
Good tests survive internal refactors; bad ones break when you rename internals without changing behavior.

Red flags: mocking internal collaborators, asserting that a mock was called (or on call counts/order), testing private methods, a test name describing HOW not WHAT.
`expect(mockPayment.process).toHaveBeenCalledWith(...)` asserts on an internal call; assert on the outcome `checkout()` promises instead.

Verify through the interface, not around it:

```typescript
// BAD - bypasses the API to read the DB directly
const row = await db.query("SELECT * FROM users WHERE name = ?", ["Alice"]);
// GOOD - checks the behavior the interface promises
const user = await createUser({ name: "Alice" });
expect((await getUser(user.id)).name).toBe("Alice");
```

Keep test-only code out of production classes.
A cleanup method only tests call (e.g. `session.destroy()`) belongs in a test helper - on the production object it reads as real API and is dangerous if ever invoked for real.
