# Project Profile

The onboarding result for **this** repository — the one repo-specific file in the agent instruction
set. Everything else under `{{AGENT_ROOT}}/` is generic and is replaced when the instruction set is
re-installed; this file is preserved.

Owned by the `onboarding` skill. Read it before the first task of a session.

<!-- ONBOARD:purpose
Replace this block with two or three sentences: what this repository is, what it deploys, and who
uses it. Enough context that an agent starting cold knows what domain it is working in.
-->

## Documentation Map

The architecture documentation is the single source of truth. Each file has one scope; content is
never duplicated across files.

<!-- ONBOARD:doc-map
Replace this block with a `| File | Scope |` table of the architecture documents. Keep each scope
concrete enough that an agent can pick the right file without opening all of them.
If the repository has no architecture documentation yet, run `architecture-create` first — it
records the map here itself.
-->

## Conventions

| Setting | Value |
|---|---|
| Documentation root | <!-- ONBOARD:doc-root --> |
| Trunk branch | <!-- ONBOARD:trunk-branch --> |
| Scratch directory | <!-- ONBOARD:scratch-dir --> |

The scratch directory holds throwaway output (drafts, generated reports, scratch notes) and must be
git-ignored. Never write throwaway files anywhere else in the repository.

## Ticket System

| Setting | Value |
|---|---|
| System | <!-- ONBOARD:ticket-system --> |
| Profile | <!-- ONBOARD:ticket-profile --> |

The profile is the file under `{{AGENT_ROOT}}/ticket-systems/` that defines the id format and how
tickets are fetched and created. Exactly one profile is active. Skills read only its five sections,
so swapping the backend means changing the line above — no skill is touched.

## Commands

<!-- ONBOARD:commands
Replace this block with the commands an agent may need: build, test, lint, run. Prefer the commands
CI actually runs. Mark any command that is slow, destructive, or must not be run unattended.
-->

## Diagram Style

The shared Mermaid style contract is `{{AGENT_ROOT}}/rules/mermaid-diagrams.md`, including the
default palette.

<!-- ONBOARD:diagram-style
Only fill this in if this repository's diagrams deviate from the default palette in
`{{AGENT_ROOT}}/rules/mermaid-diagrams.md` — then record the role names and colors used here, and
note that they override the default. If the diagrams follow the default, delete this whole section.
-->

## Repository-Specific Skills

<!-- ONBOARD:local-skills
Skills under `{{AGENT_ROOT}}/skills/` that are not part of the shared set because they rely on
conventions or tooling specific to this repository. One line each: name and what it is for.
Delete this whole section if there are none.
-->

## Repository-Specific Coding Rules

<!-- ONBOARD:coding-rules
Coding rules that apply on top of the generic ones in the guidelines file. Where a rule here
conflicts with a generic one, the rule here wins.
Delete this whole section if there are none.
-->
