---
alwaysApply: true
description: >
  One error contract per API, explicit expected failures, ProblemDetails for new
  APIs, deliberate exception handling, and safe timeouts and retries.
---

# Error Handling Rules

- **Follow the repository's existing error contract; never introduce a second one.** Status codes, `type` values and error codes are part of a published API, so change them only additively (ES-014).
- **Expected failures are explicit outcomes.** Use the repository's own form. Where none exists, return a `TypedResults` union from minimal API handlers and `Result<T>` elsewhere.
- **New HTTP APIs return ProblemDetails (RFC 9457) with a stable `code` extension.** Clients switch on codes; detail text changes.
- **Every web host handles unexpected exceptions in one place and leaks no internals.** `AddProblemDetails()` with `UseExceptionHandler()`, or the repository's middleware.
- **Never leave a `catch` empty, and catch `Exception` only at an outer boundary; rethrow with `throw;`, and never treat the caller's own cancellation as a failure (a timeout is one).** A degraded result must be visible and diagnosable (ES-034).
- **Log with message templates or `[LoggerMessage]`, never interpolated strings, and log a failure once, where it is handled.**
- **Every remote call has a deadline; retry only when repeating it is safe, with a bounded count, backoff and jitter.** `AddStandardResilienceHandler()` retries POST too: call `options.Retry.DisableForUnsafeHttpMethods()` or send an idempotency key (ES-043, ES-044).
- **Anything that records money, entitlements or must-not-lose data tolerates retries and concurrent double submission.** Use a unique constraint or idempotency key in one transaction, and test it concurrently (ES-022).
- **Validate at the edges, not again inside internal methods.**

```csharp
// DO: the write is not retried blindly
services.AddHttpClient("payments").AddStandardResilienceHandler(options =>
    options.Retry.DisableForUnsafeHttpMethods());

// DON'T
// try { await payments.ChargeAsync(order, ct); } catch { }
```
