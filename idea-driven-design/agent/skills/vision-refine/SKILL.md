---
name: vision-refine
description:
  Turn the rough idea captured during onboarding into the vision document the idea-driven loop builds on, through an interview and, where the direction is still open, a brainstorming session. Use it right after onboarding, whenever the idea moves, or when a slice review changed what the POC should prove.
---

# Vision Refine

Produce and evolve the vision document — the single source of truth for **what this POC has to show**.
Everything else in this workflow reads it: `slice-plan` cuts slices out of it, `slice-review` feeds
learnings back into it, `harden` uses it to decide what survives the POC.

**The developer owns the idea; you sharpen it.** Bring proposals, alternatives, and the questions that
expose a gap — then write down what the developer chose, not what you would have chosen.

**Stay above the solution — and capture what it nevertheless decides.** The vision document says what
the POC demonstrates and for whom; structure and components stay with `slice-build`. When a round
settles a technology, a hard limit, or a term, record it in the architecture notes (Step 3) — not in
the vision document, and not only in the conversation, because that is the material the architecture
documentation is built from once the POC holds.

## When to Activate

Use this skill when the user asks to:
- Flesh out the idea after `onboarding` recorded the rough sketch.
- Rework, sharpen, or re-scope the vision because the direction changed.
- Brainstorm where the POC should go when the next slice is unclear.
- Fold what a slice taught back into the vision (handed over by `slice-review`).

Cutting the next slice is `slice-plan`'s job — this skill stops at the vision document.

---

## Step 0 — Load the context

- Read `{{AGENT_ROOT}}/project.md`: the **Vision / Idea** sketch, the **Vision document** path, the
  documentation root, and the scratch directory.
- If `project.md` still contains an `ONBOARD` marker or a `{{` placeholder, stop and say the
  repository is not onboarded, and offer the `onboarding` skill.
- If the **Vision document** row is empty, propose `{{DOC_ROOT}}/vision.md`, and record the confirmed
  path in `project.md` at Step 5.
- Read the vision document if it exists. An existing document is refined, never rewritten from
  scratch: keep the wording the developer already approved and change what they ask you to change.

## Step 1 — Establish where the idea stands

Say back, in three or four lines, what you understand the idea to be, and name the two or three
biggest gaps you see in it. Then ask which gap to work on first.

Read the codebase only far enough to know what already exists (one listing of the repository root, and
the manifests it points at). The vision is about intent, not about the current code.

## Step 2 — Interview and brainstorm, one theme per round

Work in short rounds. Each round covers **one** theme, asks at most three questions, and ends with the
document updated. Cover these themes, in this order, skipping any the developer has already settled:

| Theme | What the round has to produce |
|---|---|
| The idea | one paragraph a stranger understands, naming what is new about it |
| Users and pain | who has the problem today, and what they do instead |
| Demonstration | the single scene that would convince a sceptic the idea works |
| Capabilities | the few capabilities that carry the demonstration, ranked |
| Non-goals | what the POC deliberately does not do |
| Bets | the assumptions that would sink the idea if they turned out false |
| Constraints | hard limits: platform, data, tooling the developer wants to use |

When the developer is unsure, switch from asking to proposing: offer two or three concrete,
clearly-labelled alternatives with one line of consequence each, and ask them to pick, combine, or
reject. Record a rejected direction under **Non-goals** with the reason — it stops the same question
from coming back three slices later.

Where an answer would take a spike to settle, write it under **Bets** as `> ⚠️ open: <question>` and
carry on. Do not resolve it by writing code here.

## Step 3 — Write down what the round produced

A round produces two kinds of output, and they are written to different places:

| Output | Goes to |
|---|---|
| a learning about the **idea** — who it is for, what it has to show | the vision document |
| a decision, constraint, quality goal, or term about the **solution** | the architecture notes |

### The vision document

Propose the updated vision document as a change at the end of each round, so no round is lost
if the session ends. The document is expected to read rough until Step 4 — an accepted paragraph that
exists beats a polished one that is still in the conversation.

