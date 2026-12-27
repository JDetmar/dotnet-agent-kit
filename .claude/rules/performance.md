---
alwaysApply: true
description: >
  Performance defaults for .NET: CancellationToken propagation, TimeProvider,
  IHttpClientFactory, bounded work, no-tracking reads and safe bulk updates.
---

# Performance Rules

- **Pass `CancellationToken` through every async call.** A dropped token keeps cancelled requests burning the database and thread pool (ES-043).
- **Inject `TimeProvider`, or the repository's own clock; never call `DateTime.Now` / `DateTime.UtcNow` directly in new code.** Time becomes testable.
- **Never `new HttpClient()` per call.** Use `IHttpClientFactory` or typed clients; direct instances exhaust sockets and ignore DNS changes.
- **Read-only queries project with `Select` or use `AsNoTracking()`, and never query inside a loop (N+1).** Tracking and extra round trips cost memory and time.
- **Before using `ExecuteUpdateAsync` / `ExecuteDeleteAsync`, check for audit, soft-delete or domain-event logic in `SaveChanges`.** Bulk operations bypass it silently.
- **Bound every queue, page size, fan-out and retry.** Unbounded work turns one slow dependency into an outage (ES-045, ES-047).
- **For new caching prefer `HybridCache`.** Stampede protection, L1 + L2 and tag invalidation come built in.
- **Measure before optimizing** (BenchmarkDotNet, `dotnet-counters`); then reach for compiled queries, `ValueTask` or pooled buffers.

```csharp
// DO
public Task<OrderSummary?> GetAsync(Guid id, CancellationToken ct) =>
    db.Orders.Where(o => o.Id == id)
        .Select(o => new OrderSummary(o.Id, o.Total))
        .FirstOrDefaultAsync(ct);

// DON'T
var order = await db.Orders.Include(o => o.Lines).FirstOrDefaultAsync(o => o.Id == id); // no token, tracked
```
