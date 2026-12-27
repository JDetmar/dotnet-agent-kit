# Code Correctness Reference

Loaded by `/dotnet-audit code`, and useful while writing async, DI or EF Core code.
Everything here compiles. Most of it passes a single-user test and fails in production.

## Step 1: Let the tools find candidates

```
get_diagnostics(scope: "solution", severityFilter: "warning")  -- nullability, unused, obsolete
detect_antipatterns(projectFilter: <project>)                  -- the list below
get_di_registrations()                                         -- captive dependencies, duplicates
find_dead_code(scope: "solution")                              -- unused types and members
```

`detect_antipatterns` covers `async void`, sync-over-async, `new HttpClient()`,
`DateTime.Now`, broad and empty `catch`, interpolated logging, public async methods with
no `CancellationToken` parameter, tracked read queries and `#pragma` without restore. It
does not cover the tables below. Its list can be truncated, so take counts from the
summary, and treat medium confidence as something to read, not as a finding. `get_diagnostics` runs no NuGet analyzers, so use the
repository's own build for those. `get_di_registrations` does not list what
`AddDbContext`, `AddHttpClient` or `AddHostedService` registers, so it misses a singleton
that holds a `DbContext`. Read the constructor of every singleton and hosted service.

## Step 2: Check what the tools miss

### Async

| Look for | How it fails | Fix |
|---|---|---|
| A `Task` neither awaited nor stored | Its exception vanishes, and work is lost at shutdown | Await it, or queue it to a `BackgroundService` |
| `Task.Run` in a request that uses scoped services | The scope is disposed while the task still runs | Queue the data, and create a scope in the worker |
| `Task.WhenAll` over one `DbContext` | "A second operation was started on this context" | Await in turn, or use one context per task from `IDbContextFactory` |
| `Task.WhenAll` over an unbounded list | Exhausts connections and sockets | `Parallel.ForEachAsync` with `MaxDegreeOfParallelism` |
| Returning a task from inside a `using` block without `await` | The resource is disposed before the work finishes | `await` inside the block |
| `catch (Exception)` around cancellable work | A caller's cancellation is logged as a failure | `catch (Exception ex) when (ex is not OperationCanceledException \|\| !ct.IsCancellationRequested)`. An `HttpClient` timeout is also an `OperationCanceledException`, so filtering by type alone lets it escape, and that stops a `BackgroundService` and its host |
| A token in scope but not passed on | A cancelled request keeps its query running | Pass `ct`, and enable analyzer CA2016 |
| A request's token passed to work that must finish | A closed browser tab abandons half the work | Use the host's stopping token, and make the work resumable |
| `ValueTask` awaited twice, or cached for several callers to await | Undefined results. One local awaited once is fine | Await it once, or call `.AsTask()` once and share that `Task` |

```csharp
// BAD: the request ends, its scope is disposed, and any exception is lost
_ = Task.Run(() => mailer.SendAsync(orderId));

// GOOD: hand the ID to a bounded queue that a BackgroundService drains
await queue.Writer.WriteAsync(orderId, ct);
```

An in-memory queue loses its contents on a crash. If the work must happen, write it to
an outbox in the same transaction (see the `messaging` skill).

### Dependency injection and lifetimes

| Look for | How it fails | Fix |
|---|---|---|
| A singleton or `BackgroundService` that takes a scoped service | One `DbContext` for the whole process: stale data, then concurrency errors | `IServiceScopeFactory`, one scope per unit of work |
| `IOptionsSnapshot<T>` in a singleton | It is scoped, so resolution throws or captures | `IOptionsMonitor<T>` |
| Mutable fields on a singleton | Races between requests | Immutable state, `ConcurrentDictionary` or a lock |
| A disposable transient resolved from the root provider | Held until the process exits | Resolve it from a scope |
| `BuildServiceProvider()` during registration | A second set of singletons | Use the factory overload `(sp) => ...` |
| `Dispose` called on an injected service | Breaks the next consumer in the scope | The container disposes what it creates |

