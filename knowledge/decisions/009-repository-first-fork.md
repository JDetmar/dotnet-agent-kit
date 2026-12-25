# ADR-009: Repository-First Fork

## Status

Proposed, awaiting the owner's approval. Limits [ADR-008](008-modular-slices-default.md) to new applications, in this fork only.

## Context

This fork is meant to be installed at user scope, so it is active in every repository its owner works in.
Many of those repositories are established: some use controllers, some have repositories over EF Core, some follow Clean Architecture with their own ADRs.

Upstream's full architecture rule says that an existing codebase keeps its own conventions.
The session hook does not carry that sentence.
`generate_session_context.py` copies only the bold lead of each rule bullet, so what reaches Claude is "No repository or unit-of-work over EF Core" with no exception.
That text contradicts what established repositories have decided, and relies on the model to notice.

The risk is preventive, not observed.
On 2026-12-23, upstream was run ten times on Sonnet across four eval scenarios: three on an established controller and repository codebase, with and without a written ADR, and one column rename.
It followed the codebase, and staged the rename safely, every time.
The fork and Claude without any plugin did too.

Some upstream guidance also conflicts with the engineering standard this fork follows (the ES clauses cited in the rules):

- The `migrate` skill added, backfilled and dropped a column in one migration, and used a schema downgrade as its recovery plan (ES-014).
- The first `resilience` sample retried payment POST requests (ES-044).
- The first `testing` sample used an in-memory database, against the kit's own rule (ES-006).

## Decision

The plugin carries what is true in every .NET repository. Each repository decides its own architecture and style.

1. The session context states that precedence first, and the rules are defaults. A conflict with a security, testing or migration rule is reported to the user, not silently resolved.
2. Rule exceptions go in the bold text, because that is the part the hook carries.
3. The rules follow the engineering standard and cite its clauses.
4. `ef-core`, `minimal-api`, `openapi`, `error-handling`, `testing` and `dotnet-audit` defer to an existing codebase.
5. A component belongs in the plugin only if it helps someone write or check .NET code. The owner decided on 2026-12-24 to remove what fails that test:
   - The skills `code-review`, `de-sloppify`, `spec`, `tdd`, `build-fix`, `instinct-system` and `wrap-up`, and the three agents. They describe general process, which Claude Code and each repository already have.
   - `verify`, except its security and architecture references. Those became the `dotnet-audit` skill, together with a new reference on async, lifetime, EF Core, null and disposal defects.
   - `desktop-mvvm` and `native-aot` are about .NET code, so they stay. Only the user can start them, so they cost no context until then.
6. The Bash guard is not wired up. Permission rules and auto mode already review shell commands, and a second parser adds false blocks. The script, its tests and ADR-007 stay for anyone who wants it.
7. `plugin.json` and `marketplace.json` have no `version`, so Claude Code identifies an install by its commit. The MCP server keeps upstream's exact NuGet version.

## Alternatives

- **Upstream as shipped.** Works for new projects, conflicts with established ones.
- **Upstream with the session hook off.** Upstream measured that skills then load in about 2 of 36 runs, so most of the value goes with it.
- **A new plugin.** It would copy most of these skills and lose the merge path to upstream fixes.

## Consequences

- Upstream changes arrive by merge and need review each time. Expect conflicts mainly in the rules and in the lines listed above. When upstream edits a removed file, keep it removed; check edits to `skills/verify/references/` for facts worth copying into `dotnet-audit`.
- Someone without their own review or planning workflow gets less from this fork than from upstream.
- `bump_version.py` does not work here, because the Claude manifests have no version. This fork does not publish the NuGet packages.
- Upstream's published eval scores do not describe this fork. Before the removals, in a single run per case on 2026-12-23, the fork passed all 8 routing cases and 14 of the 18 quality cases; the four it missed were compared with upstream at three runs each and the scores overlapped. That sample is too small to show a small regression.
- `existing-architecture` and `expand-contract` guard against regressions. They do not show an improvement, because upstream passes them as well.
- Revisit the fork if only a few skills remain in use, or if upstream adopts repository-first rules.

## Dependency justification (ES-015, ES-017)

| Dependency | Maintenance | Footprint | Licence | Security | Exit cost |
|---|---|---|---|---|---|
| Upstream kit | One maintainer, active | Markdown, shell and Python | MIT | Reviewed on each merge; installs pin a commit | Low: uninstall the plugin |
| `CWM.RoslynNavigator` 0.15.0 | Same maintainer | .NET tool with Roslyn and MSBuild packages, started by `dotnet dnx` | MIT | Read-only tools; exact version, not a hash; source is in this repository | Low: remove `.mcp.json` |

The server runs with the user's permissions in every session, .NET or not. It needs the .NET 10 SDK, and it cannot start in a repository whose `global.json` pins an older SDK.
