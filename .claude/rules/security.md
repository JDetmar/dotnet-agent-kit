---
alwaysApply: true
description: >
  Security lines for .NET projects: threat model first, no secrets in source,
  parameterized SQL, explicit and owner-scoped authorization, no PII in logs,
  reviewed cryptography, trusted proxies, rate limits and strict CORS.
---

# Security Rules

- **Before changing auth, trust boundaries, sensitive data or value movement, update the threat model.** It comes before the code, scaled to the risk (ES-023).
- **Never put secrets in source, appsettings files, logs or commits.** Use `dotnet user-secrets` locally and a secret store or environment variables when deployed (ES-024).
- **Never log PII, PHI, credentials or tokens at any level.** Log a server-generated ID instead (ES-025).
- **Never build SQL by string concatenation.** EF Core LINQ and `SqlQuery($"...")` interpolation are parameterized; `ExecuteSqlRaw` with `+` is not.
- **Every endpoint states its auth explicitly, in the repository's own style.** `[Authorize]`, `RequireAuthorization(...)` or a deliberate anonymous marker.
- **Scope every by-id query on user-owned data to the caller: 404 for a row they may not see, 403 only for one they may see but not change.** Take the owner from the token, never the request. Wider access, such as admin, needs its own explicit permission. See the `resource-authorization` skill.
- **Never invent cryptography or replace the repository's reviewed scheme.** Use it as designed, or a vetted platform API where there is none. Changing it needs an ADR and a threat model.
- **Behind a proxy, `UseForwardedHeaders()` runs first and trusts only `KnownProxies` / `KnownIPNetworks`.** Otherwise any client can spoof its IP.
- **Rate-limit login, token, password-reset and expensive endpoints per caller, and return 429 with `Retry-After`.** See the `rate-limiting` skill (ES-026).
- **Encrypt traffic in transit, and list explicit CORS origins; never `AllowAnyOrigin()` in production.**
- **Validate all external input at the boundary, with limits on size and rate.** (ES-026)

```csharp
// DO
var mine = await db.Orders.Where(o => o.Id == id && o.OwnerId == user.Id).FirstOrDefaultAsync(ct);
// log.LogInformation("Receipt {ObjectKey} stored", objectKey);

// DON'T
db.Database.ExecuteSqlRaw("SELECT * FROM orders WHERE id = '" + id + "'");
// log.LogDebug("Receipt {FileName} stored for {Email}", fileName, email);
```
