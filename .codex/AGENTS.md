# Codex Agent Configuration

This project uses [dotnet-agent-kit](https://github.com/codewithmukesh/dotnet-agent-kit) for .NET development intelligence.

## Skills

Skills live in `skills/<skill-name>/SKILL.md` and follow the Agent Skills open standard.

### .NET Domain Skills
api-hardening, architecture-advisor, aspire, authentication, caching, ci-cd, configuration, console-cli, dependency-injection, desktop-mvvm, docker, ef-core, error-handling, logging, messaging, minimal-api, modern-csharp, modular-slices, native-aot, openapi, opentelemetry, rate-limiting, resilience, resource-authorization, testing

### Workflow Skills (each registers a slash command and carries its methodology inline)
doctor, dotnet-audit, dotnet-init, migrate, scaffold

`/dotnet-audit` has `code`, `security` and `architecture` modes. `/migrate` has a `packages` mode.

## MCP Tools

The `cwm-roslyn-navigator` MCP server provides Roslyn-powered code intelligence:

| Tool | Purpose |
|------|---------|
| `find_symbol` | Locate where a type, method, or property is defined |
| `find_references` | Find all usages of a symbol across the solution |
| `find_implementations` | Find types implementing an interface or deriving from a base class |
| `find_callers` | Find all methods calling a specific method |
| `find_overrides` | Find overrides of virtual/abstract methods |
| `find_dead_code` | Identify unused types, methods, and properties |
| `get_symbol_detail` | Get full signature, parameters, return type, XML docs |
| `get_public_api` | Get public members of a type without reading the file |
| `get_type_hierarchy` | Get inheritance chain, interfaces, and derived types |
| `get_project_graph` | Get solution dependency tree with frameworks and references |
| `get_dependency_graph` | Get recursive call graph for a method |
| `get_diagnostics` | Get compiler and analyzer diagnostics (errors, warnings) |
| `get_test_coverage_map` | Heuristic test coverage by naming convention |
| `detect_antipatterns` | Find .NET anti-patterns via Roslyn analysis |
| `detect_circular_dependencies` | Find cycles in project or type dependencies |

Always prefer MCP tools over reading full source files to conserve context window.

## Rules

Always-applied coding conventions live in `.claude/rules/`:

- `coding-style.md` -- C# 14 style, naming, file organization
- `architecture.md` -- The repository's architecture first, defaults for new apps, dependency direction
- `security.md` -- Secrets, input validation, auth, transport security
- `testing.md` -- The repository's framework, real database engine, fakes before mocks
- `performance.md` -- CancellationToken, TimeProvider, caching, async
- `error-handling.md` -- One error contract, explicit failures, safe retries, exception boundaries
- `packages.md` -- Justified dependencies, exact versions, lock files, central package management
- `workflow.md` -- The repository's commands, Roslyn tools, expand/contract migrations, evidence before done
