---
name: migrate
description: >
  Safe expand/contract workflow for EF Core schema migrations, plus .NET
  version upgrades and NuGet packages (`/migrate packages`: outdated, CVEs,
  licence traps like MediatR v13+). Use for "add migration", "update database",
  "schema change", ".NET upgrade", "outdated packages", "nuget audit". Do NOT
  use for entity or query design (use ef-core) or a full security scan (use
  /dotnet-audit security).
---

# /migrate

## What

The single migration workflow for three change types, with EF Core schema
migrations as the primary flow:

1. **EF Core schema** — review pending model changes, generate a descriptively
   named migration, review the SQL for data loss and locking risks, and ship
   destructive steps in a later deploy (expand/contract, forward-only).
2. **.NET version upgrade** — phased TFM/SDK/package upgrade with verification
   at each phase.
3. **NuGet packages** (`/migrate packages`) — outdated, vulnerable, and
   commercial-licence audit, then incremental one-package-at-a-time updates so
   breakage is always attributable.

Shared principles: the repository's own migration rules win, verify before
applying, plan recovery first, test every step, one logical change per migration.

## When

- After modifying entity classes, DbContext configuration, or relationships
- "add migration", "update database", "create migration", "new table", "rename column"
- When generating SQL scripts for DBA review
- "upgrade to .NET 10", "version upgrade", ".NET upgrade"
- "outdated packages", "package audit", "update packages", "dependency update", "CVE", vulnerable package or Dependabot alerts, licence concerns

## How

First, classify the request: schema change → Flow A; framework upgrade → Flow B;
package update or audit → Flow C (`/migrate packages`). Then follow that flow end to end.

### Flow A: EF Core Schema Migration (primary)

**Step 1: Assess current state**

```bash
dotnet ef migrations list --project <InfraProject> --startup-project <ApiProject>
```

Check for pending migrations and uncaptured model changes.

**Step 2: Review model changes**

Use MCP tools instead of reading whole files:

```
find_symbol(name: entity or DbSet)        -- locate the changed entity
get_type_hierarchy(typeName: entity)      -- check TPH/TPT/TPC inheritance changes
find_references(symbolName: property)     -- assess downstream query impact
```

Confirm the change is one logical unit. If not, split into multiple migrations —
mixed migrations can only succeed or fail together.

**Step 3: Generate migration**

Name describes the change, not the entity: `Add|Remove|Rename|Modify` + `WhatChanged`.

```bash
# GOOD
dotnet ef migrations add AddOrderShippingAddress --project <Infra> --startup-project <Api>
# BAD — names the entity, not the change
dotnet ef migrations add Order
```

**Step 4: Review generated SQL**

`database update` has no dry-run flag — preview by generating an idempotent
script and reading it:

```bash
dotnet ef migrations script --idempotent --project <Infra> --startup-project <Api>
```

Flag and report:
- **DROP COLUMN / DROP TABLE** — confirm data loss is intentional
- **ALTER COLUMN** type changes — check precision loss or truncation
- **ALTER on large tables** — warn about lock duration
- **New non-nullable columns** — need defaults for existing rows

Old and new code run side by side during a deploy, so never rename or retype in
place. Split it across deploys (expand/contract); a plain removal starts at step 4:

1. **Expand** — add the new nullable column; the app writes both, reads the old one.
2. **Backfill** — once every older instance is gone, copy existing rows in batches.
3. **Switch** — next deploy: read the new column, still write both. Make the new one
   `NOT NULL` once no row is null, and give it the old one's unique index, check
   constraints and foreign key.
4. **Stop using** — next deploy: unmap the old property. EF scaffolds a `DropColumn`:
   replace it with an `AlterColumn` that gives the old column a default, so inserts
   that omit it succeed and older instances never read a null. In the same migration,
   drop the old column's unique index, check constraints and foreign key, or that
   repeated default breaks them. EF scaffolds the drop of an index it maps; remove a
   check constraint from the model yourself.
5. **Contract** — a later deploy, once no running version maps it: drop the column.

