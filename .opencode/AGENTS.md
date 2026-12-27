# OpenCode Configuration

This project uses [dotnet-agent-kit](https://github.com/codewithmukesh/dotnet-agent-kit) for .NET development intelligence.

OpenCode reads the root `AGENTS.md` natively. This file is loaded via the `instructions` array in `opencode.json` and surfaces the kit's agents, skills, MCP tools, and rules so OpenCode can route work the same way Claude Code does.

## MCP Server

The `cwm-roslyn-navigator` MCP server is registered in `opencode.json` under the `mcp` key. It provides Roslyn-powered, read-only code intelligence:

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

> Install the server first so the `cwm-roslyn-navigator` command resolves on PATH — see the [main README](https://github.com/codewithmukesh/dotnet-agent-kit#installation).

## Skills

Skills live in `skills/<skill-name>/SKILL.md` and follow the Agent Skills open standard. Reference them by path when you need the opinionated pattern for a topic.

### .NET Domain Skills
api-hardening, architecture-advisor, aspire, authentication, caching, ci-cd, configuration, console-cli, dependency-injection, desktop-mvvm, docker, ef-core, error-handling, logging, messaging, minimal-api, modern-csharp, modular-slices, native-aot, openapi, opentelemetry, rate-limiting, resilience, resource-authorization, testing

### Workflow Skills (each registers a slash command and carries its methodology inline)
doctor, dotnet-audit, dotnet-init, migrate, scaffold

`/dotnet-audit` has `code`, `security` and `architecture` modes. `/migrate` has a `packages` mode.

> Workflow skills map naturally onto OpenCode [custom commands](https://opencode.ai/docs/commands/) (`.opencode/commands/<name>.md`). Create thin command wrappers that point at the matching skill's methodology when you want `/dotnet-audit`, `/scaffold`, etc.

## Rules

Always-applied coding conventions are consolidated for OpenCode in `.cursor/rules/dotnet-rules.md` (loaded via `opencode.json`). The canonical per-topic source lives in `.claude/rules/`:

- `coding-style.md` — C# 14 style, naming, file organization
- `architecture.md` — The repository's architecture first, defaults for new apps, dependency direction
- `security.md` — Secrets, input validation, auth, transport security
- `testing.md` — The repository's framework, real database engine, fakes before mocks
- `performance.md` — CancellationToken, TimeProvider, caching, async
- `error-handling.md` — One error contract, explicit failures, safe retries, exception boundaries
- `packages.md` — Justified dependencies, exact versions, lock files, central package management
- `workflow.md` — The repository's commands, Roslyn tools, expand/contract migrations, evidence before done
