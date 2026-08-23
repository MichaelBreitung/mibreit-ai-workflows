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

### Shared Skills (from common)

| Skill | What it is |
|---|---|
| `skill-authoring/` | authoring a repository-specific skill in a target repo |
| `kiss-text/` | trimming a chatty skill, README, or other doc down to what its audience needs |

## Layout

```
README.md              this file
agent/                 this workflow's own payload
├── project.md         repo-specific answers (the onboarding result)
├── workflow.json      names this workflow, so the installer can tell a refresh from a switch
├── resolve-tokens.sh  deterministically substitutes the repo-specific tokens (needs jq)
├── guidelines/        the main agent instructions
├── context/           working memory for the slice in flight
├── rules/             conventions several of this workflow's skills share
└── skills/            the conventions for each step of the loop
```

One more file lives alongside these once a repository is onboarded — `token-mapping.json` — but it
does not ship in the payload: the `onboarding` skill creates it once, per repository, and
`resolve-tokens.sh` reads it on every later refresh.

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

