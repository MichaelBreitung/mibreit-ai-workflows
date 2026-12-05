# Professional AI Development Workflows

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

Each workflow directory carries its own `README.md` with the workflow's loop; the sections below
describe the conventions every workflow shares.

## Layout

Onboard tooling is located under `utils/onboard`. Content every workflow needs lives once in `common/`; each workflow directory adds its own loop on top:

```
utils/onboard/                     installer and helper scripts for onboarding a workflow into a target repository
└── onboarding.sh                  installs a payload into a target repository

common/
└── agent/                 shared payload — installed by every workflow
    ├── rules/             conventions that hold in any workflow (e.g. diagram style)
    └── skills/            skills every workflow ships (e.g. skill-authoring)

<workflow-name>/
├── README.md              what the workflow does, and how it works internally
└── agent/                 the workflow's own payload
    ├── project.md         repo-specific answers, filled in during onboarding
    ├── workflow.json      names the workflow, so the installer can tell a refresh from a switch
    ├── AGENTS.md          the main agent instructions
    ├── rules/             conventions only this workflow's skills need
    ├── skills/            one folder per step of the loop (e.g. onboarding, ticket-solve)
    └── ticket-systems/    ticket-backed workflows only — one profile per backend, exactly one stays
```

A target repository receives `common/agent/**` overlaid by `<workflow>/agent/**` — shared files
first, the workflow's own on top, so a workflow can replace a shared file by shipping the same
relative path. Nothing outside those two folders is ever copied: anything a target repo should
receive belongs under an `agent/`; anything that only helps maintain the workflow itself (docs,
tooling) stays at the workflow's root.

## Using a workflow in your project

1. Clone this repository.
2. Run the onboarding script against your target repository:

   ```bash
   ./utils/onboard/onboarding.sh -w <ADD, IDD> /path/to/your/repo
   ```

   This first pass installs one canonical payload into `.agents/` and creates the compatibility
   compatibility entries agents need. It has no dependencies of its own.
3. Start a **new** agent session inside your target repository and run the workflow's `onboarding`
   skill. This second pass reads your codebase, asks the questions the first pass couldn't answer
   (documentation layout, trunk branch, ticket system, etc.), and fills in the repo-specific
   `project.md`. It needs `jq` on `PATH`.
4. Review and commit the result — the workflow is now active for your repository.

From there, use the workflow's other skills (for example `ticket-draft`, `ticket-solve`,
`architecture-update`, `final-review` in `architecture-driven-design`) for day-to-day work. See the
workflow's own `README.md` for the full skill list and loop.

Shared skills under `common/agent/skills/` are installed for every workflow. This includes utility
skills like `skill-authoring` and `kiss-text`, plus creation/scaffolding skills:
`create-api-tests`, `create-fastapi-middleware`, `create-python-util`, and
`create-task-tooling`.

### Agents and payload layout

| Agent | Discovers through |
|---|---|
| `copilot` | `.github/copilot-instructions.md` → `.agents/AGENTS.md` |
| `claude` | `CLAUDE.md` → `.agents/AGENTS.md` |
| `codex` | `AGENTS.md` → `.agents/AGENTS.md` |

Skills are discovered under `.agents/skills/<name>/SKILL.md`. For agents without native skill
support, the skills table in `AGENTS.md` lets the agent open a `SKILL.md` as a plain file.

`.github/` may also contain unrelated GitHub config. The installer only adds the missing
`copilot-instructions.md` compatibility entry and never touches any other file there. The installer
prefers symlinks. When the target filesystem does not support them, it writes pointer files containing
`Read .agents/AGENTS.md.` — the agent follows that one extra hop to the canonical instructions. This
supports Linux dev containers with Windows-mounted repositories whose mount does not allow symlinks.

**Open point:** the pointer-file fallback is implemented and accepted by the installer, but it has not
yet been verified on a Windows mount without symlink support.

**Invariant:** `utils/onboard/onboarding.sh` copies `common/agent/**` and `<workflow>/agent/**`, and
nothing else. A new file that should reach target repositories goes under one of those two; tooling
and documentation for maintaining the workflow stay under `utils/`, `doc/`, or the workflow root. A
file belongs in `common/agent/` when it names no workflow and no workflow-specific skill and needs
nothing beyond the canonical `.agents/` layout and `project.md`; otherwise it stays in the
workflow's `agent/`.

