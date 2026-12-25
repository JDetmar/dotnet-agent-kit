# Architecture Conformance Reference

Loaded by `/dotnet-audit architecture`. Verifies that the code still matches the
architecture it claims to have. Architectures rot through small, reasonable
changes: a Domain project that gains an EF Core reference, a module that reaches
into a sibling's internals, an endpoint defined outside the host. This mode catches
the rot with project-graph and dependency analysis, not file-by-file reading.

Output: a violation report with severity, file:line evidence, and the concrete fix,
or a clean conformance pass. Choosing an architecture is `architecture-advisor`'s
job, not this mode's.

## Step 1: Establish the declared architecture

In order of authority: accepted ADRs, the project's CLAUDE.md, existing architecture
tests, or ask the user. Never infer silently, and never measure a repository against
the kit's own default; a wrong baseline produces a wrong report. A rule the repository
states wins over the table below. A modular-slices solution has `<Module>` and
`<Module>.Contracts` project pairs.

| Baseline | Rules checked |
|---|---|
| Modular slices | Modules meet only through `<Module>.Contracts`; contracts hold no package or framework references; module internals are `internal` (only the module class and feature request/response records are public); cross-module writes go through integration events and the outbox; one `IEndpoint` per feature in its feature folder; features do not reference sibling features' internals |
| Vertical Slice (single project) | Features do not reference sibling features; shared code only via explicitly shared folders/projects; endpoints discovered via `MapEndpoints()`, never inline in Program.cs |
| Clean Architecture | Domain references nothing; Application references Domain only; Infrastructure references Application; Api references Application (never Infrastructure types except DI wiring) |
| DDD + Clean | Clean rules, plus aggregates referenced only via roots and domain events for cross-aggregate effects |

## Step 2: Project-level dependency direction (cheapest, catches most)

```
get_project_graph()
```

Map every project reference against the baseline's allowed arrows. For modular
slices that means: a project reference from module A to module B's implementation
project is CRITICAL (only `B.Contracts` is allowed); a `.Contracts` project with any
`PackageReference` or `ProjectReference` beyond other contracts is HIGH; the host
may reference module implementations (it composes them), nothing else may. For
layered baselines, one wrong arrow (Domain to Infrastructure) is CRITICAL because it
makes every later violation possible.

## Step 3: Cycles

```
detect_circular_dependencies()
```

A project cycle is a violation in every baseline, and MSBuild already rejects it. Also run
`scope: "types"` with `projectFilter` on the projects that matter. A cycle between
namespaces, features or modules is a finding; report the full chain. One inside an
aggregate (parent and child navigations) is normal.

## Step 4: Namespace and visibility leaks (spot checks)

Project references can be clean while code still leaks. Probe the risky edges:

```
get_file_outline(filePath: <a Domain entity's file>), then read its usings
   -- Domain types pulling in EF Core, HttpClient, or Infrastructure namespaces?
find_references(symbolName: <a module-internal type>)
   -- referenced from outside its module?
get_symbol_detail(symbolName: <handler, validator, entity, DbContext>)
   -- accessibility: public when it should be internal?
detect_antipatterns()
   -- known structural smells as supporting evidence
```

Pick probes by baseline:
- **Modular slices:** each module's non-contract types (must be `internal`), each
  module's DbContext (must not be used by another module), and any `Contracts` type
  that carries behaviour or a framework type.
- **Clean:** 3-5 Domain entities and Application handlers.
- **VSA:** types inside two or three feature folders.

## Step 5: Presentation boundary

```
get_endpoint_map()
```

Endpoints live only in the host/Api layer (Clean) or in their owning feature folder
(modular slices, VSA). An endpoint in an Application or shared project is a boundary
violation. One in Program.cs is a violation only where the baseline keeps endpoints in
feature folders. Unmarked auth on any endpoint is a side-finding for `security` mode.

## Step 6: Do the architecture tests exist?

A boundary with no test will be crossed. For modular slices, check for the
architecture test project described in
`skills/modular-slices/references/architecture-tests.md` (every module has both
parts, modules use others only through contracts, contracts stay plain, internals
stay internal, plus a sanity test that modules were found). Missing tests are a
MEDIUM finding; propose them rather than adding them unasked.

## Step 7: Report

| Severity | Meaning |
|---|---|
| CRITICAL | Wrong-direction project reference, module referencing another module's implementation, cycle between projects or modules |
| HIGH | Namespace leak (Domain using EF types), public type that should be internal, framework reference in a Contracts project, endpoint outside its layer or feature |
| MEDIUM | Shared-kernel logic creep, aggregate bypassed, no architecture tests |
| INFO | Unmarked endpoint auth, antipattern hits worth a look |

Each finding: evidence (file:line), why it violates the baseline, and the fix (move
the code, invert with an interface, add or use a contracts project, raise an
integration event, make the type `internal`). Offer to fix CRITICAL items first.

## Example

```
User: /dotnet-audit architecture

Claude: Baseline from CLAUDE.md: modular slices (Orders, Billing, host).

  Project graph...
  CRITICAL  Billing.csproj references Orders.csproj (implementation).
            Fix: reference Orders.Contracts; read order data via an
            integration event or a contract interface.
  Cycles... none.
  Visibility probes...
  HIGH      Orders/Features/PlaceOrder/PlaceOrderHandler.cs:6 is public.
            Fix: make it internal (only request/response records are public).
  Endpoint map... 23 endpoints, all in feature folders. 2 unmarked auth
  (side-finding, run /dotnet-audit security).
  Architecture tests... none found. MEDIUM.

  Verdict: NOT conformant: 1 critical, 1 high. Fix the reference first;
  want me to do it now?
```
