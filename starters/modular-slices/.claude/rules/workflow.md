---
alwaysApply: true
description: >
  How to work in a .NET repo with this kit: the repository's own commands,
  Roslyn tools for symbol questions, evidence before done, expand/contract
  migrations, no bypassed hooks.
---

# Workflow Rules

- **Use the repository's own build, test, format and migration commands.** Look in CLAUDE.md, the Makefile and scripts before falling back to plain `dotnet` commands (ES-052).
- **Use the cwm-roslyn-navigator MCP tools for symbol questions.** `find_symbol`, `find_references` and `get_project_graph` cost a fraction of reading files. Check the graph before adding a project reference.
- **Load the matching skill before writing .NET code; where its samples assume another architecture, keep its API knowledge and the repository's structure.**
- **Schema changes are expand/contract and forward-only: never drop or rename a column in the deploy that stops using it.** See the `migrate` skill (ES-014).
- **Never call work done without evidence: the repository's build and tests, run and green.** If a check could not run, say so (ES-037).
- **Keep each commit to one logical change with its tests, in the repository's commit format.**
- **Never bypass hooks (`--no-verify`), force-push a shared branch or discard uncommitted work without asking.** Fix what the hook reports.
- **Accept the formatter's changes to the lines you edited.**