### Rules and ticket systems

`rules/` arrives from `common/agent/` and is additive: every file always applies. A skill reads the
rule file it needs and applies it; it never delegates to another skill, which would turn a single file
read into an agent round-trip. Because these files are replaced on every re-install, a project-specific
deviation belongs in `project.md`, never in `rules/`.

Ticket-backed workflows ship `ticket-systems/` instead. Its profiles are mutually exclusive: exactly
one survives onboarding. Each profile gives the skills everything backend-specific — id format,
fetching, creating, markup dialect, and its gotchas — so switching backends means adding a sibling
profile and changing the line in `project.md` that names it. `architecture-driven-design` currently
ships `local.md`, which keeps tickets as Markdown files under a `tickets/` folder in the target
repository.

## Staying up to date

Workflows evolve in this repository. To pull generic improvements into a repository you already
onboarded, pull the latest changes here and re-run the same installer command:

```bash
git pull
./utils/onboard/onboarding.sh -w ADD /path/to/your/repo
```

The installer diffs the payload against what's installed, shows exactly which files would change,
takes a timestamped backup of the agent root first, and writes nothing until you confirm. Uncommitted
changes in the agent root don't block a re-install — they are listed among the consequences before the
prompt, since after it the backup is their only copy. There is no flag that skips the prompt. Your
repo-specific answers are never overwritten:

- `project.md` (and any repo-specific tokens already resolved into other files) survive every
  re-install.
- If the repository was already onboarded, the installer announces and confirms removal of
  inactive ticket-system profiles, then re-resolves the repository-specific tokens. A refresh
  never requires re-running the interview.
- Existing compatibility entries are left unchanged when they are the expected symlink or the exact
  `Read .agents/AGENTS.md.` pointer. A hand-authored file at any compatibility path is refused rather
  than overwritten.

## Switching a repository to another workflow

Running a *different* workflow's installer over an onboarded repository is a switch, not a refresh —
for example a repository that graduates from `idea-driven-design` to `architecture-driven-design` once
its POC works. Each workflow ships `agent/workflow.json`, so the installer recognizes the situation and
asks first:

```bash
./utils/onboard/onboarding.sh -w ADD /path/to/your/repo
# .agents/ follows the 'idea-driven-design' workflow, not 'architecture-driven-design'.
# switch to 'architecture-driven-design'? [y/N]:
```

The workflow a repository follows is recorded in `.agents/workflow.json`, so there is no agent choice
and no possibility of installing a second instruction set. The installer refuses an old agent-specific
installation (`.github/` or `.claude/` carrying a workflow identity) instead of migrating it. There
is no automatic migration: copy `project.md`, `token-mapping.json`, and working memory into `.agents/`
manually before installing.

Confirming replaces the agent root completely: it is backed up as `<agent root>.bak.<timestamp>`, then
written from scratch. The previous workflow's skills, `project.md`, resolved tokens and working memory
exist only in that backup afterwards, and the new workflow has to be onboarded again — its questions and
tokens are not the ones the old workflow answered. This is the only case in which an installer deletes
anything.

Everything outside the agent root is untouched, which is why documentation the old loop produced (such
as the architecture notes an idea-driven POC accumulates) is exactly what the new loop starts from.

## Adding a new workflow

1. Create a new top-level directory named after the workflow.
2. Give it the same two pieces as `architecture-driven-design/`: a `README.md` explaining the
   loop it enforces, and an `agent/` folder holding everything specific to that loop — including an
   `agent/workflow.json` naming the workflow, which is how `utils/onboard/onboarding.sh` tells a
   refresh from a switch.
3. The shared installer copies `common/agent/**` first and the workflow's own `agent/**` on top, so the
   new workflow ships the shared skills and rules as well. Put a file in
   `common/agent/` when it names no workflow and no workflow-specific skill and needs nothing beyond
   the canonical `.agents/` layout and `project.md`; keep it under `<workflow>/agent/`
   otherwise.
