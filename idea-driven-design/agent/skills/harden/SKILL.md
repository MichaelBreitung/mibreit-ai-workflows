---
name: harden
description:
  End the idea-driven loop by verifying the POC actually shows the idea, decide with the developer what survives and what gets deleted, make the architecture notes complete and honest, and leave the repository ready for an architecture-driven loop. Use it when a slice review concluded the POC is convincing, or when the developer wants to turn the prototype into a real project.
---

# Harden

Close the POC and leave it handover-ready. The output is a repository whose code carries only what
survives, whose architecture notes are complete enough to write the first architecture documentation
from, and whose developer knows what the options for a next loop are.

**Deleting is part of the deliverable.** A POC hands over *less* code than it accumulated. Scaffolding,
abandoned variants, and demo-only paths cost the next loop more than they ever saved this one.

**Write nothing that needs knowledge of this workflow.** The next loop discovers the notes by reading
the documentation root: each file marked with its arc42 target chapter, each entry carrying the stable ID
scheme. That is the whole handover protocol — keep it self-explanatory instead of adding a bespoke
handover artifact.

## When to Activate

Use this skill when the user asks to:
- Harden, graduate, or "make real" a POC that now shows the idea.
- Move the repository to an architecture-driven loop.
- Wrap up after `slice-review` recommended the handover.

Writing the arc42 documentation is not this skill's job — the architecture-driven workflow's
documentation skill owns the chapters, and reads the notes this skill completes.

---

## Step 0 — Confirm the POC is closed

- Read `{{AGENT_ROOT}}/context/current-slice.md`. It must be the skeleton: a slice in flight goes to
  `slice-build` or `slice-review` first.
- Confirm the working tree is clean and you are on `{{TRUNK_BRANCH}}`, with every slice branch merged or
  deliberately discarded.
- Read `{{AGENT_ROOT}}/project.md`, the vision document, and every file under
  `{{DOC_ROOT}}/architecture-notes/`.

## Step 1 — Verify the POC shows the idea

Run the success scene from the vision document, end to end, and check with the developer:

- [ ] The success scene runs and shows what the vision promises.
- [ ] Every capability that matters is marked as shown.
- [ ] No open bet still threatens the idea.

When one of these fails, stop. Recommend one more slice via `slice-plan`, or `vision-refine` when the
idea itself is still moving. Hardening is not a way to finish an unfinished POC.

## Step 2 — Decide what survives

Walk the repository with the developer — deployables, entry points, modules, scripts — and give every
part one verdict:

| Verdict | Meaning | What to do |
|---|---|---|
| **keep** | carries the idea and is worth building on | leave it; note anything about it worth knowing |
| **replace** | right responsibility, throwaway implementation | keep it running, and record a technical-debt entry saying what real would mean |
| **delete** | scaffolding, dead variant, demo-only path | delete it now, in this session |

Propose the deletions as changes and let the developer confirm each one. Record the outcome as the
solution shape in `strategy.md` (§4) and as technical-debt entries (§11) — not as a separate handover
document, so the next loop finds it in the chapter it belongs to.

## Step 3 — Make the notes complete and honest

This is the payload of the handover. Work through `{{DOC_ROOT}}/architecture-notes/` against the code
that now exists, applying `{{AGENT_ROOT}}/rules/architecture-notes.md` and
`{{AGENT_ROOT}}/rules/architecture-doc-ids.md`:

- [ ] Every shortcut still in the code has a technical-debt entry saying what undoing it would take.
- [ ] Every deleted shortcut's entry is marked resolved rather than removed.
- [ ] Every decision entry's status is current — `standing`, `superseded by …`, or `dropped — reason` —
      and none of them describes code that no longer exists.
- [ ] Constraints reflect the limits the POC actually hit, not the ones it feared.
- [ ] Quality goals are ranked, and each says how it would manifest.
- [ ] The glossary defines the terms the code uses, with the same words the code uses.
- [ ] `strategy.md` describes the shape the POC settled on, now that it has stopped moving.
- [ ] Each file opens with its `> arc42 target: §…` marker, and each prefix lives in exactly one file.

Where the notes and the code disagree, the code wins as *fact* and the note is corrected — but keep the
reasoning: supersede an entry instead of rewriting it.

## Step 4 — Fold the vision into what the notes carry

The vision document stays as it is — it is the record of what this POC set out to show. Move only what
the next loop needs to keep working:

- A capability that is planned but not built becomes a note in `strategy.md`, or the first ticket in the
  new loop — never an implied promise buried in the vision.
- A remaining open bet becomes a decision entry with status `dropped — unresolved` plus a technical-debt
  entry, or an explicit non-goal. Nothing carries over as an open question with no owner.

## Step 5 — Name the options, don't act on them

The repository is now handover-ready. Present what the developer can do next, and what each option
costs — then leave the choice to them. This skill installs nothing: the installers live in a clone of
the workflow collection, outside this repository, so switching is a step the developer takes there.

| Option | What it takes | What it means |
|---|---|---|
| Stay in this loop | nothing | The POC continues — more slices, or a second idea on top of the hardened base. |
| Move to the architecture-driven loop | run that workflow's `onboarding.sh` against this repository from a clone of the workflow collection, then its `onboarding` skill in a new session, then its documentation skill | The agent root is replaced: this loop's skills, `project.md` and resolved answers are backed up and gone, so the new loop is onboarded from scratch. Its documentation skill starts from the architecture notes. |
| Stop here | nothing | The notes stay as the record of what was built and what it cost. |

Two facts worth stating whichever way they lean:

- The architecture notes live under `{{DOC_ROOT}}/architecture-notes/`, not in the agent root, so they
  survive any change of workflow — that is what makes the handover possible at all.
- Committing everything now is worth doing regardless: an installer refuses a dirty agent root, and a
  clean tree is what makes the hardened state reviewable.

## Step 6 — Report and stop

Summarize: what survives, what was deleted, which technical debt any next loop inherits, and the options
from Step 5. Then stop — this skill wraps the POC up; it does not start, install, or choose the next loop.

---

## Hardening Rules

**Delete before documenting** — documenting code that should not survive is the most expensive mistake
available here.

**Never carry a fake silently** — a shortcut without a technical-debt entry is a trap for the next loop,
and the entry is worthless without what undoing it would take.

**Don't refactor here** — an improvement worth making becomes a technical-debt entry and, in the new
loop, a ticket. Rewriting in the last hour of a POC produces untested code nobody planned.

**Don't write arc42 chapters** — complete the notes; the other loop's documentation skill turns them into
documents, together with the code survey only it performs.

**Stop rather than paper over** — a POC that does not show its idea goes back to `slice-plan`, not
forward to a handover.
