# Support one generic agent installation per target repository

**Priority:** Medium

## Background

The installer currently requires selecting `copilot`, `claude`, or `codex`, then materializes the
instruction payload into that agent's own root. A repository therefore follows one agent at a time;
supporting another agent means removing the old root or risking a second, divergent instruction set.
The agent-specific root and guidelines filename are implementation details that have leaked into the
installation flow, while the actual instruction payload is already agent-agnostic.

## Affected Areas

| Area | Role | Impact |
|---|---|---|
| `utils/onboard/onboarding.sh` | Resolves the agent root, refuses other roots, installs the payload, and rewrites agent-layout tokens | Owns the current one-agent choice and must gain the generic installation strategy |
| `common/agent/**` and `<workflow>/agent/**` | Agent-agnostic installable payload | The source of truth can remain here, but the installed representation must become agent-neutral |
| `{{AGENT_ROOT}}` and `{{GUIDELINES_FILE}}` tokens | Tell installed skills where instructions live | Their meaning and resolution have to survive a layout that can serve multiple agents |
| Repository-root agent pointers | Register instructions with agents that read the repository root | Multiple agents may need pointers to one canonical instruction set |
| Workflow and root READMEs | Document installation, switching, and agent-root behavior | Must stop presenting agent-specific installation as the primary flow if it is replaced |

## Acceptance criteria

- [x] Decide whether installation remains agent-specific alongside a new generic option, or whether
  the generic layout becomes the only supported option.
- [x] Decide the canonical installed layout and the mechanism for making it visible to Copilot,
  Claude, and Codex. Evaluate `.agents/` as the canonical directory with agent-compatible symlinks
  or pointers, including compatibility, refresh, and failure-mode consequences.
- [x] A target repository receives one instruction payload that all supported agents can discover,
  without separately installing for each agent or maintaining parallel agent roots.
- [x] The installer detects an existing agent-specific installation, refuses automatic migration,
  and requires an explicit manual migration to the chosen generic layout without losing
  `project.md`, active repository tokens, or working memory.
- [x] Refresh and workflow-switch behavior remain explicit, backed up, and safe under the chosen
  layout, including treatment of stale agent roots, pointers, and symlinks.
- [x] Agent names are no longer required for normal installation unless the chosen design retains a
  compatibility or migration option.
- [x] Installation, switching, agent discovery, and migration behavior are documented in the
  workflow READMEs and the root README.

## Notes

- The solution should make agent switching unnecessary for normal repositories; if a generic
  installation can meet all supported agents' discovery requirements, removing the agent-specific
  options is preferred over maintaining both paths indefinitely.
- Existing repositories installed with Copilot, Claude, or Codex need a migration path; breaking their
  preserved onboarding data is out of scope.
- Implementation should not hardcode assumptions about future agent roots; the design should make
  adding another agent a documentation or compatibility concern wherever practical.
- These workflows are intended for professional development under either linux native or in linux
  dev containers. So symlinks should work. But make sure the solution really works for the case that
  a linux dev container is running on a Windows system with a mounted repository folder. 
