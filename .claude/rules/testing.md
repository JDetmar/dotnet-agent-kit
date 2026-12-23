---
alwaysApply: true
description: >
  Testing defaults for .NET: the repository's framework first, behaviour over
  implementation, real database engine, fakes before mocks, determinism, no
  skipping to get green.
---

# Testing Rules

- **Use the repository's test framework, version, fixtures and naming.** xUnit v3 is the default only for a new test project; v2 fixtures use `Task`, v3 uses `ValueTask`.
- **Reproduce a bug with a failing test, as close to the user's path as practical, before fixing it.** It proves you found the real cause.
- **Test database behaviour against the real engine (Testcontainers), never `UseInMemoryDatabase` or SQLite standing in for it.** They have no matching constraints, transactions or SQL. If existing tests rely on one, say so and don't add more (ES-006).
- **Prefer real collaborators, then small fakes; mock only true I/O boundaries.** Interaction-heavy mocks couple tests to internals (ES-004).
- **Assert observable behaviour, including error, boundary and concurrency cases.** HTTP response, database state or published event, never which internal methods ran (ES-001).
- **Control clocks and randomness, share no mutable state, and never use a sleep to hide a race.** (ES-005)
- **Share expensive fixtures** (containers, factories); never start a container per test.
- **Never skip, weaken or re-run a failing test to get green; quarantine a confirmed flake with an owner.** Use a trait the gating run filters out, not `Skip`, and record the lost coverage (ES-003).

```csharp
// DO: real engine, shared fixture (xUnit v3; in v2 both methods return Task)
public sealed class DatabaseFixture : IAsyncLifetime
{
    private readonly PostgreSqlContainer container = new PostgreSqlBuilder("postgres:17").Build();
    public string ConnectionString => container.GetConnectionString();
    public async ValueTask InitializeAsync() => await container.StartAsync();
    public ValueTask DisposeAsync() => container.DisposeAsync();
}

// DON'T
options.UseInMemoryDatabase("TestDb");
[Fact(Skip = "flaky")]
```