```csharp
protected override void Up(MigrationBuilder migrationBuilder)
{
    // Deploy 1, expand only. No DropColumn or RenameColumn here.
    migrationBuilder.AddColumn<string>("ContactEmail", "Customers", nullable: true);
}
```

**Step 5: Apply locally and verify** (production uses the reviewed script)

```bash
dotnet ef database update --project <Infra> --startup-project <Api>
dotnet build && dotnet test   # integration tests catch schema mismatches
```

**Step 6: Document recovery**

Production rolls forward: ship a corrective migration. Because each step is
backward compatible, the previous app version still runs on the new schema.
Reverting to an older migration is for a local database only. Never modify a
migration that is already applied — create a new one.

### Flow B: .NET Version Upgrade

.NET 8 and .NET 9 reached end of support on 2026-11-10, so upgrade them to
.NET 10 (LTS, supported to 2028-11-14). Default target is `net10.0`; move to
`net11.0` (STS, GA 2026-11-10) only for C# 15 unions or runtime async. For
10 to 11, read `knowledge/breaking-changes.md` and the official .NET 11
breaking-changes list first.

1. **Assess** — `get_project_graph` to list all TFMs; flag mixed versions.
2. **Pre-flight** — all tests green, no pending EF migrations, dependencies
   checked for target-version compatibility, dedicated branch created
   (branch IS the rollback plan).
3. **Update `global.json`** — SDK version with `"rollForward": "latestMinor"`.
4. **Update TFMs** — `<TargetFramework>net10.0</TargetFramework>` and
   `<LangVersion>14</LangVersion>` in `.csproj` or `Directory.Build.props`.
5. **Update packages** — `dotnet outdated --upgrade Major --include Microsoft.*`
   (only after the TFM is changed), then build and fix.
6. **Adopt new features** — per `knowledge/dotnet-whats-new.md`: `TimeProvider`,
   `HybridCache`, primary constructors, collection expressions.
7. **Verify** — `dotnet build`, `dotnet test`, `dotnet format --verify-no-changes`.

### Flow C: Packages (`/migrate packages`)

Read `references/packages.md` and follow it: inventory with `get_nuget_packages`,
check outdated and vulnerable, screen for commercial-licence traps, then report in
priority order (VULNERABLE, LICENSE, TFM-BLOCKED, MAJOR, MINOR/PATCH).

Two rules apply every time:
- **Do not blindly update.** On a `net10.0` project, `Microsoft.*`, `System.*`, and
  EF Core packages stay on 10.x. `dotnet add package` with no version can now pull
  `11.0.0`, which needs `net11.0`.
- **Licence traps:** MediatR v13+, AutoMapper v15+, MassTransit v9, and
  FluentAssertions v8+ are commercial. Pin below the boundary or migrate.

Update one package at a time with `dotnet build && dotnet test` between each;
rollback is a git revert of the bump.

### MCP Tools Used

- `find_symbol` / `find_references` — locate entities, assess schema-change impact
- `get_type_hierarchy` — entity inheritance for TPH/TPT/TPC
- `get_project_graph` — TFM audit before version upgrades
- `get_diagnostics` — catch warnings after migration generation or upgrades
- `get_nuget_packages` — package inventory for `/migrate packages`

## Example

```
User: /migrate

Claude: Checking migration state...
  Last applied: 20250710_AddOrderTable
  Model changes detected: new ShippingAddress property on Order entity.

  Creating migration: AddOrderShippingAddress
  Reviewing SQL (dotnet ef migrations script --idempotent)...
  - ALTER TABLE "Orders" ADD "ShippingStreet" text NULL
  - ALTER TABLE "Orders" ADD "ShippingCity" text NULL
  No data loss. No locking risk. Safe to apply.

  Applying migration... Done. Build: green. Tests: 34/34 passed.

  Recovery: additive change, so the previous app version keeps working. Roll forward.
```

## Related

- `ef-core` — entity configuration, query patterns, migration internals
- `/dotnet-audit code` — finds bulk updates that bypass `SaveChanges`, and half-finished writes
- `knowledge/package-recommendations.md` — vetted packages and licensing detail
