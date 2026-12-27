---
alwaysApply: true
description: >
  C# style: .editorconfig and analyzers decide, modern C# 14 in new files,
  no drive-by syntax conversions, null safety, precise types, async and lifetimes.
---

# C# Coding Style

- **`.editorconfig` and analyzers own style, including `var`; follow them and match the file you are editing.** Style that a tool can check belongs in the build, not in a review.
- **In new files write modern C#: file-scoped namespaces, one type per file, primary constructors for DI, collection expressions, switch expressions and patterns.** Use only what the project's `LangVersion` supports.
- **Never convert existing code to newer syntax inside an unrelated change.** It hides the real change; propose a separate `dotnet format` pass (ES-010).
- **Records for new DTOs, requests, responses and value objects.** Check model binding and validation attributes before converting an existing class.
- **New classes are `sealed` unless designed for inheritance, and `internal` unless another project uses them.** Smaller surface, fewer accidental dependencies.
- **Parse untrusted input into precise types and make illegal states unrepresentable.** (ES-021)
- **`Async` suffix on methods returning `Task`/`ValueTask`, except controller actions and tests.** MVC strips the suffix from action names, and tests are named for behaviour.
- **Keep nullable reference types on, and fix a warning at its source; every `!` needs a reason the compiler can't see.** Prefer `required` members and a check at the boundary.
- **Never block on async (`.Result`, `.Wait()`, `GetAwaiter().GetResult()`), write `async void` outside event handlers, or leave a `Task` unobserved.** It starves the thread pool, crashes the process or loses the exception.
- **Never let a singleton hold a scoped service, or run two operations at once on one `DbContext`.** Create a scope per unit of work with `IServiceScopeFactory`.
- **Dispose what you create with `using` / `await using`, and never dispose what DI injected.**
- **Names reveal intent; comments explain why, not what.** (ES-033)

```csharp
// DO, in a new file
internal sealed class OrderService(AppDbContext db, TimeProvider clock)
{
    public async Task<Order?> GetAsync(Guid id, CancellationToken ct) =>
        await db.Orders.FindAsync([id], ct);
}

// DON'T
public Order Get(Guid id) => _db.Orders.FindAsync(id).Result;
```
