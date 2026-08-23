# Agent Instruction Set

A portable, agent-agnostic instruction set that puts a repository on an architecture-driven
development loop: the architecture documentation is the single source of truth, every change comes
from a ticket, and the docs are reconciled before a branch merges.

Everything here is generic. The only repo-specific file is `agent/project.md`, which is filled in
during onboarding.

## The loop

| Skill | Step |
|---|---|
| `onboarding` | make the instruction set repo-specific; capture the idea as a rough sketch |
| `architecture-create` | create the initial architecture documentation based on the project's vision |
| `ticket-draft` | draft the ticket based on the current slice and project vision |
| `ticket-solve` | implement the ticket, update the architecture documentation as needed |
| `architecture-update` | update the architecture documentation based on the latest ticket implementations |
| `final-review` | review the final architecture documentation and ensure it aligns with the project's vision |

### Shared Skills (from common)

| Skill | What it is |
|---|---|
| `skill-authoring/` | authoring a repository-specific skill in a target repo |
| `kiss-text/` | trimming a chatty skill, README, or other doc down to what its audience needs |

## Layout

```
README.md        this file
agent/           this workflow's own payload
├── project.md         repo-specific answers (the onboarding result)
├── workflow.json      names this workflow, so the installer can tell a refresh from a switch
├── resolve-tokens.sh  deterministically substitutes the repo-specific tokens (needs jq)
├── guidelines/        the main agent instructions
├── context/           working memory for the feature in flight
├── ticket-systems/    one profile per ticket backend — exactly one survives onboarding
└── skills/            the conventions for each step of the loop
```

One more file lives alongside these once a repository is onboarded — `token-mapping.json` — but it
does not ship in the payload: the `onboarding` skill creates it once, per repository, and
`resolve-tokens.sh` reads it on every later refresh.

## Rules and ticket systems

`rules/` arrives from `../common/agent/`, `ticket-systems/` from this workflow. Side by side in the
installed agent root they look alike and behave oppositely, so the distinction matters:

| Folder | Comes from | Semantics | Onboarding |
|---|---|---|---|
| `ticket-systems/` | this workflow | mutually exclusive profiles — exactly **one** is active | the `onboarding` skill deletes the unused profiles |
| `rules/` | `common/agent/` | additive — **all** files always apply | never pruned, never rewritten |

Everything backend-specific — id format, fetching, creating, markup dialect and its gotchas — lives
in `agent/ticket-systems/<system>.md` under five fixed sections: Identity, Fetch, Create,
Markup, Limits. The skills only ever read those sections, so switching backends means adding a sibling
profile and changing the one line in `project.md` that names it.

The profiles stay with this workflow instead of moving to `common/`: their placeholders are resolved by
`agent/resolve-tokens.sh`, and their five sections are the contract between `ticket-draft` and
`ticket-solve`. A workflow with a different ticket loop copies the profile it needs and adapts the
sections.

`common/agent/rules/` holds conventions that more than one skill needs:

| File | Owns |
|---|---|
| `rules/mermaid-diagrams.md` | the diagram style contract (the `<style>` header, the palette, the per-diagram templates) |
| `rules/architecture-doc-ids.md` | stable IDs (`ADR-`, `Q-`, `TD-`) for arc42 items, shared with `idea-driven-design` |

A skill reads the rule file itself and applies it; it never delegates to another skill, which would
turn a single file read into an agent round-trip. Because these files are replaced on every
re-install, a project's own deviation belongs in `project.md` (via `ONBOARD:diagram-style`), never in
`rules/`.

Currently the only shipped profile is `ticket-systems/local.md`, keeping tickets as Markdown files
under a `tickets/` folder in the target repository — no external system, so it needs none of the
per-repo value files a networked backend (Jira, GitHub issues, ...) would.

## Maintaining the payload

- Keep placeholders in the `{{NAME}}` form and resolve them in the pass listed above. Do not introduce
  a second templating dialect: the "a `{{` means not onboarded" rule depends on there being exactly
  one.
- State every rule once. Skills defer to the guidelines for coding rules, to `project.md` for the
  documentation map, and to `agent/rules/` for anything several skills share; duplicating any of them
  is what makes instruction sets drift.
- Adding a new pass-2 token means adding it to `resolve-tokens.sh` — never adding an agent-driven
  find/replace step, which would make every later refresh re-flag files that did not actually change.
- `resolve-tokens.sh` requires `jq`; keep it that way rather than reintroducing a dependency-free but
  agent-hand-edited substitution step.

