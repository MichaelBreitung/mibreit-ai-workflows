# Agent Working Memory

`{{AGENT_ROOT}}/context/` is the agent's **working memory** for the slice currently in flight. It is
**committed to the slice branch**, so the memory travels with the code it describes: checking out a
branch restores that slice's state, and switching branches switches memory. Working memory is scratch
state for one branch — never a deliverable that reaches `{{TRUNK_BRANCH}}`.

Its purpose is recovery. When a session is compacted, restarted, or handed to another agent mid-slice,
reading `current-slice.md` must be enough to know what the slice demonstrates, how far it got, what it
fakes, and what is still unanswered — without re-deriving it from the vision document, the diff, and
chat history.

It is not the scratch directory. Throwaway output — drafts, generated reports, pasted research — belongs
in the scratch directory named in `{{AGENT_ROOT}}/project.md`, which is git-ignored. Working memory is
committed, and stays short.

## Relation to the Sources of Truth

Two documents outlive the slice; working memory does not compete with either:

| | the vision document | `{{DOC_ROOT}}/architecture-notes/` | `{{AGENT_ROOT}}/context/` |
|---|---|---|---|
| Scope | what the POC has to show | the arc42 material decided so far | one slice in flight |
| Lifetime | permanent, lives on `{{TRUNK_BRANCH}}` | permanent, lives on `{{TRUNK_BRANCH}}` | one slice branch, cleared before merge |
| Content | idea, capabilities, non-goals, open bets, learnings | decisions, constraints, quality goals, technical debt, glossary, strategy | demo script, build plan, fakes, open questions, what the slice taught |

Everything in working memory is **provisional**. It becomes durable only when it is promoted:

- what the slice taught about the idea → the vision document's `## Learnings`, and a re-ranked or
  retired capability where the answer moved one
- a decision, constraint, quality goal, or domain term → the matching file under
  `{{DOC_ROOT}}/architecture-notes/`, per `{{AGENT_ROOT}}/rules/architecture-notes.md`
- a shortcut that is still in the code → a technical-debt entry, naming the slice that took it
- an idea for a new capability → the vision document, via `vision-refine`

If it is still only in `current-slice.md` when the branch merges, it is lost. That is intended: the file
is a staging area, and clearing it forces the promotion.

## Branch Scoping

**Invariant: `{{TRUNK_BRANCH}}` never has a slice in flight.** On `{{TRUNK_BRANCH}}`, `current-slice.md`
is always the skeleton. Two things follow from it:

- **It is the merge gate.** Resetting the file is the last commit on a slice branch, after `slice-review`
  has promoted everything worth keeping. A branch whose working memory is still filled in is by
  definition not ready to merge — the promotion hasn't happened yet.
- **It keeps the file conflict-free.** Every branch starts from a skeleton and lands a skeleton, so
  parallel slices never contend over the same lines. Merging or rebasing `{{TRUNK_BRANCH}}` into a branch
  brings only the skeleton: keep the branch's version. A real conflict in this file means an uncleared
  branch was merged — fix that, don't resolve it by hand.

Never copy or merge another branch's context in. If `current-slice.md` names a slice other than the one
you were asked to work on, treat it as a signal that you are on the wrong branch — stop and check with
the developer before overwriting it.

A slice may also be **abandoned**: promote its learnings and notes first, then discard the branch. What
the slice ruled out is the result worth keeping; the code is not.

**Commit it.** Commit the working-memory update together with the code step it describes (or as a small
`chore(context)` commit). Uncommitted memory does not survive a branch switch, which defeats the purpose.

## Files

- `INSTRUCTIONS.md` — this file. How working memory is used. Permanent, lives on `{{TRUNK_BRANCH}}`.
- `current-slice.md` — the slice in flight on this branch. Skeleton on `{{TRUNK_BRANCH}}` and on any
  branch that hasn't started building.

Both files are generic. An onboarding script must **never overwrite a filled-in `current-slice.md`**:
that would destroy the working memory of a slice in flight.

## Lifecycle

Working memory is written and read by three skills, one per step of the loop:

1. **Cut** — `slice-plan` writes the file **before any code exists**: the demo script, the build plan,
   the fakes, the open questions, and the decisions the build will force. A plan presented in chat does
   not count. The developer confirms it once, here, which is why later steps do not re-ask for approval.
   - Skeleton → fill it in with the new slice.
   - A slice with unticked steps → resume it with `slice-build`; do not plan over it.
   - A finished but unreviewed slice → close it with `slice-review` first.
2. **Build** — `slice-build` keeps it current: tick each plan step as it lands, write answers back beside
   their questions, add every shortcut to `## Faking`, and record what the slice teaches in `## Learned`.
   Update it when state actually changes, not after every tool call, and narrow `## Demonstrates` if the
   demo turns out to be reachable only in a smaller form.
3. **Review & clear** — `slice-review` promotes the file's content into the vision document and the
   architecture notes, then resets it to the skeleton and commits that reset last.
   `git diff {{TRUNK_BRANCH}}...HEAD -- {{AGENT_ROOT}}/context/` coming back empty is the proof that this
   step is done.

## Rules

- **Keep it short.** A demo script, a plan, fakes, open questions, learnings. No transcripts, no diffs,
  no pasted code, no copy of the vision document.
- **Record state, not narration.** "Chose in-memory storage to skip setup — TD-2" is memory; "explored
  the extractor" is noise.
- **Open questions stay visible.** An unanswered question is never silently resolved by assumption; it
  stays listed until the developer answers it.
- **A fake leaves `## Faking` only when the code stops faking it.** Dropping the line instead is how a
  shortcut becomes an invisible defect at handover.
- **Never cite it as authority.** Quote the vision document for what the POC must show, and the
  architecture notes for what has been decided. Working memory only says what *this* slice is doing now.
