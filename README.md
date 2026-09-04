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
    ├── guidelines/        the main agent instructions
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
2. Run the onboarding script against your target repository, picking the agent you use:

   ```bash
   ./utils/onboard/onboarding.sh -a <copilot, claude, codex> -w <ADD, IDD> /path/to/your/repo
   ```

   This first pass only wires up the agent-specific layout (e.g. `.github/` + `copilot-instructions.md`,
   `.claude/` + `CLAUDE.md`, or `.agents/` + `AGENTS.md`) — it has no dependencies of its own. Claude
   and Codex also get a repo-root pointer for agents that read only the repository root.
3. Start a **new** agent session inside your target repository and run the workflow's `onboarding`
   skill. This second pass reads your codebase, asks the questions the first pass couldn't answer
   (documentation layout, trunk branch, ticket system, etc.), and fills in the repo-specific
   `project.md`. It needs `jq` on `PATH`.
4. Review and commit the result — the workflow is now active for your repository.

From there, use the workflow's other skills (for example `ticket-draft`, `ticket-solve`,
`architecture-update`, `final-review` in `architecture-driven-design`) for day-to-day work. See the
workflow's own `README.md` for the full skill list and loop.

### Agents and payload layout

| Agent | Agent root | Guidelines file | Repo-root pointer |
|---|---|---|---|
| `copilot` | `.github/` | `copilot-instructions.md` | — |
| `claude` | `.claude/` | `CLAUDE.md` | `CLAUDE.md` |
| `codex` | `.agents/` | `AGENTS.md` | `AGENTS.md` |

Skills are discovered by a fixed path (`<agent root>/skills/<name>/SKILL.md`), which is why the
payload is copied into the agent's own folder instead of being referenced from a shared location. For
agents without native skill support, the skills table in the guidelines file lets the agent open a
`SKILL.md` as a plain file.

**Open point:** unlike `.agents/` or `.claude/`, `.github/` is commonly shared with unrelated GitHub
config. The installer only adds or overwrites files the payload ships, so it never touches unrelated
`.github/` content — but the agent payload (`project.md`, `rules/`, `skills/`, workflow-specific
  folders, and helper scripts) lives alongside whatever else is already there. Codex also gets a
  root `AGENTS.md` pointer as a compatibility fallback.

**Invariant:** `utils/onboard/onboarding.sh` copies `common/agent/**` and `<workflow>/agent/**`, and
nothing else. A new file that should reach target repositories goes under one of those two; tooling
and documentation for maintaining the workflow stay under `utils/`, `doc/`, or the workflow root. A
file belongs in `common/agent/` when it names no workflow and no workflow-specific skill and needs
nothing beyond `{{AGENT_ROOT}}`, `{{GUIDELINES_FILE}}`, and `project.md`; otherwise it stays in the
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
./utils/onboard/onboarding.sh -w ADD -a copilot /path/to/your/repo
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
- A file the target repo hand-authored (like an existing `AGENTS.md`/`CLAUDE.md` pointer) is left
  untouched.

## Switching a repository to another workflow

Running a *different* workflow's installer over an onboarded repository is a switch, not a refresh —
for example a repository that graduates from `idea-driven-design` to `architecture-driven-design` once
its POC works. Each workflow ships `agent/workflow.json`, so the installer recognizes the situation and
asks first:

```bash
./utils/onboard/onboarding.sh -w ADD -a copilot /path/to/your/repo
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
2. Give it the same two pieces as `architecture-driven-design/`: a `README.md` explaining the
   loop it enforces, and an `agent/` folder holding everything specific to that loop — including an
   `agent/workflow.json` naming the workflow, which is how `utils/onboard/onboarding.sh` tells a
   refresh from a switch.
3. The shared installer copies `common/agent/**` first and the workflow's own `agent/**` on top, so the
   new workflow ships the shared skills and rules as well. Put a file in
   `common/agent/` when it names no workflow and no workflow-specific skill and needs nothing beyond
   `{{AGENT_ROOT}}`, `{{GUIDELINES_FILE}}`, and `project.md`; keep it under `<workflow>/agent/`
   otherwise.
4. Use the `{{NAME}}` placeholder convention for anything that needs repo-specific substitution,
   and resolve those tokens deterministically (see `architecture-driven-design/agent/resolve-tokens.sh`
   for the current per-workflow pattern) rather than through ad hoc agent-driven find/replace — that's what keeps later
   refreshes safe and idempotent.
5. Add the new workflow to the table above.

## Installing it into a repository

```bash
./utils/onboard/onboarding.sh -a copilot /path/to/repo    # or: claude, codex
```

Then, in a **new** agent session inside the target repository, run the `onboarding` skill.

The `utils/onboard/onboarding.sh` script itself has no dependencies. The `onboarding` skill, and any later refresh of an
already-onboarded repository, needs `jq` on `PATH` — it builds and reads `token-mapping.json` and
runs `resolve-tokens.sh`.

Onboarding is two passes because the two halves need different things:

| Pass | Who | Resolves | Why |
|---|---|---|---|
| 1 | `utils/onboard/onboarding.sh` | `{{AGENT_ROOT}}`, `{{GUIDELINES_FILE}}` | Agent layout — known from the `-a` flag alone |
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
- **Refused:** a target repository that already has a *different* agent root (`.github/`, `.claude/`
  or `.agents/`). A repository follows one workflow in one agent root, so the installer stops and says
  to install into that root instead (`-a`), or to delete it first. Switching workflows happens *within*
  one agent root — installing for another agent is not a switch, it is a second instruction set.
- **Left alone:** an existing repo-root `AGENTS.md` / `CLAUDE.md`. The pointer file is only created
  when absent, since that file is often hand-written.

Re-run the installer any time to pull generic updates into a repository; the repo-specific answers
survive. If `token-mapping.json` already exists, the installer re-runs `resolve-tokens.sh` to reapply the tokens. Without
`jq` on `PATH` this step is skipped with a warning instead of failing the install.

## Agents

| Agent | Agent root | Guidelines file | Repo-root pointer |
|---|---|---|---|
| `copilot` | `.github/` | `copilot-instructions.md` | — |
| `claude` | `.claude/` | `CLAUDE.md` | `CLAUDE.md` |
| `codex` | `.agents/` | `AGENTS.md` | `AGENTS.md` |

Skills are discovered by a hardcoded path (`<agent root>/skills/<name>/SKILL.md`), which is why the
payload is copied into the agent's own folder instead of being referenced from a shared location. For
agents without native skill support, the skills table in the guidelines file lets the agent open a
`SKILL.md` as a plain file.

Adding an agent means adding one branch to the layout `case` in
`utils/onboard/onboarding.sh` — no payload change.
