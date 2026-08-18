# Project Profile

The onboarding result for **this** repository — the one repo-specific file in the agent instruction
set. Everything else under `{{AGENT_ROOT}}/` is generic and is replaced when the instruction set is
re-installed; this file is preserved.

Owned by the `onboarding` skill. Read it before the first task of a session.

<!-- ONBOARD:purpose
Replace this block with two or three sentences: what this repository is, what it deploys, and who
uses it. Enough context that an agent starting cold knows what domain it is working in.
-->

## Vision / Idea

<!-- ONBOARD:vision
Replace this block with two or three sentences summarizing the vision for this project, exactly as the
developer stated it during onboarding. This is a rough sketch on purpose; the `vision-refine` skill is
what works it out in full.
-->

The worked-out vision lives in the vision document named below. Until `vision-refine` has produced it,
the sketch above is all there is — say so rather than inventing detail.

## Conventions

| Setting | Value |
|---|---|
| Documentation root | <!-- ONBOARD:doc-root --> |
| Vision document | <!-- ONBOARD:vision-doc --> |
| Trunk branch | <!-- ONBOARD:trunk-branch --> |
| Scratch directory | <!-- ONBOARD:scratch-dir --> |

The scratch directory holds throwaway output (drafts, generated reports, scratch notes) and must be
git-ignored. Never write throwaway files anywhere else in the repository.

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
