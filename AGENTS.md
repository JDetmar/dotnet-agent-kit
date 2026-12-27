# Skill Routing

> How to route .NET work to the kit's skills.

The kit has 30 skills and no agents. It covers what good .NET code looks like. How to plan, review, run a TDD loop or hand over a session is left to your agent and your repository (see [ADR-009](knowledge/decisions/009-repository-first-fork.md)).

## Routing Table

When more than one row matches, the first match wins.

| User Intent Pattern | Skill | Notes |
|---|---|---|
| "audit this code", "async problems", "captive dependency", "dead code", "fails under load" | `/dotnet-audit code` | Reports first, changes nothing until agreed |
| "security scan", "OWASP", "hardcoded secrets", "auth review" | `/dotnet-audit security` | |
| "check architecture", "layer violations", "module leaks" | `/dotnet-audit architecture` | |
| "IDOR", "users see each other's data", "owner check", "tenant isolation" | `resource-authorization` | Owner predicate in the query, 404 not 403 |
| "behind nginx", "forwarded headers", "HSTS", "CORS", "harden for production", "upload limit" | `api-hardening` | |
| "rate limiting", "throttling", "429", "brute force on login" | `rate-limiting` | |
| "slow endpoint", "hot path", "caching" | `caching` | Add `ef-core` for query problems |
| "set up project", "folder structure", "architecture", "add module", "bounded context" | `architecture-advisor` | An existing codebase keeps its own; `modular-slices` is the default for new ones |
| "scaffold feature", "add endpoint", "generate feature" | `/scaffold` | Follows the architecture it finds |
| "create endpoint", "API route", "versioning" | `minimal-api` | Add `openapi` for docs and Scalar |
| "database", "query", "DbContext", "EF" | `ef-core` | `/migrate` for schema changes |
| "write tests", "test strategy", "coverage", "Testcontainers", "TDD" | `testing` | |
| "Docker", "container", "CI/CD", "pipeline", "deploy" | `docker`, `ci-cd` | |
| "Aspire", "orchestration", "service discovery" | `aspire` | |
| "console app", "CLI", "System.CommandLine", "dotnet tool", "exit code" | `console-cli` | |
| "outdated packages", "upgrade nuget", ".NET upgrade", "rename column" | `/migrate` | |
| "desktop", "WPF", "WinForms", "Avalonia", "MAUI", "MVVM", "XAML" | `/desktop-mvvm` | Typed by the user |
| "Native AOT", "trimming", "single-file", "trim warning" | `/native-aot` | Typed by the user |
| "init project", "generate CLAUDE.md" | `/dotnet-init` | Typed by the user |

## Loading Order

1. `modern-csharp` for any C# work
2. The skill named by the routing table
3. Skills for the other technologies in the files being touched

When reviewing code, load the skills for what it uses, such as `ef-core` for queries and `authentication` for auth changes.

## MCP Tool Preferences

**Prefer Roslyn MCP tools over file scanning.** They are more accurate and use fewer tokens.

| Task | Use MCP Tool | Instead Of |
|------|-------------|-----------|
| Find where a type is defined | `find_symbol` | Grep/Glob across all .cs files |
| Find all usages of a type | `find_references` | Grep for the type name |
| Find implementations of an interface | `find_implementations` | Searching for `: IInterface` |
| Understand inheritance | `get_type_hierarchy` | Reading multiple files |
| Understand project dependencies | `get_project_graph` | Parsing .csproj files manually |
| Review a type's API surface | `get_public_api` | Reading the full source file |
| Check for compilation errors | `get_diagnostics` | Running `dotnet build` and parsing output |
| Find unused code for cleanup | `find_dead_code` | Manual inspection of all files |
| Check for circular dependencies | `detect_circular_dependencies` | Manually tracing project references |
| Understand method call chains | `get_dependency_graph` | Reading multiple files and tracing calls |
| Check which types have tests | `get_test_coverage_map` | Manually searching for test files |
| Scan for .NET anti-patterns | `detect_antipatterns` | Manual code review across files |
| Find all callers of a method | `find_callers` | Grep for the method name |
| Find overrides of a virtual/abstract method | `find_overrides` | Searching for the `override` keyword |
| Get full signature, params, and XML docs (by name, SymbolId, or file position) | `get_symbol_detail` | Reading the entire source file |
| Read ONE method/member body | `get_symbol_source` | Reading the whole file for one method |
| See what's in a file before reading it | `get_file_outline` | Reading the file top to bottom |
| Audit NuGet packages and versions | `get_nuget_packages` | Parsing csproj/props files manually |
| Map routes and endpoint auth posture | `get_endpoint_map` | Grepping Map*/controller attributes |
| Audit DI lifetimes, duplicates, captive deps | `get_di_registrations` | Reading Program.cs and extension methods |

## When Routes Conflict

1. **The repository wins.** Its CLAUDE.md, ADRs and existing patterns beat any skill's sample.
2. **Specific beats general.** "How do I optimize this EF query?" goes to `ef-core`, not to an audit.
3. **Security is always surfaced.** Even when another route is primary, report a security issue you see.