Use these sections, in this order:

| Section | Holds |
|---|---|
| `# Vision: <name>` | the one-paragraph idea |
| `## Who it is for` | users, their situation today, the pain |
| `## What success looks like` | the demonstration scene, as something you can run |
| `## Capabilities` | a ranked list, one line each, phrased as user-visible outcomes |
| `## Non-goals` | out of scope for the POC, each with its reason |
| `## Open bets` | assumptions still to be tested, each as `> ⚠️ open: …` |
| `## Constraints` | hard limits the slices have to respect |
| `## Learnings` | appended by `slice-review`, newest first — leave the heading in place |

Add a diagram only where it explains the idea faster than prose, and then follow
`{{AGENT_ROOT}}/rules/mermaid-diagrams.md`, which owns the style and palette.

Keep drafts, discarded variants, and pasted research in `{{SCRATCH_DIR}}` — the vision document itself
holds only what the developer confirmed.

### The architecture notes

Refining a vision decides more than the vision: it settles technology the developer insists on, limits
the POC has to respect, and terms the domain needs. Those never enter the vision document — write them
into `{{DOC_ROOT}}/architecture-notes/` exactly as `{{AGENT_ROOT}}/rules/architecture-notes.md`
prescribes, in the same round they came up, because they carry over into the architecture documentation
once the POC holds.

- A settled direction becomes a decision entry; a hard limit a constraint; "it has to feel instant" a
  quality goal; a newly defined term a glossary entry.
- Resolve every `> ⚠️ open:` bet the round settled into a decision entry, a non-goal, or a
  technical-debt entry — then drop it from **Open bets**.
- Where the vision needs to lean on a decision, reference it by ID (`see ADR-3`) instead of repeating
  it, so the vision stays intent-only and one page long.
- When a round reverses an earlier decision, mark that entry superseded and add the new one; the pair
  is what explains the change later.

## Step 4 — Converge

Read the document back to the developer and check it together:

- [ ] The idea paragraph stands on its own, without the conversation around it.
- [ ] The success scene is something you could actually demonstrate, not a quality attribute.
- [ ] Every capability is small enough that `slice-plan` can cut a demonstrable slice from it.
- [ ] Non-goals name what a reader would otherwise expect to be in scope.
- [ ] Each open bet says what would settle it.
- [ ] Nothing in the document prescribes a component, a layer, or a class.
- [ ] Every solution-level decision this session produced exists as an entry in the architecture
      notes, with a status line and the slice or session that produced it.
- [ ] No bet was silently dropped: each one is decided, listed as a non-goal, or still open.

Stay in this step until the developer says the vision holds. When they ask for another direction, go
back to Step 2 rather than editing around the objection.

## Step 5 — Sync `project.md` and hand over

- Update the **Vision / Idea** section of `{{AGENT_ROOT}}/project.md` so its two or three sentences
  match the document, and fill the **Vision document** row with the confirmed path. `project.md` is
  what other skills read first; a stale summary there sends them to the wrong idea.
- Recommend committing the vision document and `project.md` together.
- Name the next step: `slice-plan`, to cut the first slice out of the top-ranked capability. Then stop
  — this skill does not plan or build.

---

## Writing Rules

**Write intent, not design** — state what the POC shows and why it matters. A sentence naming a
framework, a service, or a file belongs in the slice, not in the vision.

**One claim per line, present tense** — "The user drops a file and sees the extracted fields", not
"The system will be able to process uploads".

**Mark what is not decided** — `> ⚠️ open: <question>` in **Open bets**. An unanswered question stays
visible instead of being smoothed into a plausible sentence.

**Keep it to about a page** — the vision is read before every slice. When it grows past that, move
detail into the capability it belongs to, or drop it as a non-goal.

**Prefer subtraction** — a POC gets sharper by removing capabilities. When the developer adds one, ask
which one it replaces.