Scope validation runs only in Development by default. Setting `ValidateScopes` and
`ValidateOnBuild` in a test catches the first two rows, except inside factory lambdas.
Review the rest by hand.

### EF Core

| Look for | How it fails | Fix |
|---|---|---|
| A query, or lazy navigation, inside a loop | N+1 round trips | Project the whole shape with `Select` |
| A list query with no `Take` | Slows as the table grows, until it times out | Page it, with a maximum size |
| `ToListAsync()` before `Where` or `Select` | Loads the table and filters in memory | Filter first |
| Read, decide, then write with no concurrency control | Two requests both pass the check | Row version, unique constraint or conditional `ExecuteUpdateAsync` |
| `ExecuteUpdateAsync` or `ExecuteDeleteAsync` on audited or soft-deleted rows | Bypasses `SaveChanges` logic | Go through tracked entities, or write the audit row too |
| Two `SaveChangesAsync` calls that must agree | A crash between them leaves half the change | One call, or one transaction |
| Several collection `Include`s | Row count multiplies | `AsSplitQuery()` |

```csharp
// BAD: two concurrent requests both see stock and both sell the last item
var item = await db.Items.SingleAsync(i => i.Id == id, ct);
if (item.Stock > 0) { item.Stock--; await db.SaveChangesAsync(ct); }

// GOOD: the database decides, once. This commits immediately, so use one
// transaction if an order row must be written with it
var sold = await db.Items
    .Where(i => i.Id == id && i.Stock > 0)
    .ExecuteUpdateAsync(s => s.SetProperty(i => i.Stock, i => i.Stock - 1), ct);
var outOfStock = sold == 0;   // report this as the repository's conflict response
```

### Nullability and types

| Look for | How it fails | Fix |
|---|---|---|
| `!` or `= null!` with no reason given | `NullReferenceException` far from the cause | `required`, a guard at the boundary, or a real nullable type |
| Deserialized DTOs assumed complete | JSON ignores non-nullable annotations by default | `required` for missing members and `RespectNullableAnnotations` for explicit nulls, then validate |
| `First()` or `Single()` on data that may be absent | An unhandled exception becomes a 500 | `FirstOrDefault` and handle `null` |
| `double` or `float` for money | Rounding errors that add up | `decimal`, with explicit rounding |
| `DateTime` crossing a boundary | Wrong by the UTC offset | `DateTimeOffset`, or `DateOnly` for dates |
| Culture-sensitive parsing or formatting of machine data | Breaks on a server with another locale | `CultureInfo.InvariantCulture` |
| `switch` on an enum with a silent default | A new value is ignored | Throw in the default arm |

### Resources and exceptions

| Look for | How it fails | Fix |
|---|---|---|
| `IDisposable` created without `using` | Leaks handles, connections or pooled memory | `using`, or `await using` for `IAsyncDisposable` |
| `throw ex;` | Loses the original stack trace | `throw;` |
| Log and rethrow at every layer | One failure, five log entries | Log once, where it is handled |
| Event handlers never removed from a long-lived publisher | The subscriber is never collected | Unsubscribe in `Dispose` |
| `Regex` on user input with no timeout | One request can hold a CPU core | `[GeneratedRegex]` with a timeout, or `NonBacktracking` |

## Step 3: Dead code

`find_dead_code` grades its confidence. Before proposing removal, confirm that:

1. `find_references` finds nothing, including in tests.
2. The name is not in a string: reflection, config files or stored type names.
3. No assembly scanning registers it (Scrutor, FluentValidation, `IEndpoint` discovery).
4. It is not public API of a package that others consume.

Report candidates that fail a check as "possibly used", never as dead.

## What is not a finding

- Style that `.editorconfig` or an analyzer owns
- `ConfigureAwait(false)` missing in ASP.NET Core application code, which has no
  synchronization context; it still matters in a library
- An older syntax that works, or a pattern the repository chose in an ADR
- A micro-optimization with no measurement behind it
