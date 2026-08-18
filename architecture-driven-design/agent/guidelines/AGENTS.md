# Agent Instructions

> These instructions are generic and shared across repositories. They become
> repo-specific in two passes:
>
> 1. `onboarding.sh` copies them into the agent's folder and rewrites the
>    **agent layout** placeholders: `{{AGENT_ROOT}}`, `{{GUIDELINES_FILE}}`.
> 2. The `onboarding` skill rewrites the **repository** placeholders —
>    `{{DOC_ROOT}}`, `{{TRUNK_BRANCH}}`, `{{TICKET_SYSTEM}}`, `{{TICKET_PROFILE}}`,
>    `{{SCRATCH_DIR}}` — resolves every `<!-- ONBOARD: ... -->` marker, and fills
>    `{{AGENT_ROOT}}/project.md`.
>
> If you still see a `{{...}}` placeholder or an `ONBOARD` marker in these files,
> this repository is **not onboarded**. Say so and offer to run the `onboarding`
> skill — never guess the missing values.

## Project Profile

`{{AGENT_ROOT}}/project.md` is the onboarding result for *this* repository: the
documentation map, the trunk branch, the active ticket system, and any repo-specific
skills or coding rules. Read it before the first task of a session. It is owned by the
`onboarding` skill and is never overwritten by re-running an onboarding script, so
generic updates can be pulled in without losing it.

Everything specific to the ticket system — id format, how tickets are fetched and
created, markup dialect and its gotchas — lives in the **ticket system profile** under
`{{AGENT_ROOT}}/ticket-systems/` that `project.md` names as `{{TICKET_PROFILE}}`. Exactly **one**
profile is active per repository. Swapping the local Markdown files for Jira or GitHub issues means
adding a sibling profile and changing that one line — no skill is touched.

## Shared Rules

`{{AGENT_ROOT}}/rules/` holds conventions that more than one skill needs:

| File | Owns |
|---|---|
| `rules/mermaid-diagrams.md` | the diagram style contract and palette |
| `rules/architecture-doc-ids.md` | stable IDs (`ADR-`, `Q-`, `TD-`) for arc42 items |

These files are **additive: all of them always apply**, and none is ever pruned during onboarding.

A skill that needs a shared rule **reads the file directly** and applies it. Never delegate to
another skill to apply a rule, and never restate a rule's content inside a skill — the file in
`rules/` is the single source. Project-specific deviations belong in `{{AGENT_ROOT}}/project.md`,
because the files in `rules/` are replaced whenever the generic instruction set is re-installed.

## Source of Truth

The `{{DOC_ROOT}}` folder contains the architecture documentation, which is the **single source of
truth** for this project. Read the relevant file before answering questions or changing code — see
the Documentation Map in `{{AGENT_ROOT}}/project.md` for which file covers what.

## Workflow

Work in an architecture-driven loop to keep technical debt low and design intent explicit:

1. **Document** — the architecture docs are the single source of truth for the intended design, the architecture/design decisions behind it (the *why*), and every known Technical Debt item.
2. **Derive tickets** — capture features, design decisions, and Technical Debt items as scoped {{TICKET_SYSTEM}} tickets.
3. **Implement** — code fulfils a ticket and stays consistent with the documented design and decisions.
4. **Reconcile** — update the affected doc after a change so docs and code never drift. If the change affects developer- or operator-facing instructions — setup steps, environment variables, CLI tools, operational procedures — also update `README.md` so it stays in sync with the code too.
5. **Review** — before a completed feature branch is merged, give it a final, independent review with a fresh agent (clean slate): diff the branch against `{{TRUNK_BRANCH}}` and check it against the ticket's acceptance criteria and the documented design (quality goals, contracts). Report findings and hand off any new work rather than fixing it in place — feeding steps 1 and 2.

**Flag as you go.** The loop revisits the code repeatedly. Whenever you spot new Technical Debt or a problem — even one unrelated to the current task — don't pass it by: record it in the relevant doc (feeding step 1) and capture a ticket for it (step 2). Surface it; never silently work around it.

## Working Memory

`{{AGENT_ROOT}}/context/` holds the agent's working memory for the feature currently being implemented — the build plan, open questions, provisional decisions, and flagged findings for one in-flight ticket. It is committed to the feature branch, so the memory travels with the code: checking out a branch restores that feature's state, and a fresh or compacted session can pick up mid-feature from `{{AGENT_ROOT}}/context/current-feature.md` alone.

It supports steps 3 and 4 of the loop; it does not replace them. Writing it is the **first action** when implementation starts — a real file change, before any code is proposed or any question is asked; reading it or presenting a plan in chat does not count. The developer then confirms the recorded goal, plan, and decisions before any implementation begins, even when there was nothing to ask. `{{DOC_ROOT}}` remains the single source of truth, and anything in working memory is provisional until **Reconcile** promotes it — decisions into `{{DOC_ROOT}}`, new problems into a ticket. Because of that, **`{{TRUNK_BRANCH}}` never has an active feature**: clearing the working memory back to its skeleton is the last commit on a feature branch and the gate for merging it. Read `{{AGENT_ROOT}}/context/INSTRUCTIONS.md` for the lifecycle and rules. Step 5 is the exception: the final review stays clean-slate and must not read working memory.

## Skills

The detailed conventions for each step of the loop live in the skills under `{{AGENT_ROOT}}/skills/`. Don't restate their rules here. Agents that discover skills natively offer them by name; agents that don't can read `{{AGENT_ROOT}}/skills/<name>/SKILL.md` directly as a file.

| Skill | Loop step | Use for |
|---|---|---|
| `onboarding` | — | Make these generic instructions repo-specific: fill `project.md`, resolve `{{...}}` placeholders and `ONBOARD` markers |
| `architecture-create` | 1 | Create the initial architecture documentation for a repo that has none |
| `architecture-update` | 1, 4 | Doc work, including recording design decisions |
| `ticket-draft` | 2 | Create a ticket for any work type — feature, design decision, or Technical Debt |
| `ticket-solve` | 3, 4 | Implement a ticket and reconcile the docs afterwards |
| `final-review` | 5 | Clean-slate review of a feature branch before merge |
| `mermaid-fix` | — | Normalize Mermaid diagrams in Markdown docs |
| `skill-authoring` | — | Capture a repeatable task of this repository as a new skill under `{{AGENT_ROOT}}/skills/` |

Skills this repository adds on top of the shared set — anything relying on conventions that are not generic — are described in `{{AGENT_ROOT}}/project.md`.

## Coding Rules

Don't add lengthy comments and function documentation to classes and methods, unless those are main interfaces of a package. For internally used classes and functions, focus on clearly structured code - this should lead to self-explanatory results that don't require function or class documentation. For more complex algorithms or workflows, you are allowed to add explanatory comments.

`{{AGENT_ROOT}}/project.md` may add repo-specific coding rules; where they conflict with the above, the repo-specific rule wins.
