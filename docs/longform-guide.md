# dotnet-agent-kit Deep Dive Guide

A comprehensive guide covering setup, workflows, optimization, and troubleshooting for dotnet-agent-kit.

---

## Getting Started

### Prerequisites

- .NET 10 SDK
- Claude Code CLI (`npm install -g @anthropic-ai/claude-code` or equivalent)
- Docker (for Testcontainers in integration tests)
- Node.js (for MCP servers that use `npx`)

### Installation

1. **Install the Roslyn MCP server:**
```bash
dotnet tool install -g CWM.RoslynNavigator
```

2. **Add dotnet-agent-kit as a Claude Code plugin** (inside a Claude Code session):
```
/plugin marketplace add JDetmar/dotnet-agent-kit
/plugin install dotnet-agent-kit
```
For local development/testing, load directly from disk instead: `claude --plugin-dir /path/to/dotnet-agent-kit`

3. **Configure MCP servers:**
Copy or merge `mcp-configs/mcp-servers.json` into your project's `.mcp.json`:
```bash
cp /path/to/dotnet-agent-kit/mcp-configs/mcp-servers.json .mcp.json
```
Update `${workspaceFolder}` to your project root path.

4. **Drop in a template CLAUDE.md (optional):**
Choose a template from `templates/` that matches your architecture and copy its `CLAUDE.md` into your project root.

### First Session

Start Claude Code in your project directory. The plugin loads automatically. Try these commands to explore:

```
/dotnet-audit code          # Find defects a green build does not show
/dotnet-audit architecture  # Check the code against its declared architecture
/migrate packages           # Outdated and vulnerable packages
```

The system will detect your architecture, load appropriate skills, and route queries to the right skill.

---

## Token Optimization Strategies

Context window budget is finite. These strategies maximize what fits.

### MCP-First Approach

Always use Roslyn MCP tools before reading source files:

| Instead Of | Use |
|-----------|-----|
| Reading a 500-line file to find one method | `find_symbol` (returns file + line number) |
| Grepping for all usages of a type | `find_references` (structured results) |
| Reading multiple files to trace inheritance | `get_type_hierarchy` (complete chain) |
| Running `dotnet build` and parsing output | `get_diagnostics` (structured errors/warnings) |
| Manually inspecting all files for dead code | `find_dead_code` (zero-reference analysis) |

This approach typically reduces token consumption by 60-80% compared to file-reading approaches.

### Skill Loading

Skills are loaded on-demand, not all at once. The routing table in AGENTS.md maps a request to a skill:

- **Small queries** (single fix or pattern): 1-2 skills loaded
- **Medium queries** (feature implementation): 3-4 skills loaded
- **Large queries** (architecture review): All relevant skills for the domain

`docs/claude-code-workflow.md` ("Treat context as a budget") provides advanced strategies for managing token budget during long sessions.

### Subagent Delegation

Use subagents to keep the main context window clean:

- **Research tasks**: Spawn a subagent to explore a codebase area while you work on another
- **Parallel analysis**: Multiple subagents can investigate different aspects simultaneously
- **One task per subagent**: Focused subagents produce better results than multi-task ones
- **Model selection matters**: Use Sonnet for routine subagent work, Opus for complex analysis

---

## Auditing Existing Code

`/dotnet-audit` looks for defects that compile cleanly. It reports them and changes nothing until you agree.

| Mode | Looks for | Tools used |
|---|---|---|
| `code` | Async mistakes, captive dependencies, unsafe `DbContext` use, disposal, nullability, dead code | `detect_antipatterns`, `get_di_registrations`, `find_dead_code`, `get_diagnostics` |
| `security` | Vulnerable packages, secrets, injection, access to other users' data, token validation, CORS, proxy headers, rate limits | `get_endpoint_map`, source scan |
| `architecture` | Wrong-direction references, module leaks, cycles, missing architecture tests | `get_project_graph`, `detect_circular_dependencies` |

---

## Troubleshooting

### MCP Server Not Connecting

**Symptom:** MCP tools return errors or are not available.

**Fixes:**
1. Verify the tool is installed: `cwm-roslyn-navigator --version`
2. Check that a `.sln` or `.slnx` file exists (the server discovers it via BFS up to 3 levels)
3. Verify `.mcp.json` has the correct server configuration
4. Check that `${workspaceFolder}` is replaced with the actual path
5. The server needs time to load on first use -- it returns "loading" status during initialization

### Hooks Not Running

**Symptom:** Format or antipattern hooks do not trigger.

**Fixes:**
1. Verify `hooks/hooks.json` is present and well-formed
2. Check that the plugin is loaded (`claude plugins list`)
3. Ensure hook scripts are executable (`chmod +x hooks/*.sh`)
4. Review hook matcher patterns -- `Edit|Write` matches those tool names

### High Token Consumption

**Symptom:** Context window fills up quickly, responses get truncated.

**Fixes:**
1. Use MCP tools instead of reading files (see Token Optimization above)
2. Load fewer skills -- only what the current task needs
3. Use subagents for research tasks to keep main context clean
4. Read `docs/claude-code-workflow.md` ("Treat context as a budget") for advanced strategies
5. Consider splitting large tasks into smaller, focused sessions

### Tests Failing with Testcontainers

**Symptom:** Integration tests fail with Docker-related errors.

**Fixes:**
1. Verify Docker is running: `docker info`
2. Check Docker has enough resources allocated (memory, disk)
3. Ensure the Testcontainers NuGet package version matches your test framework
4. On CI, use Docker-in-Docker or a dedicated Docker host
5. Check for port conflicts if tests run in parallel

---

## Creating Custom Skills

Skills follow the Agent Skills open standard. To create a new skill:

### 1. Create the Directory

```bash
mkdir -p skills/my-skill
```

### 2. Write SKILL.md

Every skill needs frontmatter and four required sections:

```markdown
---
name: my-skill
description: >
  What this skill does and when Claude should load it.
  Include trigger keywords and specific scenarios.
---

# My Skill

## Core Principles

1. **First principle** -- Rationale for why this matters.
2. **Second principle** -- Another opinionated default with explanation.
3. **Third principle** -- Keep to 3-5 principles.

## Patterns

### Pattern Name

[Working C# code example]

Brief explanation of why this is the recommended approach.

## Anti-patterns

### Anti-pattern Name

```csharp
// BAD
[code to avoid]

// GOOD
[correct approach]
```

Explanation of why the bad pattern is harmful.

## Decision Guide

| Scenario | Recommendation |
|----------|---------------|
| When X | Do Y |
| When A | Do B |
```

### 3. Quality Checklist

- [ ] Maximum 400 lines -- every line earns its place
- [ ] Every recommendation has a "why"
- [ ] Code examples use modern C# 14 (primary constructors, collection expressions, records)
- [ ] BAD/GOOD comparisons in anti-patterns section
- [ ] Frontmatter has `name` (kebab-case, matches directory) and `description`

### 4. Register It

Add the skill to `CATEGORIES` in `.github/scripts/generate_router_snippet.py`, regenerate the snippet and session context, and add a routing row to `AGENTS.md`.

### 5. Test the Skill

Load the skill in a Claude Code session and verify it activates on the trigger keywords defined in the description. Test that code examples compile conceptually and that anti-pattern comparisons are clear.
