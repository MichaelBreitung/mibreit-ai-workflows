# Consolidate onboarding.sh into a shared utility under /utils

**Priority:** Medium

## Problem

Each workflow (`architecture-driven-design/onboarding.sh`, `idea-driven-design/onboarding.sh`) carries
its own near-complete copy of the installer: payload assembly, agent-layout resolution,
workflow-identity/switch detection, dirty-root warnings, backup-and-write, token substitution, and the
final verification. The scripts are meant to stay in lockstep (see
[.github/copilot-instructions.md](../../.github/copilot-instructions.md)'s *Refresh vs switch*
section), but nothing enforces that — in a previous session we had to port the switch-detection logic from
`idea-driven-design/onboarding.sh` into `architecture-driven-design/onboarding.sh` by hand, and the two
had already drifted once (the `--force`-and-die pattern vs. warn-only). Every future behavior change to
shared installer logic requires manually editing N near-identical scripts and manually re-verifying
they agree.

## Proposed Solution

Introduce a single shared installer, `utils/onboarding.sh`, replacing every per-workflow copy with one
implementation:

- Keep bash (per instruction), but split the current monolithic script into modular pieces — e.g. a
  library of functions (`utils/onboard/lib/*.sh`: payload assembly, agent-layout, workflow-identity/
  switch, install, token-refresh) sourced by `utils/onboarding.sh`, the one generic entry point.
- The entry point takes the workflow directory (or name) and target repo as arguments, so it works for
  any current or future workflow without workflow-specific code living outside that workflow's own
  `agent/` payload.
- Each workflow's own `onboarding.sh` is deleted, not kept as a thin wrapper — `utils/onboarding.sh` is
  the only installer entry point going forward, for every workflow.
- Preserve all currently-documented behavior: the two-pass onboarding split (`onboarding.sh` for agent
  layout, the `onboarding` skill + `resolve-tokens.sh` for repo-specific tokens), refresh-vs-switch
  semantics, ticket-system profile pruning, and the "no `--force`, warn-only" dirty-check convention.

## Acceptance Criteria

- [ ] A single, modular bash implementation under `/utils` drives onboarding for every workflow — no
  workflow-specific installer logic duplicated outside its own `agent/` payload.
- [ ] New CLI usage is documented in the root `README.md`. The workflow's own `READMEs`should only reference it and not duplicate the instructions
- [ ] Refresh and switch behavior (including the second-agent-root refusal and warn-only dirty check)
  is implemented once and covers both existing workflows identically.
- [ ] Adding a new workflow needs no new installer code — only its `agent/**` payload and
  `workflow.json`.
- [ ] `.github/copilot-instructions.md`'s *Structure of a workflow* and *Refresh vs switch* sections
  are updated to describe `utils/onboarding.sh` as the single installer entry point, replacing the
  per-workflow `onboarding.sh` that *Structure of a workflow* currently documents.
- [ ] Both `architecture-driven-design/onboarding.sh` and `idea-driven-design/onboarding.sh` are
  deleted — no per-workflow installer script remains anywhere in the repository.

## Notes

- Bash only, no rewrite into another language, per current direction.
- Modularity is the main goal — split into sourceable function libraries rather than one long script —
  but the CLI surface (flags, prompts, messages) should stay backward-compatible where reasonable so
  existing onboarding instructions in READMEs don't all need rewriting.