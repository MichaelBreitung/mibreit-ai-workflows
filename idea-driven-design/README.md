# Idea-Driven Design

A portable, agent-agnostic instruction set that puts a repository on an idea-driven development loop:
structured vibe coding, aimed at a running POC that shows what the idea actually is. The vision
document — not architecture documentation, and not a ticket backend — is the source of truth, and work
advances in thin slices that each demonstrate something.

The loop ends on purpose: once the POC makes the idea concrete enough for the developer to write a
first architecture, the `harden` skill closes it out and names the move to `architecture-driven-design`
as the option it is. The switch itself is the developer's to make — an installer is run from a clone of
this collection, not from inside the target repository, so no skill can perform it.

Everything here is generic. The only repo-specific file is `agent/project.md`, which is filled in
during onboarding.

## The loop

| Skill | Step |
|---|---|
| `onboarding` | make the instruction set repo-specific; capture the idea as a rough sketch |
| `vision-refine` | interview and brainstorm that sketch into the vision document; re-run whenever the idea moves |
| `slice-plan` | cut the next thinnest demonstrable slice out of the vision into `context/current-slice.md` |
| `slice-build` | implement that slice end to end, prototype-grade — working beats complete |
| `slice-review` | demo the slice, capture what it taught, feed that back into the vision document |
| `harden` | decide what survives the POC, complete the architecture notes, and leave it ready for `architecture-driven-design` |

## Layout

```
README.md        this file
onboarding.sh    installs the set into a target repository
agent/           this workflow's own payload
├── project.md         repo-specific answers (the onboarding result)
├── workflow.json      names this workflow, so the installer can tell a refresh from a switch
├── resolve-tokens.sh  deterministically substitutes the repo-specific tokens (needs jq)
├── guidelines/        the main agent instructions
├── context/           working memory for the slice in flight
├── rules/             conventions several of this workflow's skills share
└── skills/            the conventions for each step of the loop
```

The installer ships `../common/agent/**` as well — the content every workflow shares:

| Shared path | What it is |
|---|---|
| `rules/mermaid-diagrams.md` | the Mermaid style contract every diagram-touching skill reads |
| `rules/architecture-doc-ids.md` | the stable-ID contract (`ADR-`/`Q-`/`TD-`) for arc42 items, shared with `architecture-driven-design` |
| `skills/skill-authoring/` | authoring a repository-specific skill in a target repo |
| `skills/kiss-text/` | trimming a chatty skill, README, or other doc down to what its audience needs |

`common/agent/**` is copied **first**, this workflow's `agent/**` on top, so a file at the same
relative path here would replace the shared one. **This workflow currently overrides nothing.**

One more file lives alongside these once a repository is onboarded — `token-mapping.json` — but it
does not ship in the payload: the `onboarding` skill creates it once, per repository, and
`resolve-tokens.sh` reads it on every later refresh.

Vision-driven, not ticket-driven: this workflow ships no `ticket-systems/` profiles. The idea itself
(`{{DOC_ROOT}}/vision.md`) plus `context/current-slice.md` take the place of the ticket backend.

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
| 2 | `onboarding` skill, then `resolve-tokens.sh` | `{{DOC_ROOT}}`, `{{TRUNK_BRANCH}}`, `{{SCRATCH_DIR}}`, `project.md` | Needs the codebase read and the developer's intent — but the substitution itself is mechanical, so it stays reproducible on every later refresh |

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

- **Never overwritten:** `project.md`, and `context/current-slice.md` once it differs from the
  shipped skeleton (i.e. a slice is in flight).
- **Never shipped, so never overwritten:** `token-mapping.json`. A
  copy can only add or overwrite files the payload actually has, so this per-repo artifact survives
  untouched — its presence is exactly what tells the installer a repository was onboarded before.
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

Adding an agent means adding one branch to the layout `case` in `onboarding.sh` — no payload change.

## Rules and the handover to architecture-driven design

`rules/` arrives from two places, and everything in it is additive — all files always apply:

| File | Comes from | Owns |
|---|---|---|
| `rules/mermaid-diagrams.md` | `common/agent/` | the diagram style contract and palette |
| `rules/architecture-doc-ids.md` | `common/agent/` | stable IDs (`ADR-`, `Q-`, `TD-`) for arc42 items |
| `rules/architecture-notes.md` | this workflow | the architecture notes: which file holds what, the entry format, the status line |

The architecture notes are how this loop ends well. While the vision is refined and slices are built,
every decision, constraint, quality goal, shortcut, and domain term is appended to
`{{DOC_ROOT}}/architecture-notes/` — one file per arc42 chapter that code cannot reveal (§2, §4, §9,
§10, §11, §12). The code-derived chapters are deliberately absent: they are surveyed from the POC that
actually exists at handover time, not from code the next slice rewrites.

**The dependency runs one way.** `architecture-driven-design` knows nothing about this workflow. Its
`architecture-create` skill discovers written design material under the documentation root, maps each
item to its arc42 section, and keeps the IDs it finds — which works because both workflows read the
same `rules/architecture-doc-ids.md`. Keep it that way: when the handover needs improving, make the
notes easier to recognize (the chapter marker at the top of each file, IDs from the shared contract)
rather than teaching the other workflow about `harden`.

`rules/architecture-notes.md` stays workflow-local because it names this loop's skills and exists to
serve this handover. Move it to `common/agent/` only if a second workflow starts producing the same
notes.

## Maintaining the payload

- Keep placeholders in the `{{NAME}}` form and resolve them in the pass listed above. Do not introduce
  a second templating dialect: the "a `{{` means not onboarded" rule depends on there being exactly
  one. This workflow ships no ticket-system profiles, so the grep for `{{` has no documented
  exception — it must come back empty.
- State every rule once. Skills defer to the guidelines for coding rules, to `project.md` for the
  repository's conventions and the vision document path, and to `agent/rules/` for anything several
  skills share; duplicating any of them is what makes instruction sets drift.
- Adding a new pass-2 token means adding it to `resolve-tokens.sh` — never adding an agent-driven
  find/replace step, which would make every later refresh re-flag files that did not actually change.
- `resolve-tokens.sh` requires `jq`; keep it that way rather than reintroducing a dependency-free but
  agent-hand-edited substitution step.

