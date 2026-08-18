---
name: slice-plan
description:
  Cut the next slice out of the vision document — the thinnest change that demonstrates something new about the idea — and write it into the working memory before any code is touched. Use it to pick or plan the next slice, after a slice review closed the previous one, or when the developer describes what they want to see next.
---

# Slice Plan

Turn the next capability in the vision document into one **demonstrable slice**, recorded in
`{{AGENT_ROOT}}/context/current-slice.md` so `slice-build` can implement it without re-deriving intent.

**A slice is a demo, not a layer.** It runs end to end and produces something the developer can watch
happen. "Build the data model" is not a slice; "drop a PDF on the page and see three extracted fields"
is.

**Fake everything the demo does not show,** and write down what you faked. A deliberate,
recorded shortcut is how a POC stays fast; an unrecorded one is what makes the handover expensive.

## When to Activate

Use this skill when the user asks to:
- Plan, pick, or cut the next slice.
- Start the next step after `slice-review` closed a slice.
- Turn "I want to see X next" into a plan.

Implementing the slice is `slice-build`'s job; changing what the POC should prove is `vision-refine`'s.
This skill stops when the plan is written and confirmed.

---

## Step 0 — Load the context

- Read `{{AGENT_ROOT}}/project.md`: the vision document path, the trunk branch, the scratch directory,
  and the commands that build and run the project.
- Read the vision document: the ranked **Capabilities**, **What success looks like**, **Non-goals**,
  **Open bets**, and **Constraints**.
- Read `{{DOC_ROOT}}/architecture-notes/decisions.md` and `constraints.md` if they exist, so the plan
  follows what is already decided instead of quietly contradicting it.

If `project.md` still holds an `ONBOARD` marker, stop and offer the `onboarding` skill. If the vision
document does not exist or has no capabilities yet, stop and offer `vision-refine` — a slice cut from a
vision nobody confirmed demonstrates nothing.

## Step 1 — Check that nothing is in flight

Read `{{AGENT_ROOT}}/context/current-slice.md`:

- **The skeleton** → nothing is in flight; continue.
- **A slice with unfinished build-plan steps** → stop. Offer to resume it with `slice-build`, or to
  close it with `slice-review`. Never plan over an open slice: that file is the only record of what the
  running code was supposed to do.
- **A finished slice that was never reviewed** → offer `slice-review` first, so its learnings reach the
  vision before the next slice is cut.

## Step 2 — Choose what to demonstrate

Propose the next slice in one sentence — the highest-ranked capability the POC cannot show yet, plus
the demo it unlocks — and ask the developer to confirm or redirect. One question, with your candidate
already named, beats an open "what next?".

When an entry under **Open bets** blocks the choice, propose the cheapest slice that settles that bet
instead. Such a slice may be crude in every other respect as long as it answers the question.

## Step 3 — Cut it thin

Shrink the slice until it passes all of these:

- [ ] It produces **one** user-visible outcome.
- [ ] It runs end to end: there is a command or interaction that reaches the outcome and shows it.
- [ ] It adds no capability beyond the one chosen.
- [ ] Every dependency it needs either already exists or is faked deliberately.
- [ ] It fits one working session. If the build plan runs longer, cut again.
- [ ] It needs one demo, not two. Two demos are two slices.

Then name the fakes explicitly — hardcoded input, in-memory storage, no authentication, happy path
only, one file format, a single hardcoded user. Each one is a line in the plan, and becomes a
technical-debt entry when the slice ships.

## Step 4 — Write the slice into the working memory

**This is the first action of the slice, before any code is proposed.** Propose a change that fills
`{{AGENT_ROOT}}/context/current-slice.md`:

| Section | Holds |
|---|---|
| Header fields | slice name, capability it serves, branch, date |
| `## Demonstrates` | the demo script: what the developer runs, and what they see happen |
| `## Build plan` | checkbox steps, each ending in something runnable |
| `## Faking` | every deliberate shortcut, one line each |
| `## Open questions` | what must be answered, and which step it blocks |
| `## Decisions to take` | choices the build will force, with the options |

Presenting the plan in chat does not satisfy this step — only the proposed change does. A rough plan in
the file beats a polished plan in the conversation, because only the file survives a lost session.

## Step 5 — Record the decisions the plan already takes

A plan settles things: a language, a framework, a storage approach, where a boundary runs. Write each
one into `{{DOC_ROOT}}/architecture-notes/` now, exactly as `{{AGENT_ROOT}}/rules/architecture-notes.md`
prescribes — a decision entry with its status and this slice's name, a newly discovered hard limit as a
constraint. The reason for a choice is never clearer than in the moment it is made.

Leave a bet under **Open bets** in the vision until the slice actually settles it; `slice-review`
resolves it. Where the slice must depart from a standing decision, supersede that entry explicitly
rather than building against it silently.

## Step 6 — Confirm and hand over

- Present the demo script, the build plan, and the list of fakes, and get the developer's go-ahead.
- Recommend the branch: `slice/<slug>` off `{{TRUNK_BRANCH}}`, created by `slice-build` as its first
  action — or `{{TRUNK_BRANCH}}` itself when the developer wants a throwaway they will discard.
  Record the choice in the header fields.
- Name the next step: `slice-build`. Then stop — this skill proposes no product code.

---

## Slicing Rules

**Demo over structure** — plan the visible outcome first and let the structure follow. A step that
produces nothing runnable belongs inside another step, not on its own line.

**Vertical, always** — every slice touches whatever layers it needs to reach the outcome, however
thinly. Never plan a slice that only prepares for the next one.

**Fake deliberately** — a shortcut that is named in `## Faking` is a POC working as intended; an
unnamed one is a bug waiting for the handover.

**Respect what is decided** — follow the standing entries in the architecture notes, or supersede one
on purpose. Silently contradicting a decision costs the handover its credibility.

**Send vision questions back** — a slice that only makes sense if the vision changes is not a small
slice; it is a vision change. Hand it to `vision-refine`.
