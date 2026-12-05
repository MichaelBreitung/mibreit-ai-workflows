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

## Installing it into a repository

See the [root README.md](../README.md).

## Development loop

The detailed instructions live in [`agent/AGENTS.md`](./agent/AGENTS.md). Its
skills cover the full arc:

| Skill | Use for |
|---|---|
| `vision-refine` | clarify and sharpen the vision document |
| `slice-plan` | choose the next thin, demonstrable slice |
| `slice-build` | implement the slice while recording architecture notes |
| `slice-review` | review the result against the slice's intent |
| `harden` | close out a concrete-enough POC and prepare the handover |

## Shared Skills Installed With This Workflow

Every install also includes the shared skills from `common/agent/skills/`.
Notable creation/scaffolding skills are `create-api-tests`, `create-fastapi-middleware`,
`create-python-util`, and `create-task-tooling`, alongside utility skills such as
`skill-authoring` and `kiss-text`.

## Handover to architecture-driven design

Once the repeated execution of the loop has led to a POC, the architecture notes created alongside it
can be used together with the generated code to hand over to `architecture-driven-design`.

While the vision is refined and slices are built within the loop,
every decision, constraint, quality goal, shortcut, and domain term is appended to
`{{DOC_ROOT}}/architecture-notes/` — one file per arc42 chapter that code cannot reveal (§2, §4, §9,
§10, §11, §12). The code-derived chapters are deliberately absent: they are surveyed from the POC that
actually exists at handover time, not from code the next slice rewrites.

**The dependency runs one way.** `architecture-driven-design` knows nothing about this workflow. Its
`architecture-create` skill discovers written design material under the documentation root, maps each
item to its arc42 section, and keeps the IDs it finds.
