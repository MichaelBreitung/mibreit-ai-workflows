# Architecture Notes

The contract for the **architecture notes** — the arc42 material that accumulates while the POC is
built, and that carries over almost verbatim when the repository moves to an architecture-driven loop.

Read this file whenever a decision, constraint, quality goal, shortcut, or domain term surfaces. Each
skill decides *when* to add an entry; this file decides *what an entry looks like*, so `vision-refine`,
`slice-plan`, `slice-build`, `slice-review`, and `harden` all produce the same shape.

The notes are documentation, not scratch: they live under `{{DOC_ROOT}}/architecture-notes/` and are
committed with the slice that produced them.

## The files

| File | arc42 target | ID prefix | Holds |
|---|---|---|---|
| `decisions.md` | §9 Architecture Decisions | `ADR-` | every choice that constrains how the solution may look |
| `constraints.md` | §2 Architecture Constraints | — | hard limits: platform, data, licensing, mandated or deliberately chosen technology |
| `quality-goals.md` | §10 Quality Requirements | `Q-` | the qualities the POC has to show, ranked |
| `technical-debt.md` | §11 Risks and Technical Debt | `TD-` | every shortcut the POC took, and the risk it leaves behind |
| `glossary.md` | §12 Glossary | — | domain terms, defined once |
| `strategy.md` | §4 Solution Strategy | — | the shape of the solution, written only once it stops moving |

Create a file when its first entry exists. An empty stub says "nothing decided here" less clearly than
an absent file does.

**Start every file with its target chapter**, so a later reader — including an agent that knows nothing
about this workflow — can place the content without being told:

```markdown
# Architecture Decisions

> arc42 target: §9 Architecture Decisions
```

## IDs and entry format

Apply `{{AGENT_ROOT}}/rules/architecture-doc-ids.md` directly: it owns the `ADR-`/`Q-`/`TD-` prefixes,
the level-4 heading that contains only the ID, the quality-goal table shape, and the never-renumber
rule. Two additions specific to the notes:

- **One prefix per file.** The stable-ID contract numbers per document, so keeping `ADR-` to
  `decisions.md` alone means an entry keeps its number when it moves into the arc42 document — every
  `see ADR-3` written during the POC still resolves afterwards.
- **Every entry carries a status line**, because a POC reverses decisions often:

  ```markdown
  #### ADR-3

  **Extraction runs in-process.** The demo has to run from one command, so the extractor is called
  directly instead of through a queue. Costs parallelism; revisit when a slice needs concurrent runs.

  **Status:** standing — slice `pdf-drop`
  ```

  Use `standing`, `superseded by ADR-7`, or `dropped — <reason>`. Name the slice that produced the
  entry, so the trace back to the code exists.

**On a reversal, mark the old entry and add a new one.** Never edit an entry into a different
decision: the pair is what tells the later architecture *why* the design moved.

For technical debt, record what the shortcut is, which slice took it, and what undoing it would take —
that third part is what makes the entry actionable after the handover:

```markdown
#### TD-2

Uploads are held in memory and lost on restart — taken by slice `pdf-drop` to skip storage setup.
Undoing it means choosing a blob store and a retention rule.

**Status:** standing
```

## What does not belong here

- **Context, building blocks, runtime, deployment, cross-cutting concepts** (arc42 §3, §5, §6, §7, §8).
  These are read off the code, and the code is rewritten by the next slice. They are surveyed once, at
  handover, from the POC that actually exists.
- **Learnings about the idea** — who the user is, what the POC must show, what turned out not to
  matter. Those belong in the vision document, which `vision-refine` owns.
- **File paths, class names, function names.** Write behaviour and responsibility at component level,
  in declarative present tense, so the entry can move into an arc42 document unedited.

## Which file does it go in?

| The round or slice produced… | File |
|---|---|
| "we go with X instead of Y" | `decisions.md` |
| "it has to run on Y / we may not send data to Z" | `constraints.md` |
| "it has to feel instant / survive a restart" | `quality-goals.md` |
| "this works for the demo only" | `technical-debt.md` |
| a term used with a specific meaning | `glossary.md` |
| "the system is basically a pipeline of A → B → C" | `strategy.md` |

A settled bet from the vision's **Open bets** resolves into exactly one of: a decision entry (decided),
a non-goal in the vision (dropped), or a technical-debt entry (shipped around).

When an item fits two files, pick the one whose arc42 chapter a reader would look in, and cross-refer
by ID from the other.
