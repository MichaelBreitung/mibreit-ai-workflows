---
name: slice-review
description:
  Close a slice by running its demo with the developer, capture what it taught, promote that into the vision document and the architecture notes, and reset the working memory. Use it after slice-build reports the demo runs, when a slice is abandoned, or when a slice was left open and the developer wants to move on.
---

# Slice Review

Close the slice: watch the demo, decide what it taught, move everything durable into the vision
document and the architecture notes, and reset the working memory so the next slice starts clean.

**Review the idea, not the code.** The subject is what the demo showed and what it changes about the
idea. Prototype code earns a code review when `harden` decides it survives — reviewing it now spends
effort on lines the next slice may delete.

**Nothing durable stays in the working memory.** Whatever is worth keeping is promoted here; the file
then goes back to the skeleton. What was not promoted is lost, and that is what forces the promotion.

## When to Activate

Use this skill when the user asks to:
- Review, demo, or close the slice `slice-build` finished.
- Capture what a slice taught ("what did we learn?").
- Abandon a slice that turned out to be a dead end — it still gets closed, and its learnings kept.
- Wrap up a slice that was left open so the next one can start.

---

## Step 0 — Load what is being closed

- Read `{{AGENT_ROOT}}/context/current-slice.md`. If it is the skeleton, there is nothing to review —
  say so and offer `slice-plan`.
- Read `{{AGENT_ROOT}}/project.md` for the run commands and the vision document path, the vision
  document itself, and the existing files under `{{DOC_ROOT}}/architecture-notes/`.

## Step 1 — Run the demo with the developer

Run the demo script in `## Demonstrates` exactly as written, and let the developer watch it.

- **It runs as promised** → continue.
- **It does not run** → this is not a review yet. Hand back to `slice-build`.
- **It runs, but shows something other than what was promised** → note the difference; if the promise
  itself was wrong, hand the re-cut to `slice-plan`.

## Step 2 — Ask the three questions that decide the next slice

Keep this to a short conversation, and record the developer's own words rather than a report:

| Question | What the answer changes |
|---|---|
| Did it show what we hoped it would? | the capability's wording or rank in the vision |
| What surprised us? | a `## Learnings` entry, sometimes a new non-goal |
| Would a user actually care about this? | whether the capability stays in the POC at all |

## Step 3 — Promote into the vision document

- Add a `## Learnings` entry at the top, newest first: one or two lines naming the slice, what it
  showed, and what it changes.
- Mark the demonstrated capability as shown (`— shown by slice <name>`), and re-rank the remaining
  capabilities when the answers moved them.
- Add a `## Non-goals` entry for anything the slice ruled out, with the reason. Killing an option is a
  result, not a failure.
- Resolve every `> ⚠️ open:` bet the slice settled into exactly one of a decision entry (decided), a
  non-goal (dropped), or a technical-debt entry (shipped around), then remove it from **Open bets**.
- When the slice invalidated the idea rather than informing it, stop here and hand over to
  `vision-refine`. Rewriting the vision is not this skill's job.

## Step 4 — Promote into the architecture notes

Write what is still only in the working memory into `{{DOC_ROOT}}/architecture-notes/`, exactly as
`{{AGENT_ROOT}}/rules/architecture-notes.md` prescribes:

| From the working memory | To |
|---|---|
| a `## Faking` line that is still true of the code | a technical-debt entry, naming this slice |
| a decision taken while building and not yet written down | a decision entry, with its status |
| a limit the slice ran into | `constraints.md` |
| a term the slice introduced | `glossary.md` |
| the solution shape, once it stopped moving | `strategy.md` |

- Skip what `slice-build` already recorded — the notes are appended to, never duplicated.
- Drop a fake from the list only if the code no longer fakes it. A shortcut that survived the slice is
  exactly the debt the later architecture has to know about.
- Where the code now contradicts a standing entry, supersede that entry and add the new one instead of
  editing the old one.

## Step 5 — Reset and commit

- Reset `{{AGENT_ROOT}}/context/current-slice.md` to the shipped skeleton, and commit that reset **last**
  — so the merged branch carries no working memory and `{{TRUNK_BRANCH}}` never has a slice in flight.
- Recommend merging the slice branch into `{{TRUNK_BRANCH}}`; for an abandoned slice, recommend
  discarding the branch — the promotions from Steps 3 and 4 are what survives it.

## Step 6 — Name what comes next

Recommend exactly one:

- **`slice-plan`** — the next capability is clear and the vision still holds.
- **`vision-refine`** — the answers in Step 2 moved the idea itself.
- **`harden`** — the POC now shows the idea. Propose this when the success scene in the vision is
  reachable end to end, every capability that matters is demonstrated, and no open bet still threatens
  the idea.

Then stop. Cutting the next slice happens in `slice-plan`, with a clean working memory.

---

## Review Rules

**Judge the demo, not the diff** — an independent code review belongs to the architecture-driven loop
this workflow hands over to, not to a POC slice.

**One or two lines per learning** — the vision document stays about a page. Long analysis goes to
`{{SCRATCH_DIR}}`; only the conclusion is promoted.

**Close an abandoned slice properly** — a slice that ruled an option out was cheap and useful. Record
what it ruled out as a non-goal, promote its notes, reset the memory.

**Never rewrite history in the notes** — supersede or mark resolved, as the notes rules prescribe, so
the reasoning behind a change survives.

**Close before opening** — this skill ends with a recommendation, never with a new plan.