4. Use the `{{NAME}}` placeholder convention for anything that needs repo-specific substitution,
   and resolve those tokens deterministically (see `architecture-driven-design/agent/resolve-tokens.sh`
   for the current per-workflow pattern) rather than through ad hoc agent-driven find/replace — that's what keeps later
   refreshes safe and idempotent.
5. Add the new workflow to the table above.

## Installing it into a repository

```bash
./utils/onboard/onboarding.sh /path/to/repo
```

Then, in a **new** agent session inside the target repository, run the `onboarding` skill.

The `utils/onboard/onboarding.sh` script itself has no dependencies. The `onboarding` skill, and any later refresh of an
already-onboarded repository, needs `jq` on `PATH` — it builds and reads `token-mapping.json` and
runs `resolve-tokens.sh`.

Onboarding is two passes because the two halves need different things:

| Pass | Who | Resolves | Why |
|---|---|---|---|
| 1 | `utils/onboard/onboarding.sh` | none | The canonical `.agents/` layout is fixed |
| 2 | `onboarding` skill, then `resolve-tokens.sh` | `{{DOC_ROOT}}`, `{{TRUNK_BRANCH}}`, `{{SCRATCH_DIR}}`, `project.md` | Needs the codebase read and the developer's intent — but the substitution itself is mechanical, so it stays reproducible on every later refresh |

The skill builds `token-mapping.json` once, per repository, then runs
`resolve-tokens.sh` to substitute pass-2 tokens deterministically. That script — not the skill by
hand — is what a later installer refresh re-invokes, so pulling in a generic update never
requires re-running the interview.

A leftover placeholder or marker means the repository is not onboarded. The instructions tell the
agent to say so and offer the `onboarding` skill rather than guess.

### What the installer will and won't touch

`agent/workflow.json` ships with the payload, so the installed copy names the workflow a repository
follows. Comparing it with the payload's tells the installer which of two jobs it is doing:

- **Refresh** — same workflow id, or an agent root that carries none yet. Everything below applies.
- **Switch** — the installed id names a *different* workflow. The installer lists what will be lost,
  asks for confirmation, backs the agent root up, and then **deletes it** before writing the new
  payload. Nothing of the previous workflow survives outside the backup — not its skills, not
  `project.md`, not `token-mapping.json`, not the working memory — and the new workflow has to be
  onboarded from scratch. This is the only case in which the installer deletes anything, and it never
  happens without the prompt.

On a refresh:

- **Never overwritten:** `project.md`, plus the workflow's `current-feature.md` or
  `current-slice.md` once it differs from the shipped skeleton (i.e. work is in flight).
- **Never shipped, so never overwritten:** `token-mapping.json`. A
  copy can only add or overwrite files the payload actually has, so this per-repo artifact survives
  untouched — its presence is exactly what tells the installer a repository was onboarded before.
- **Announced before writing or deleting:** every generic file that differs from the payload, and
  every inactive ticket-system profile the payload no longer ships. A `.bak.<timestamp>` copy of
  the agent root is taken first.
- **Announced, not refused:** uncommitted changes in the agent root. They are listed with the rest of
  the consequences before the prompt, and the backup is then their only copy — there is no flag that
  skips the prompt.
- **Refused:** an old agent-specific installation or a hand-written compatibility entry. A repository
  follows one canonical payload in `.agents/`.
- **Left alone:** unrelated `.github/` content and compatibility entries that are either the expected
  symlink or the exact pointer file.

Re-run the installer any time to pull generic updates into a repository; the repo-specific answers
survive. If `token-mapping.json` already exists, the installer re-runs `resolve-tokens.sh` to reapply the tokens. Without
`jq` on `PATH` this step is skipped with a warning instead of failing the install.

## Agents

| Agent | Discovers through |
|---|---|
| `copilot` | `.github/copilot-instructions.md` → `.agents/AGENTS.md` |
| `claude` | `CLAUDE.md` → `.agents/AGENTS.md` |
| `codex` | `AGENTS.md` → `.agents/AGENTS.md` |

Skills are discovered by a fixed path under `.agents/`. For agents without native skill support, the
skills table in `AGENTS.md` lets the agent open a `SKILL.md` as a plain file.

Adding an agent means documenting its compatibility path and, when needed, creating one more entry in
`utils/onboard/lib/agent_compatibility_entry.sh` — no payload change.
