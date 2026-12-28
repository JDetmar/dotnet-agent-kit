# dotnet-agent-kit Quick Reference

A compact reference for all components: slash commands, skills, rules, hooks, and MCP tools.

---

## Slash Commands

Workflow skills at `skills/<name>/SKILL.md` — each registers its `/name` automatically (Claude Code merged slash commands into skills).

| Command | Description | Related skills |
|---------|-------------|----------------|
| `/dotnet-audit` | Finds defects that compile cleanly. Modes: `code`, `security`, `architecture` | dependency-injection, ef-core, resource-authorization, api-hardening |
| `/scaffold` | Feature scaffolding in the architecture it finds (templates inline) | modular-slices |
| `/migrate` | EF Core schema, .NET version, and NuGet migrations. `/migrate packages` reports outdated packages, CVEs, license traps | ef-core |
| `/dotnet-init` | Project setup (existing or greenfield): detects or scaffolds, then generates CLAUDE.md | architecture-advisor |
| `/doctor` | Checks the kit itself: .NET 10 SDK, `dotnet dnx`, bash for the hooks, the navigator, CLAUDE.md and rules, leftover old-name installs | -- |

You type `/dotnet-init`, `/doctor`, `/desktop-mvvm` and `/native-aot` yourself. Claude can also start the other three when a request matches.

---

## Skills (30 total)

5 are listed under Slash Commands above; the remaining 25 are knowledge skills:

### Knowledge skills (25)

| Category | Skills |
|----------|--------|
| Architecture | architecture-advisor (references: single-project VSA, Clean Architecture, DDD, solution structure), modular-slices |
| API | minimal-api (includes API versioning), openapi (includes Scalar), authentication, error-handling |
| API security | resource-authorization (IDOR, owner filters), api-hardening (HSTS, forwarded headers, CORS, limits), rate-limiting |
| Data | ef-core, configuration |
| Infrastructure | docker (includes SDK container publishing), ci-cd, aspire, dependency-injection |
| Observability | logging (includes Serilog), opentelemetry |
| Resilience & Performance | caching, resilience (includes typed HTTP clients) |
| Messaging | messaging |
| Language | modern-csharp |
| Console & Desktop | console-cli, desktop-mvvm (WPF and Avalonia), native-aot |
| Testing | testing |

For context discipline, parallel worktrees and subagent patterns, see `docs/claude-code-workflow.md`.

---

## Rules (8)

| Rule File | Scope | Key Enforcement |
|-----------|-------|----------------|
| `coding-style.md` | All C# files | .editorconfig and analyzers decide, modern C# in new files, null safety, async correctness, lifetimes, disposal |
| `architecture.md` | Solution structure | The repository's own architecture wins, modular slices for new apps only, dependency direction, executable boundaries |
| `security.md` | All code | Threat model first, no secrets, parameterized queries, owner-scoped access, reviewed crypto, no PII in logs |
| `testing.md` | Test projects | The repository's framework, real database engine, fakes before mocks, determinism, no skipping to get green |
| `performance.md` | All code | CancellationToken, TimeProvider, IHttpClientFactory, bounded work, safe bulk updates |
| `error-handling.md` | All code | One error contract, explicit expected failures, no swallowed exceptions, safe retries, idempotent value writes |
| `packages.md` | NuGet packages | Justify new dependencies, no versions from memory, exact pins, lock files |
| `workflow.md` | Working in the repository | The repository's own commands, Roslyn tools for symbols, expand/contract migrations, evidence before done |

All rules have `alwaysApply: true` -- they are enforced on every interaction. Together they are 227 lines. `.cursor/rules/dotnet-rules.md` is generated from them by `.github/scripts/generate_cursor_rules.py`.

---

## Hooks & Automation Scripts (8)

The format, restore and slop-guard scripts are Claude Code hooks (auto-run via `hooks/hooks.json`); the rest are git pre-commit hooks and workflow utilities (see `hooks/README.md`):

| Script | Kind | Behavior |
|-------------|-------|----------|
| `pre-bash-guard.sh` | Optional — PreToolUse (Bash), not wired in this fork | Guards against dangerous bash commands |
| `post-edit-format.sh` | Claude Code hook — PostToolUse (Edit/Write) | Runs `dotnet format` on modified files, or CSharpier when the repo uses it |
| `post-scaffold-restore.sh` | Claude Code hook — PostToolUse (Edit/Write) | Runs `dotnet restore` after .csproj changes and reports changed lock files |
| `post-edit-slop-guard.sh` | Claude Code hook — PostToolUse (Edit/Write/MultiEdit) | Blocks added `#pragma warning disable` without a reason, skipped tests, `Assert.True(true)`, empty catches, `NotImplementedException` stubs |
| `pre-commit-format.sh` | Git pre-commit (manual install) | Verifies formatting before commit |
| `pre-commit-antipattern.sh` | Git pre-commit (manual install) | Scans for antipatterns before commit |
| `pre-build-validate.sh` | Utility script | Validates project structure before build |
| `post-test-analyze.sh` | Utility script (pipe test output) | Analyzes test results for insights |

---

## MCP Tools (24)

| Tool | Category | Purpose |
|------|----------|---------|
| `find_symbol` | Navigation | Locate type/method/property definitions |
| `find_references` | Navigation | Find all usages of a symbol |
| `find_implementations` | Navigation | Types implementing an interface or base class |
| `find_callers` | Navigation | Methods calling a specific method |
| `find_overrides` | Navigation | Overrides of virtual/abstract methods |
| `find_dead_code` | Analysis | Unused types, methods, properties |
| `get_symbol_detail` | Inspection | Full signature, parameters, XML docs, by name, SymbolId or file position |
| `get_public_api` | Inspection | Public members without reading the file |
| `get_type_hierarchy` | Inspection | Inheritance chain and derived types |
| `get_project_graph` | Structure | Solution dependency tree |
| `get_dependency_graph` | Structure | Recursive call graph for a method |
| `get_diagnostics` | Quality | Compiler errors and analyzer warnings |
| `get_test_coverage_map` | Quality | Heuristic test coverage by naming |
| `detect_antipatterns` | Quality | .NET anti-patterns via Roslyn |
| `detect_circular_dependencies` | Quality | Cycles in project or type deps |
| `get_symbol_source` | Navigation | Bounded source of one member |
| `get_file_outline` | Navigation | File skeleton without bodies |
| `get_nuget_packages` | Dependencies | Package inventory, CPM-aware |
| `get_endpoint_map` | API | Routes + auth posture per endpoint |
| `get_di_registrations` | Quality | DI lifetimes, duplicates, captive deps |
| `resolve_stack_trace` | Diagnostics | Maps exception frames to file:line in your code |
| `analyze_change_impact` | Analysis | Callers, implementers and tests affected by a change |
| `preview_rename` | Analysis | What a semantic rename would change, without writing |
| `get_workspace_status` | Structure | What is loaded, warm-up progress, load problems |
