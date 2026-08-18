# AI Development Workflows

A collection of portable, agent-agnostic **workflows** for agentic software development. Each
workflow is a self-contained instruction set (guidelines, skills, and helper scripts) that you
install into a target repository so that an AI coding agent — Copilot, Claude, Codex, or others —
follows a consistent, repeatable development loop there.

This repository is not a library you import: it is the place you **clone**, onboard a workflow
from, and periodically pull from again to **stay up to date** as the workflow evolves.

Background on why several workflows exist, and which one fits which context, is in
[`doc/agentic-coding.md`](doc/agentic-coding.md) — "Stages of Agentic Development", covering vibe
coding, human-driven, architecture-driven, spec-driven, and fully autonomous loops.

## Available workflows

| Workflow | What it does |
|---|---|
| [`idea-driven-design/`](idea-driven-design/README.md) | Puts a repository on an idea-driven loop: structured vibe coding aimed at a running POC, driven by a vision document and built in thin, demonstrable slices, ending with a hand-off to `architecture-driven-design` once the idea is concrete enough to architect. |
| [`architecture-driven-design/`](architecture-driven-design/README.md) | Puts a repository on an architecture-driven development loop: the architecture documentation is the single source of truth, every change comes from a ticket, and the docs are reconciled before a branch merges. |

Each workflow directory carries its own `README.md` with the full detail; the sections below describe
the conventions every workflow shares.

## Layout

Content every workflow needs lives once in `common/`; each workflow directory adds its own loop on
top:

```
common/
└── agent/            shared payload — installed by every workflow
    ├── rules/              conventions that hold in any workflow (e.g. diagram style)
    └── skills/             skills every workflow ships (e.g. skill-authoring)

<workflow-name>/
├── README.md        what the workflow does, and how it works internally
├── onboarding.sh    installs the payload into a target repository
└── agent/           the workflow's own payload
    ├── project.md         repo-specific answers, filled in during onboarding
    ├── workflow.json      names the workflow, so the installer can tell a refresh from a switch
    ├── guidelines/        the main agent instructions
    ├── rules/             conventions only this workflow's skills need
    ├── skills/            one folder per step of the loop (e.g. onboarding, ticket-solve)
    └── ticket-systems/    ticket-backed workflows only — one profile per backend, exactly one stays
```

A target repository receives `common/agent/**` overlaid by `<workflow>/agent/**` — shared files
first, the workflow's own on top, so a workflow can replace a shared file by shipping the same
relative path. Nothing outside those two folders is ever copied: anything a target repo should
receive belongs under an `agent/`; anything that only helps maintain the workflow itself (docs,
tooling) stays at the workflow's root, next to `onboarding.sh`.

## Using a workflow in your project

1. Clone this repository.
2. Run that workflow's installer against your target repository, picking the agent you use:

   ```bash
   ./architecture-driven-design/onboarding.sh -a copilot /path/to/your/repo    # or: claude, codex
   ```

   This first pass only wires up the agent-specific layout (e.g. `.github/` + `copilot-instructions.md`,
   `.claude/` + `CLAUDE.md`, or `.agents/` + `AGENTS.md`) — it has no dependencies of its own.
3. Start a **new** agent session inside your target repository and run the workflow's `onboarding`
   skill. This second pass reads your codebase, asks the questions the first pass couldn't answer
   (documentation layout, trunk branch, ticket system, etc.), and fills in the repo-specific
   `project.md`. It needs `jq` on `PATH`.
4. Review and commit the result — the workflow is now active for your repository.

From there, use the workflow's other skills (for example `ticket-draft`, `ticket-solve`,
`architecture-update`, `final-review` in `architecture-driven-design`) for day-to-day work. See the
workflow's own `README.md` for the full skill list and loop.

## Staying up to date

Workflows evolve in this repository. To pull generic improvements into a repository you already
onboarded, pull the latest changes here and re-run the same installer command:

```bash
git pull
./architecture-driven-design/onboarding.sh -a copilot /path/to/your/repo
```

The installer diffs the payload against what's installed, shows exactly which files would change,
takes a timestamped backup of the agent root first, and writes nothing until you confirm. Uncommitted
changes in the agent root don't block a re-install — they are listed among the consequences before the
prompt, since after it the backup is their only copy. There is no flag that skips the prompt. Your
repo-specific answers are never overwritten:

- `project.md` (and any repo-specific tokens already resolved into other files) survive every
  re-install.
- If the repository was already onboarded, the installer automatically re-prunes unused
  ticket-system profiles and re-resolves the repository-specific tokens, so a refresh never
  requires re-running the interview.
- A file the target repo hand-authored (like an existing `AGENTS.md`/`CLAUDE.md` pointer) is left
  untouched.

## Switching a repository to another workflow

Running a *different* workflow's installer over an onboarded repository is a switch, not a refresh —
for example a repository that graduates from `idea-driven-design` to `architecture-driven-design` once
its POC works. Each workflow ships `agent/workflow.json`, so the installer recognizes the situation and
asks first:

```bash
./architecture-driven-design/onboarding.sh -a copilot /path/to/your/repo
# .github/ follows the 'idea-driven-design' workflow, not 'architecture-driven-design'.
# switch to 'architecture-driven-design'? [y/N]:
```

**Switch with the same agent you installed with.** The workflow a repository follows is recorded in its
agent root, so that is where the installer looks. Picking another agent (`-a claude` for a repository
that has `.github/`) is not a switch — it would add a second instruction set, with nothing to say which
one the agent follows. The installer stops in that case and asks you to install into the existing root
instead, or to delete it first.

Confirming replaces the agent root completely: it is backed up as `<agent root>.bak.<timestamp>`, then
written from scratch. The previous workflow's skills, `project.md`, resolved tokens and working memory
exist only in that backup afterwards, and the new workflow has to be onboarded again — its questions and
tokens are not the ones the old workflow answered. This is the only case in which an installer deletes
anything.

Everything outside the agent root is untouched, which is why documentation the old loop produced (such
as the architecture notes an idea-driven POC accumulates) is exactly what the new loop starts from.

## Adding a new workflow

1. Create a new top-level directory named after the workflow.
2. Give it the same three pieces as `architecture-driven-design/`: a `README.md` explaining the
   loop it enforces and how its onboarding works, an `onboarding.sh` installer, and an `agent/`
   folder holding everything specific to that loop — including an `agent/workflow.json` naming the
   workflow, which is how every installer tells a refresh from a switch.
3. Have the installer copy `common/agent/**` first and the workflow's own `agent/**` on top, so the
   new workflow ships the shared skills and rules as well. Put a file in
   `common/agent/` when it names no workflow and no skill and needs nothing beyond `{{AGENT_ROOT}}`,
   `{{GUIDELINES_FILE}}`, and `project.md`; keep it under `<workflow>/agent/` otherwise.
4. Use the `{{NAME}}` placeholder convention for anything that needs repo-specific substitution,
   and resolve those tokens deterministically (see `architecture-driven-design/agent/resolve-tokens.sh`
   for the pattern) rather than through ad hoc agent-driven find/replace — that's what keeps later
   refreshes safe and idempotent.
5. Add the new workflow to the table above.
