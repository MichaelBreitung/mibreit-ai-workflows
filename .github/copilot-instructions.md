# Working in this Repository

This repository is a **collection of portable, agent-agnostic AI development workflows** that get
installed into *other* repositories. Nothing here is imported as a library — it is cloned, onboarded
from, and pulled from again to stay up to date. See [`../../README.md`](../../README.md) for the user
view and [`../../doc/agentic-coding.md`](../../doc/agentic-coding.md) for the background on why
several workflows exist.

## The one rule that shapes everything

There are two audiences, and the boundary between them must stay sharp:

| Location | Audience | Shipped to target repos? |
|---|---|---|
| `common/agent/**` | the agent in a *target* repository — via every workflow | **yes**, by every `onboarding.sh` |
| `<workflow>/agent/**` | the agent working in a *target* repository | **yes**, by `onboarding.sh` |
| `README.md`, `common/README.md`, `<workflow>/README.md`, `onboarding.sh`, `doc/`, `.github/` | maintainers of *this* repository | no |

Consequences:
- Anything a target repo should receive belongs under `agent/`. Anything that only helps maintain a
  workflow stays at the workflow root.
- Content under `agent/**` must be **agent-agnostic**: no Copilot/Claude/Codex-specific mechanics,
  no assumption about which agent root it lands in.
- `.github/` here holds *maintainer* skills for this repo (e.g. `skill-authoring`) and is never
  installed anywhere.

## Tokens and onboarding

Repository facts are never hardcoded into `agent/**` — they are `{{NAME}}` tokens, resolved
deterministically by `<workflow>/agent/resolve-tokens.sh` rather than by ad hoc find/replace. That is
what makes a re-install idempotent.

- Reuse an existing token (`{{AGENT_ROOT}}`, `{{DOC_ROOT}}`, `{{TICKET_SYSTEM}}`, …) over a synonym.
- Add a new token to the resolver, the `onboarding` skill, and `project.md` in the same change.

Onboarding runs in two passes: `onboarding.sh -a <agent> <repo>` resolves the agent layout only, with
no dependencies of its own; then the workflow's `onboarding` skill — fresh session in the target repo,
needs `jq` — reads the codebase and fills `project.md`. Keep pass 1 independent of any agent, and let
`project.md` and already-resolved tokens survive every re-install.

## Structure of a workflow

A target repository receives `common/agent/**` overlaid by `<workflow>/agent/**`, so anything every
workflow needs is maintained once in `common/`:
```
common/
└── agent/
    ├── rules/            conventions that hold in any workflow (e.g. diagram style)
    └── skills/           skills every workflow ships (e.g. skill-authoring)

<workflow-name>/
├── README.md        what the loop is, and how onboarding works internally
├── onboarding.sh    installer (copies common/agent/** then <workflow>/agent/**)
└── agent/
    ├── project.md        repo-specific answers, filled during onboarding
    ├── guidelines/       main agent instructions
    ├── rules/            conventions only this workflow's skills need
    ├── skills/           one directory per step of the loop
    ├── ticket-systems/   per-system profiles, pruned during onboarding
    └── resolve-tokens.sh
```

A file belongs in `common/agent/` when it names no workflow and no skill and needs nothing beyond the
pass-1 tokens (`{{AGENT_ROOT}}`, `{{GUIDELINES_FILE}}`) and `{{AGENT_ROOT}}/project.md`. Anything
leaning on one workflow's loop, or on a token only that workflow resolves, stays under
`<workflow>/agent/`.

**Overriding a shared file is allowed, and has to be visible.** A workflow file at the same relative
path silently replaces the shared one, so compare the path against `common/agent/` before adding it:
confirm the override is intended, name the replaced file and the reason in its opening lines, list it
in the workflow's `README.md` — and prefer improving the shared file over forking it. Keep the relative
path when moving a file between `common/agent/` and `<workflow>/agent/`: both are flattened into the
same agent root, so the move itself is invisible to onboarded repositories, while a *renamed* path
leaves the old copy behind in every one of them — the installer never deletes.

## Separation of responsibilities

Keep responsibilities separated the way the existing workflow does: a **skill** owns *what* to
produce, a **rules file** or **system profile** owns *how* it is formatted. This is why
`ticket-draft` says nothing about markup and `mermaid-fix` says nothing about the palette.

## Keep the READMEs true

Three READMEs describe the same structure from different angles, and nothing generates them — they go
stale the moment the tree moves. Update them **in the same change** that moves a file, renames a
token, or alters the installer, then re-read them and confirm they describe what is on disk:

| What you changed | READMEs to bring along |
|---|---|
| added a workflow | root `README.md` workflow table, plus the new `<workflow>/README.md` |
| moved a file into or out of `common/agent/` | `common/README.md` contents table, and the affected `<workflow>/README.md` layout and invariant |
| added or removed a skill | `<workflow>/README.md` skill list and the skills table in `agent/guidelines/AGENTS.md` |
| added a token, or changed which pass resolves it | `<workflow>/README.md` onboarding table, the `onboarding` skill, `project.md` |
| changed what the installer copies, keeps, or refuses | `<workflow>/README.md`, and the root `README.md` when a user would notice |
| let a workflow override a shared file | `<workflow>/README.md` override list, and the overriding file's opening lines |

State what you cannot yet make true as a labelled **open point** in the README rather than leaving a
sentence that is quietly wrong — a named gap invites review, a stale claim misleads.

## Authoring skills

Use the `skill-authoring` skill in `.github/skills/skill-authoring/SKILL.md` for every new or
reworked skill — it owns the conventions, so they are not restated here.

## Adding a new workflow

Mirror `architecture-driven-design/`: a top-level directory holding `README.md`, `onboarding.sh`, and
an `agent/` laid out as in *Structure of a workflow*, an installer that copies `common/agent/**`
before its own `agent/**`, and a `resolve-tokens.sh` for the pass-2 tokens. Then bring the
documentation along as *Keep the READMEs true* prescribes.

## Style

- Markdown, imperative voice, short sections; prefer a table or checklist over a paragraph.
- **Phrase instructions as the action to take.** "Write a targeted step-by-step guide the agent can
  act on" beats "don't add irrelevant explanation". When something went wrong, rewrite the
  instruction that allowed it instead of appending another prohibition — that keeps instruction files
  flat and actionable. Reserve explicit negatives for real boundaries (what a skill leaves to a
  neighbour, hard constraints of the target repository).
- Document a change where its audience will look: user-facing behaviour in the workflow `README.md`,
  agent behaviour in the relevant `SKILL.md` or `rules/` file — see *Keep the READMEs true* above.
- Shell scripts stay POSIX-friendly and non-destructive by default, and say what they would change
  before changing it.
- **Write shell a human can read top to bottom.** Validate each input with an explicit `die` that
  names the missing path; spell expansions out (`"$STASH"`, not `${STASH:+"$STASH"}`); name a variable
  after what it holds and keep one name per concept; comment the ordering wherever it carries intent;
  print the CLI help from a heredoc instead of `sed`-ing line ranges out of the header comment.
