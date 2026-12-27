---
name: dotnet-audit
description: >
  Audits existing .NET code for defects that compile cleanly (/dotnet-audit):
  `code` (async, DI lifetimes, DbContext use, disposal, nullability, dead code),
  `security` (OWASP, secrets, IDOR, JWT, CORS, proxy headers) and `architecture`
  (dependency direction, module leaks, cycles). Use for "audit this code",
  "security scan", "OWASP", "layer violations", "check the architecture",
  "async problems", "captive dependency", "dead code". Do NOT use for package
  updates (use migrate) or choosing an architecture (use architecture-advisor).
---

# /dotnet-audit

## What

Finds .NET defects that a green build does not show, and reports each one with
evidence and a specific fix. It reads code and changes nothing unless asked.

| Mode | Question | Read first |
|---|---|---|
| `code` | Will this misbehave under load, concurrency, cancellation or null input? | `references/code.md` |
| `security` | What can an attacker reach? | `references/security.md` |
| `architecture` | Does the code still follow the architecture it declares? | `references/architecture.md` |

With no mode named, pick the one the request describes. For a general "audit
this", run `code`, then say that the other two exist.

## When

- Before a release, or when taking over an unfamiliar .NET codebase
- After a change to auth, DI registration, background work or data access
- When something fails only under load, or only sometimes

## How

1. **Learn the repository's rules.** Read its CLAUDE.md, ADRs, `.editorconfig` and
   analyzer settings. A documented decision is not a finding.
2. **Set the scope.** Use the files, project or diff the user named. Otherwise take
   the whole solution, starting with entry points, data access and background work.
3. **Run the Roslyn tools the reference names.** They find candidates cheaply and
   accurately. If the server is unavailable, search the source and say so.
4. **Read the code behind every candidate.** Drop it unless you can name the input
   or timing that makes it fail. Tools report patterns, not bugs.
5. **Check what the tools cannot see**, using the reference's tables.
6. **Report by severity**, new findings before old ones.

| Severity | Meaning |
|---|---|
| Critical | Exploitable, loses or corrupts data, or takes the service down now |
| High | Fails under realistic load, concurrency or input |
| Medium | Wrong, but limited in effect or needing unusual conditions |
| Low | Works today and makes the next defect easier to write |

Each finding needs all four:

- `[Severity] file:line` and a one-line title
- **How it fails:** the input or timing, and what the user or operator sees
- **Fix:** the changed code in the repository's own style, not "consider improving"
- **Test:** the one that would fail before the fix

Close with what was not checked. Reading code cannot prove that it is correct.

Never run a repository-wide formatter, delete code or edit a public API as part of an
audit. Offer the fixes, and make them only when the user agrees.

## Example

```
User: /dotnet-audit code src/Orders

Claude: Scope: Orders (3 projects). Rules from CLAUDE.md: Clean Architecture,
  repositories stay.

  [High] OrderCache.cs:14  Singleton holds a scoped DbContext
    How it fails: every request shares one context, so concurrent requests throw
      "A second operation was started on this context instance".
    Fix: inject IServiceScopeFactory and create a scope per refresh.
    Test: two parallel GetAsync calls against the real database.

  [Medium] OrderReader.cs:31  Token not passed to ToListAsync
    How it fails: a cancelled request keeps its query and connection busy.
    Fix: .ToListAsync(ct)
    Test: cancel mid-query and expect OperationCanceledException.

  Not checked: security, architecture, behaviour under real load.
```

## Related

- `modern-csharp`, `dependency-injection`, `ef-core`: how to write the fixed version
- `resource-authorization`, `api-hardening`, `rate-limiting`: fixes for security findings
- `testing`: the test that proves a fix
- `/migrate packages`: outdated and vulnerable packages
