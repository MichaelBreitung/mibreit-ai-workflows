---
name: slice-build
description:
  Implement the slice recorded in the working memory until its demo actually runs, prototype-grade, recording every shortcut as technical debt along the way. Use it to build or resume the current slice, or when the developer asks to make the planned demo work.
---

# Slice Build

Make the demo in `{{AGENT_ROOT}}/context/current-slice.md` happen — end to end, on real input, in one
session.

**The demo is the definition of done.** `## Demonstrates` decides what ships in this slice. Code that
does not serve that demo is out of scope, however tempting it looks.

**Working beats complete.** Choose the version you can throw away: hardcode, inline, keep it in one
file. Then write the shortcut down, in `## Faking` and as a technical-debt entry — a recorded shortcut
is the POC working as designed; an unrecorded one is what makes the handover expensive.

## When to Activate

Use this skill when the user asks to:
- Build or implement the current slice.
- Resume a slice that is partly built.
- "Make the demo work" for the slice that `slice-plan` cut.

Cutting or re-scoping a slice is `slice-plan`'s job, demonstrating and closing it is `slice-review`'s,
and changing what the POC must prove is `vision-refine`'s.

---

## Step 0 — Load the plan

- Read `{{AGENT_ROOT}}/context/current-slice.md`. It is the plan; it was already confirmed with the
  developer in `slice-plan`, so do not re-present it for approval.
  - **The skeleton** → stop and offer `slice-plan`. Never build from a slice that was never cut.
  - **A different slice than the one you were asked about** → you are probably on the wrong branch.
    Stop and check with the developer before touching the file.
  - **A slice with unticked steps** → resume from the first unticked step; do not restart it.
- Read `{{AGENT_ROOT}}/project.md` for the build, test, and run commands, and
  `{{AGENT_ROOT}}/{{GUIDELINES_FILE}}` for the coding rules that apply.
- Read `{{DOC_ROOT}}/architecture-notes/decisions.md` and `constraints.md`, so the implementation
  follows the standing entries instead of quietly departing from them.

## Step 1 — Put the branch in place

- Create the branch named in the header off `{{TRUNK_BRANCH}}` (`slice/<slug>`), unless the header says
  the developer wants the slice on `{{TRUNK_BRANCH}}` itself.
- Record the branch you are actually on (`git rev-parse --abbrev-ref HEAD`) in the header fields, and
  commit the working memory before the first code change, so the plan travels with the branch it
  describes.

## Step 2 — Clear what blocks the first step

- **Open questions:** ask the ones that block a build-plan step, in one round, and propose each
  answer back into `## Open questions` as it arrives. Leave the questions that block later steps for
  when you reach them.
- **Decisions to take:** settle each one you need now, write it into
  `{{DOC_ROOT}}/architecture-notes/decisions.md` as `{{AGENT_ROOT}}/rules/architecture-notes.md`
  prescribes, and remove it from the list in the working memory.
- Ask nothing the plan already answers. The developer confirmed this slice once; re-litigating it here
  spends the session the slice was supposed to use.

## Step 3 — Build the plan, one runnable step at a time

Work the build plan top to bottom:

1. Propose the change for one file, then move on only once it is addressed.
2. Run the command from `project.md` that shows the step worked.
3. Tick the step in `{{AGENT_ROOT}}/context/current-slice.md` and commit the memory update with the
   code step it describes.

Keep the demo reachable at every tick. A step that leaves nothing runnable is two half-steps — split it,
or fold it into the next one.

When a step turns out to be wrong, correct the plan in the working memory first and say what changed,
then build the corrected step. When the *demo itself* turns out to be unreachable, stop and hand back to
`slice-plan` rather than demonstrating something else.

## Step 4 — Record while you build, not afterwards

| What happened | Where it goes |
|---|---|
| a shortcut taken | `## Faking` line, plus a technical-debt entry in `{{DOC_ROOT}}/architecture-notes/technical-debt.md` |
| a choice the code forced | a decision entry in `{{DOC_ROOT}}/architecture-notes/decisions.md`, with this slice's name |
| a hard limit discovered | `constraints.md` |
| something learned about the idea | `## Learned` in the working memory, for `slice-review` to promote |
| an idea for a new capability | `## Learned`, as a note for `vision-refine` — never built here |

Update these when state actually changes, not after every tool call. Nothing stays only in the
conversation: a compacted or restarted session inherits the files and nothing else.

## Step 5 — Run the demo

Run the demo script in `## Demonstrates` exactly as written, end to end, on input a developer would use.
The slice is done when that script produces what it promises — not when the code looks finished.

If the demo holds only in a narrower form, agree the narrowing with the developer and update
`## Demonstrates` to what actually runs, so `slice-review` reviews the truth.

## Step 6 — Hand over

Report what runs, and list what the slice left behind: the fakes, the new technical-debt entries, the
decisions recorded, and any question still open. Then recommend `slice-review`, and stop.

Leave the working memory filled in — `slice-review` promotes its `## Learned` section and resets the
file. Clearing it here would drop the only record of what this slice actually did.

---

## Build Rules

**Prototype-grade on purpose** — pick the simplest thing that makes the demo happen, and prefer the
option that is cheapest to delete. Structure earns its place after the idea is proven, not before.

**Scope is the demo** — note anything outside it in `## Learned` and move on. A slice that grows while
being built stops being a slice.

**Test where a test is the fastest way to see the outcome** — a script or test that drives the demo pays
for itself; broad unit coverage does not belong in a POC slice. `harden` decides later what deserves
real tests.

**Style still applies** — follow `{{AGENT_ROOT}}/{{GUIDELINES_FILE}}` and any repository-specific rules
in `project.md`. Prototype-grade is about scope and polish, never about writing code nobody can read.

**Respect the standing entries** — follow the architecture notes, or supersede an entry explicitly when
the slice needs to depart from it.

**Leave nothing only in chat** — plan ticks, answers, decisions, fakes, and learnings all live in files
by the end of the step that produced them.
