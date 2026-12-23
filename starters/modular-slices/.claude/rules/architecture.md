---
alwaysApply: true
description: >
  The repository's own architecture wins. Defaults for new applications,
  dependency direction, executable boundaries, and when an interface is earned.
---

# Architecture Rules

- **The repository's own architecture wins: read its CLAUDE.md, ADRs and neighbouring code, then add to the structure already there.** A second style beside the first costs more than either style alone.
- **Never swap out controllers, repositories, a mediator or a layer layout unless the task asks for it.** If the existing choice causes a real problem, say so and let the owner decide.
- **For a new business application only, start from modular slices and confirm with the architecture-advisor skill.** Record the choice, the alternatives and the consequences in an ADR (ES-019).
- **Dependencies point inward: domain logic never references the web framework, persistence or infrastructure.** (ES-020)
- **Extend the repository's architecture tests when you add a project or module; if it has none, propose them rather than adding them unasked.** Layering that matters should fail the build, not live in prose (ES-018).
- **Add an interface only for a second implementation, a real boundary, a useful test seam or a volatile dependency.** (ES-020)
- **In new code use `DbContext` directly, and advise against a generic repository or unit of work before writing one; where the codebase already has repositories, use them.** `DbContext` already is both, and a wrapper hides change tracking and bulk updates.
- **Modules meet only through their contracts, and shared projects never hold business rules.** Applies wherever a codebase has modules.

```csharp
// The repository uses controllers over application services.
public interface IOrderService { Task<bool> CancelAsync(Guid id, CancellationToken ct); }

// DO: add the feature the way its neighbours are written
public sealed class OrdersController(IOrderService orders) : ControllerBase
{
    [HttpPost("{id:guid}/cancel")]
    public async Task<IActionResult> Cancel(Guid id, CancellationToken ct) =>
        await orders.CancelAsync(id, ct) ? NoContent() : NotFound();
}

// DON'T: bring in a second style for one feature
// app.MapPost("/orders/{id:guid}/cancel", async (Guid id, AppDbContext db) => { ... });
```
