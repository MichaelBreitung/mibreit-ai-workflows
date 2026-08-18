# Agent Instructions

> These instructions are generic and shared across repositories. They become
> repo-specific in two passes:
>
> 1. `onboarding.sh` copies them into the agent's folder and rewrites the
>    **agent layout** placeholders: `{{AGENT_ROOT}}`, `{{GUIDELINES_FILE}}`.
> 2. The `onboarding` skill rewrites the **repository** placeholders —
>    `{{DOC_ROOT}}`, `{{TRUNK_BRANCH}}`, `{{SCRATCH_DIR}}` — resolves every
>    `<!-- ONBOARD: ... -->` marker, and fills `{{AGENT_ROOT}}/project.md`.
>
> If you still see a `{{...}}` placeholder or an `ONBOARD` marker in these files,
> this repository is **not onboarded**. Say so and offer to run the `onboarding`
> skill — never guess the missing values.

## Project Profile

`{{AGENT_ROOT}}/project.md` is the onboarding result for *this* repository: the rough idea, the vision
document's path, the trunk branch, the scratch directory, the commands that build and run the project,
and any repo-specific skills or coding rules. Read it before the first task of a session. It is owned by
the `onboarding` skill and is never overwritten by re-running an onboarding script, so generic updates
can be pulled in without losing it.

This workflow has no ticket system. Work is driven by the vision document and by one slice at a time —
if you are looking for a ticket, you are in the wrong loop.

## Shared Rules

`{{AGENT_ROOT}}/rules/` holds conventions that more than one skill needs:

| File | Owns |
|---|---|
| `rules/mermaid-diagrams.md` | the diagram style contract and palette |
| `rules/architecture-doc-ids.md` | stable IDs (`ADR-`, `Q-`, `TD-`) for arc42 items |
| `rules/architecture-notes.md` | the architecture notes: which file holds what, entry format, status line |

These files are **additive: all of them always apply**, and none is ever pruned during onboarding.

A skill that needs a shared rule **reads the file directly** and applies it. Never delegate to another
skill to apply a rule, and never restate a rule's content inside a skill — the file in `rules/` is the
single source. Project-specific deviations belong in `{{AGENT_ROOT}}/project.md`, because the files in
`rules/` are replaced whenever the generic instruction set is re-installed.

## Source of Truth

The **vision document** named in `{{AGENT_ROOT}}/project.md` is the single source of truth for what this
POC has to show: who it is for, the demonstration that would convince a sceptic, the capabilities that
carry it, the non-goals, and the bets still open. Read it before planning or building anything, and
quote it when answering "should we build X?".

There is no architecture documentation yet, and that is deliberate — the design is still moving. What
accumulates instead is the **architecture notes** under `{{DOC_ROOT}}/architecture-notes/`: the arc42
material that code cannot reveal, captured while it is being decided. The notes record decisions; they
are not an authority to cite about the idea. That remains the vision document.

## Workflow

Work in an idea-driven loop — structured vibe coding, aimed at a POC that makes the idea concrete:

1. **Sharpen the idea** — keep the vision document current: what the POC demonstrates, for whom, what it
   deliberately does not do, and which bets are still open.
2. **Cut a slice** — the thinnest change that demonstrates something new. A slice is a demo, not a
   layer, and it is written down before any code exists.
3. **Build it, prototype-grade** — make the demo run end to end. Fake everything the demo does not show,
   and record every shortcut.
4. **Review what it taught** — run the demo, decide what changed about the idea, promote the learnings
   into the vision document and the decisions into the architecture notes, then close the slice.
5. **Hand over** — once the POC shows the idea, the accumulated notes plus the running code are enough
   for a first architecture, and the repository moves to an architecture-driven loop.

**Capture as you go.** Whenever a decision, a hard constraint, a quality goal, a deliberate shortcut, or
a domain term surfaces — in an interview, a plan, or mid-implementation — write it into
`{{DOC_ROOT}}/architecture-notes/` in that same step, as `{{AGENT_ROOT}}/rules/architecture-notes.md`
prescribes. This material carries over almost verbatim into the later architecture documentation, and
the reason behind a choice is never clearer than in the moment it is made.

**Speed is a feature, honesty is the price.** Shortcuts are expected. An unrecorded shortcut is not a
shortcut, it is a defect in the handover.

## Working Memory

`{{AGENT_ROOT}}/context/` holds the agent's working memory for the slice in flight, committed to the
slice branch so the memory travels with the code it describes.
`{{AGENT_ROOT}}/context/INSTRUCTIONS.md` owns how it is used — read it before writing anything in that
folder. Two commitments it makes, because every skill in the loop depends on them:

- Writing `current-slice.md` is the **first action** of a slice, before any code exists. A plan presented
  in chat does not count.
- **`{{TRUNK_BRANCH}}` never has a slice in flight.** Everything in working memory is provisional until
  `slice-review` promotes it, so resetting the file to its skeleton is the last commit before the branch
  merges.

## Skills

The detailed conventions for each step of the loop live in the skills under `{{AGENT_ROOT}}/skills/`.
Don't restate their rules here. Agents that discover skills natively offer them by name; agents that
don't can read `{{AGENT_ROOT}}/skills/<name>/SKILL.md` directly as a file.

| Skill | Loop step | Use for |
|---|---|---|
| `onboarding` | — | Make these generic instructions repo-specific: fill `project.md`, resolve `{{...}}` placeholders and `ONBOARD` markers |
| `vision-refine` | 1 | Interview and brainstorm the idea into the vision document, and keep it current as the idea moves |
| `slice-plan` | 2 | Cut the next demonstrable slice and write it into the working memory |
| `slice-build` | 3 | Implement the slice until its demo runs, recording every shortcut |
| `slice-review` | 4 | Run the demo, promote what it taught, close the slice |
| `harden` | 5 | Decide what survives the POC, complete the architecture notes, and leave the repository ready for an architecture-driven loop — naming the options without installing anything |
| `skill-authoring` | — | Capture a repeatable task of this repository as a new skill under `{{AGENT_ROOT}}/skills/` |

Skills this repository adds on top of the shared set — anything relying on conventions that are not
generic — are described in `{{AGENT_ROOT}}/project.md`.

## Coding Rules

Write prototype code on purpose: the simplest thing that makes the current demo run, and preferably the
version that is cheapest to delete. Reach for structure, abstraction, and configurability only once a
slice has proven the idea needs them.

Prototype-grade is about scope and polish, never about writing code nobody can read. Keep names honest,
keep a function doing one thing, and keep the demo runnable at every step.

Don't add lengthy comments and function documentation to classes and methods, unless those are main
interfaces of a package. For internally used classes and functions, focus on clearly structured code —
this should lead to self-explanatory results that don't require function or class documentation. For more
complex algorithms or workflows, you are allowed to add explanatory comments.

Keep throwaway output — drafts, generated reports, scratch notes — in the scratch directory named in
`{{AGENT_ROOT}}/project.md`, never elsewhere in the repository.

`{{AGENT_ROOT}}/project.md` may add repo-specific coding rules; where they conflict with the above, the
repo-specific rule wins.
