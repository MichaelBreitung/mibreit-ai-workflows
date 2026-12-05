# Shared Workflow Payload

`common/agent/**` is installed into a target repository by `utils/onboard/onboarding.sh`, which
copies it *before* the selected workflow's own `agent/**`. Nothing outside `agent/` is ever shipped —
this file is for maintainers of this repository.

## What belongs here

Put a file in `common/agent/` when it

- names no workflow and no workflow-specific skill, and
- uses the fixed canonical root `.agents/` and its `AGENTS.md` guidelines file, plus
  `.agents/project.md`.

Keep it under `<workflow>/agent/` when it leans on that workflow's loop, on one of its skills, or on a
token only its `resolve-tokens.sh` resolves.

## Current contents

| Path | What it is |
|---|---|
| `agent/rules/mermaid-diagrams.md` | the Mermaid style contract, read directly by every skill that adds or edits a diagram |
| `agent/rules/architecture-doc-ids.md` | the stable-ID contract (`ADR-`/`Q-`/`TD-`) for arc42 items, read directly wherever those sections are created or edited |
| `agent/skills/skill-authoring/` | authoring a repository-specific skill inside a target repository |
| `agent/skills/kiss-text/` | trimming a chatty skill, README, or other doc down to what its audience needs |
| `agent/skills/create-api-tests/` | scaffolding pytest-based black-box API tests for HTTP services |
| `agent/skills/create-fastapi-middleware/` | scaffolding a FastAPI backend service with optional SQL and OIDC layers |
| `agent/skills/create-python-util/` | scaffolding an installable Python util/library/CLI package |
| `agent/skills/create-task-tooling/` | scaffolding and extending split go-task Taskfile tooling |

## Changing shared content

- A change here reaches **every** onboarded repository on its next run of the shared installer. Check which skills
  read the file — the workflows reference it by path — before renaming or restructuring it.
- Keep the relative path when moving a file between `common/agent/` and `<workflow>/agent/`. Both are
  flattened into the same agent root, so the move is invisible to target repositories — while a
  *renamed* relative path leaves the old copy behind in every repository already onboarded, because the
  installer never deletes.
- A workflow may deliberately override a shared file by shipping the same relative path under its own
  `agent/`. The overlay makes that silent, so the workflow names the override in its `README.md` and
  the overriding file says which shared file it replaces, and why.
- Prefer improving the shared file over forking it, and drop the workflow copy once the shared version
  covers the case.
