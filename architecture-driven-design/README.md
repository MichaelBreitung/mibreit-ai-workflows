# Agent Instruction Set

A portable, agent-agnostic instruction set that puts a repository on an architecture-driven
development loop: the architecture documentation is the single source of truth, every change comes
from a ticket, and the docs are reconciled before a branch merges.

Everything here is generic. The only repo-specific file is `agent/project.md`, which is filled in
during onboarding.

## Layout

```
README.md        this file
onboarding.sh    installs the set into a target repository
agent/           this workflow's own payload
├── project.md         repo-specific answers (the onboarding result)
├── workflow.json      names this workflow, so the installer can tell a refresh from a switch
├── resolve-tokens.sh  deterministically substitutes the repo-specific tokens (needs jq)
├── guidelines/        the main agent instructions
├── context/           working memory for the feature in flight
├── ticket-systems/    one profile per ticket backend — exactly one survives onboarding
└── skills/            the conventions for each step of the loop
```

The installer ships `../common/agent/**` as well — the content every workflow shares:

| Shared path | What it is |
|---|---|
| `rules/mermaid-diagrams.md` | the Mermaid style contract every diagram-touching skill reads |
| `rules/architecture-doc-ids.md` | the stable-ID contract (`ADR-`/`Q-`/`TD-`) for arc42 items, shared with `idea-driven-design` |
| `skills/skill-authoring/` | authoring a repository-specific skill in a target repo |
| `skills/kiss-text/` | trimming a chatty skill, README, or other doc down to what its audience needs |

`common/agent/**` is copied **first**, this workflow's `agent/**` on top, so a file at the same
relative path here would replace the shared one. **This workflow currently overrides nothing.**

One more file lives alongside these once a repository is onboarded — `token-mapping.json` — but it
does not ship in the payload: the `onboarding` skill creates it once, per repository, and
`resolve-tokens.sh` reads it on every later refresh.

**Invariant:** the installer copies `common/agent/**` and `agent/**`, and nothing else. A new file
that should reach target repositories goes under one of those two; tooling and documentation for
maintaining this set stay at the root. It belongs in `common/agent/` when it names no workflow and no
skill and needs nothing beyond `{{AGENT_ROOT}}`, `{{GUIDELINES_FILE}}`, and `project.md` — otherwise
it stays here.

## Installing it into a repository

```bash
./onboarding.sh -a copilot /path/to/repo    # or: claude, codex
```

Then, in a **new** agent session inside the target repository, run the `onboarding` skill.

`onboarding.sh` itself has no dependencies. The `onboarding` skill, and any later refresh of an
already-onboarded repository, needs `jq` on `PATH` — it builds and reads `token-mapping.json` and
runs `resolve-tokens.sh`.

Onboarding is two passes because the two halves need different things:

| Pass | Who | Resolves | Why |
|---|---|---|---|
| 1 | `onboarding.sh` | `{{AGENT_ROOT}}`, `{{GUIDELINES_FILE}}` | Agent layout — known from the `-a` flag alone |
| 2 | `onboarding` skill, then `resolve-tokens.sh` | `{{DOC_ROOT}}`, `{{TRUNK_BRANCH}}`, `{{TICKET_SYSTEM}}`, `{{TICKET_PROFILE}}`, `{{SCRATCH_DIR}}`, `project.md` | Needs the codebase read and the developer's intent — but the substitution itself is mechanical, so it stays reproducible on every later refresh |

The skill builds `token-mapping.json` once, per repository, then runs
`resolve-tokens.sh` to substitute pass-2 tokens deterministically. That script — not the skill by
hand — is what a later `onboarding.sh` refresh re-invokes, so pulling in a generic update never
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

- **Never overwritten:** `project.md`, and `context/current-feature.md` once it differs from the
  shipped skeleton (i.e. a feature is in flight).
- **Never shipped, so never overwritten:** `token-mapping.json`. A copy can only add or overwrite
  files the payload actually has, so this per-repo artifact survives untouched — its presence is
  exactly what tells the installer a repository was onboarded before.
- **Announced before writing:** every generic file that differs from the payload, with a
  `.bak.<timestamp>` copy of the agent root taken first.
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
survive. If `token-mapping.json` already exists, the installer also re-prunes the ticket-system
profiles — a plain copy would otherwise resurrect every sibling profile the payload ships, including
ones a previous onboarding deleted — and re-runs `resolve-tokens.sh` to reapply the tokens. Without
`jq` on `PATH` this step is skipped with a warning instead of failing the install.

## Agents

| Agent | Agent root | Guidelines file | Repo-root pointer |
|---|---|---|---|
| `copilot` | `.github/` | `copilot-instructions.md` | — |
| `claude` | `.claude/` | `CLAUDE.md` | `CLAUDE.md` |
| `codex` | `.agents/` | `AGENTS.md` | `AGENTS.md` |

**Open point:** unlike `.agents/` or `.claude/`, `.github/` is commonly shared with unrelated GitHub
config (workflows, issue templates, this repo's own maintainer files if the target repo also builds
agent tooling). The installer only ever adds or overwrites files the payload ships, so it never
touches unrelated `.github/` content — but a target repo should expect its agent payload
(`project.md`, `rules/`, `skills/`, `context/`, `ticket-systems/`, `resolve-tokens.sh`) to live
alongside whatever else is already in `.github/`.

Skills are discovered by a hardcoded path (`<agent root>/skills/<name>/SKILL.md`), which is why the
payload is copied into the agent's own folder instead of being referenced from a shared location. For
agents without native skill support, the skills table in the guidelines file lets the agent open a
`SKILL.md` as a plain file.

Adding an agent means adding one branch to the layout `case` in `onboarding.sh` — no payload change.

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

