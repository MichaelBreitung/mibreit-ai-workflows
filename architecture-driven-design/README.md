# Architecture-Driven Design

A portable, agent-agnostic instruction set that puts a repository on an architecture-driven
development loop: the architecture documentation is the single source of truth, every change comes
from a ticket, and the docs are reconciled before a branch merges.

The workflow is designed for a repository whose implementation is guided by deliberate design:
boundaries, contracts, quality goals, and known technical debt live in architecture documentation, and
code changes are derived from scoped work items rather than accumulated informally. The same loop makes
documentation maintenance part of delivery, so a change that affects a documented decision or contract
cannot be merged without reconciling it.

Installation, refresh, and payload conventions are described in the [root README](../README.md).
Everything in this workflow is generic; the only repository-specific file is `agent/project.md`, which
onboarding fills in.

## The loop

1. **Document** — architecture docs record the intended design, the decisions behind it, and known
   technical debt. Use `architecture-create` for a repository that has no architecture docs yet, and
   `architecture-update` for later doc work.
2. **Derive tickets** — capture features, design decisions, and technical debt as scoped tickets with
   `ticket-draft`.
3. **Implement** — code fulfils a ticket and stays consistent with the documented design. Use
   `ticket-solve` for the implementation and reconciliation steps.
4. **Reconcile** — after each change, update the affected docs so docs and code never drift.
5. **Review** — before a feature branch merges, run `final-review` in a clean-slate agent session: diff
   the branch against the trunk and check it against the ticket's acceptance criteria and documented
   design.

`ticket-solve` combines implementation and reconciliation in one guided step. `mermaid-fix` is a small
helper for applying the shared diagram style to architecture diagrams.

While a ticket is in flight, `agent/context/current-feature.md` records its working memory — build
plan, open questions, provisional decisions, and flagged findings. It lets a fresh or compacted session
resume mid-feature, and is reconciled and reset before the branch merges. The main guidelines and each
skill define the detailed rules for these steps.

## Shared Skills Installed With This Workflow

Every install also includes the shared skills from `common/agent/skills/`.
Notable creation/scaffolding skills are `create-api-tests`, `create-fastapi-middleware`,
`create-python-util`, and `create-task-tooling`, alongside utility skills such as
`skill-authoring` and `kiss-text`.

## Handover from idea-driven design

A repository that starts in [`idea-driven-design`](../idea-driven-design/README.md) can move here once
its POC is concrete enough to architect. This workflow does not depend on the previous one: it
discovers design material under the documentation root, maps it to the architecture structure, and
keeps stable IDs where they already exist.
