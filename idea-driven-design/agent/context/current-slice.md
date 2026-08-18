# Current Slice

> Skeleton — no slice is currently in flight. `slice-plan` overwrites this file when it cuts a slice,
> `slice-build` keeps it current while implementing, and `slice-review` resets it to this skeleton once
> the slice is closed. Omit sections that have nothing in them.
>
> See `INSTRUCTIONS.md` in this folder for how working memory is used, promoted, and scoped to a branch.

- **Slice:** —
- **Capability:** —
- **Branch:** —
- **Updated:** —

## Demonstrates

The demo script: what the developer runs, and what they see happen. One outcome, end to end.

## Build plan

- [ ] Step — what changes, ending in something runnable
- [ ] Step — what changes, ending in something runnable

## Faking

Every deliberate shortcut this slice takes. Each line becomes a technical-debt entry in
`{{DOC_ROOT}}/architecture-notes/technical-debt.md` when the slice ships.

- What is faked — what real would mean

## Open questions

Unanswered questions block the steps that depend on them. Keep them listed until answered.

- [ ] Question — why it matters / which step it blocks
- [x] Question — **Answer:** what the developer decided

## Decisions to take

Choices the build forces. Once taken, the entry moves to
`{{DOC_ROOT}}/architecture-notes/decisions.md` per `{{AGENT_ROOT}}/rules/architecture-notes.md`.

- Choice — options, and what each one costs

## Learned

What this slice taught about the idea. `slice-review` promotes these into the vision document's
`## Learnings` before closing the slice.

- What became clear, and what it changes
