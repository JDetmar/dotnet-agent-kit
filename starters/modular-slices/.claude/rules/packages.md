---
alwaysApply: true
description: >
  NuGet rules: justify new dependencies, never write versions from memory, match
  majors to the target framework, respect lock files and central management.
---

# Package Management Rules

- **Justify a new dependency before adding it: maintenance, transitive footprint, licence, security and exit cost.** Record the reason in the commit, PR or ADR (ES-015).
- **Never write a package version from memory.** Training data is old. Resolve versions with `dotnet package search <name> --exact-match`.
- **Match ASP.NET Core, EF Core and `Microsoft.Extensions.*` majors to the target framework, as an exact version (never a floating `10.*`).** On `net10.0`, pin the latest 10.x: plain `dotnet add package` now resolves 11.x, which needs `net11.0`. Everything else, including test SDK and Roslyn packages: latest stable that supports your TFM.
- **Where the repository has `packages.lock.json`, regenerate it with `dotnet restore` and commit it with the change.** CI restores in locked mode (ES-013).
- **Where the repository has `Directory.Packages.props`, put versions there and none in the `.csproj`.** Suggest it for new multi-project solutions.
- **Never downgrade a package or switch to a preview without a stated reason.**
- **Check licences before adding or upgrading:** MediatR v13+, AutoMapper v15+, MassTransit v9+ and FluentAssertions v8+ are commercial or dual-licensed.

```bash
# DO: net10.0 project, keep EF Core on 10.x with an exact version
dotnet package search Microsoft.EntityFrameworkCore --exact-match    # note the newest 10.0.x
dotnet add package Microsoft.EntityFrameworkCore --version <newest 10.0.x>

# DON'T
dotnet add package Microsoft.EntityFrameworkCore                     # on net10.0 this pulls 11.x
dotnet add package Microsoft.EntityFrameworkCore --version "10.0.*"  # floating, non-reproducible
```
