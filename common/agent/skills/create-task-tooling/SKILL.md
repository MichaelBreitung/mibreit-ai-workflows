---
name: create-task-tooling
description:
  Scaffold or extend go-task (Taskfile.yaml) based task tooling for a repository — a root Taskfile
  with environment config and includes, plus split taskfiles for init, language tooling, tests,
  shared checks, and a build → upload → deploy pipeline whose stages are each optional and fit any
  artifact (container image, JS bundle, package, binary). Use when the user asks to create, add, or
  restructure Taskfiles, task automation, dev setup tasks, or release/deploy tasks.
---

# Create Task Tooling

Produces a `Taskfile.yaml` at the repository root and a `taskfiles/` folder of focused, included
taskfiles. The tooling uses the same entry points in every project — `task init:dev`,
`task <lang>:check`, `task test:<env>-<suite>`, `task <pipeline>:<env> VERSION=x.y.z` — while what
build, upload, and deploy actually do stays specific to each project.

## When to Activate

Use this skill when the user asks to:
- Create task tooling / Taskfiles for a repository.
- Add a task area (a language, tests, a release pipeline, a new environment) to existing Taskfiles.
- Restructure an existing Taskfile into the split layout below.

## Workflow

### Step 0 — Survey the repository

- Check for an existing `Taskfile.yaml` / `taskfiles/`. If present, extend it in place and keep its
  names; skip the scaffolding of files that already exist in Step 2.
- Find what the tooling has to drive: languages and their dependency files (`requirements.txt`,
  `pyproject.toml`, `package.json`, …), linters/formatters already configured, test folders, and
  build inputs (`Dockerfile`s, bundler configs, packaging configs).
- Find the existing release mechanics: CI files, scripts, README instructions. They show which
  pipeline stages exist and what each does.
- Find the trunk branch and the scratch directory (for temporary clones and build output); ask if
  unclear.

### Step 1 — Clarify the contract

Ask about every item you cannot derive, in one message:

- **Environments** — named targets (e.g. `dev`, `staging`, `prod`) and per environment the values
  tasks need (URLs, domains, registry paths, cluster contexts, …). `dev` is usually local.
- **Languages** — which get a tooling area (`python`, `node`, …) and which checks each runs
  (format, lint, typecheck).
- **Tests** — which suites run against which environments, and how they receive their target.
- **Pipeline** — for each stage, whether it exists and what it does:
  - **build** — produce versioned artifacts (container image, IIFE/ESM bundle, wheel, binary, …),
    per component if there are several.
  - **upload** — publish them (push to a registry, `gh release create` + assets, upload to a
    package index, copy to a bucket, …).
  - **deploy** — make an environment run the version (apply manifests, push to a GitOps repo, call a
    deploy hook, …). Often absent for libraries and web packages.
  Also ask what the area should be called: `deploy` when something gets deployed, `release` when the
  pipeline ends with publishing.
- **Secrets** — which credentials the tasks need; they go into `.env` (git-ignored) and nowhere else.
- **Release guards** — whether releases require a clean, up-to-date trunk and a version bump
  against a recorded version (latest tag, chart `appVersion`, `package.json`, `__version__`).

### Step 2 — Scaffold from `reference/`

Copy the templates you need and replace `example`/`EXAMPLE` names with the real areas, components,
environments, and variables:

```
Taskfile.yaml                          ← reference/Taskfile.yaml
taskfiles/
├── Common.Taskfile.yaml               ← reference/Common.Taskfile.yaml
├── Init.Taskfile.yaml                 ← reference/Init.Taskfile.yaml
├── <Lang>.Taskfile.yaml               ← reference/Python.Taskfile.yaml       (one per language)
├── <Lang>.<Sub>.Taskfile.yaml         ← reference/Python.Venv.Taskfile.yaml  (only if needed)
├── Test.Taskfile.yaml                 ← reference/Test.Taskfile.yaml
├── <Pipeline>.Taskfile.yaml           ← reference/Deploy.Taskfile.yaml       (orchestrator)
├── <Pipeline>.Build.Taskfile.yaml     ← reference/Deploy.Build.Taskfile.yaml
├── <Pipeline>.Upload.Taskfile.yaml    ← reference/Deploy.Upload.Taskfile.yaml (only if upload exists)
└── <Pipeline>.<Stage>.Taskfile.yaml   (further stages, e.g. Secrets, only if needed)
```

Leave out every area and stage the project does not have; never scaffold empty taskfiles. Make sure
`.env` and the scratch directory are git-ignored.

The templates mark their content in three ways:
- **Unmarked YAML** is the fixed structure — keep it.
- **`# >>> EXAMPLE … # <<< EXAMPLE`** blocks only illustrate a pattern (a component, an
  environment, an artifact type). Replace each with the project's real ones, or delete it. Carry over
  no example name, path, URL, or variable.
- **`# >>> OPTIONAL … # <<< OPTIONAL`** blocks apply only when the condition in the marker holds —
  keep or delete them, and remove the includes and calls that point at a deleted block.

Remove every marker comment before finishing; a remaining `>>>`/`<<<` or `example` name means the
scaffold is incomplete.

### Step 3 — Implement the tasks

- **Root** — global vars (trunk branch, scratch directory, one `<NAME>_CONFIG_MAP` with one entry per
  environment), `dotenv: ['.env']`, and one include per area.
- **Init** — `dev` writes the `.env` skeleton (all keys, secrets empty) and runs each dependency
  install.
- **Language** — `init`, `format`, `format-diff`, `lint`, `typecheck`, `check` (all checks, CI-safe,
  no modifications), and `check-git` (same checks limited to staged files, for pre-commit hooks).
- **Test** — one task per `<env>-<suite>`, passing the environment's values from the config map
  and forwarding `{{.CLI_ARGS}}`.
- **Common** — the guards (`check-version-format`, `check-repo-state`, `check-version-bump`) and one
  generic task per artifact operation (`build-image`, `upload-image`, `build-bundle`,
  `upload-gh-release`, …) taking everything as variables.
- **Pipeline** — one public `<env>` task requiring `VERSION`: guards as `deps`, then
  `build:<env>` → `upload:<env>` → the deploy step. Stage files expose one task per environment and
  fan out over components with `for:` into `internal:<component>` tasks that call the Common
  primitives.

### Step 4 — Verify

- `task --list` shows exactly the intended public tasks, each with a `desc`.
- `task init:dev` succeeds twice in a row; the second run skips the `.env` skeleton and the
  up-to-date installs.
- `task <lang>:check` runs on the current code.
- Run the build stage alone with a test version (`task <pipeline>:build:<env> VERSION=0.0.0`); do not
  run upload or deploy without the user's explicit go-ahead.
- `task <pipeline>:<env>` without `VERSION`, or with `VERSION=latest`, fails with the guard's message.

## Task Tooling Rules

**Layout and naming**
- One root `Taskfile.yaml`; every area lives in `taskfiles/<Area>.Taskfile.yaml`, sub-areas in
  `<Area>.<Sub>.Taskfile.yaml`.
- Include helper taskfiles (`Common`, and sub-areas included only to be called) with
  `internal: true`; include pipeline stages publicly so each stage can be run alone.
- Namespaces are lowercase nouns (`init`, `python`, `test`, `deploy`, `common`); task names are
  kebab-case, per-environment tasks are named after the environment.
- Helpers are named `internal:<name>` and set `internal: true`; every public task has a `desc`.

**Variables and environments**
- Build paths with `ref: joinPath .ROOT_DIR "<path>"`; never rely on the caller's working directory
  unless the task is explicitly about it (`.USER_WORKING_DIR`).
- Environment-specific values live in one config map in the root Taskfile and are selected with
  `{{.<MAP>.<env>.<KEY>}}` or `{{(get .<MAP> .ENVIRONMENT).<KEY>}}`; tasks never hardcode them.
- Restrict environment parameters with `requires: vars: - name: ENVIRONMENT enum: [...]`.
- Declare every input in `requires`; give optional inputs a `| default` in `vars`.

**Secrets**
- Secrets come from `.env` (loaded via `dotenv`) or are read back from the target system at task
  time; never write a secret value into a taskfile or commit it.
- The `.env` skeleton task lists every key with secrets empty and is guarded by `status: test -f`,
  so it never overwrites an existing file.
- Keep credentials out of command lines and URLs where the tool offers an alternative (credential
  helpers, `--password-stdin`, token env vars like `GH_TOKEN`).

**Pipeline**
- `VERSION` is required, `x.y.z`, and validated by `common:check-version-format` before anything is
  built; `latest` is never a release version.
- Build, upload, and deploy are separate stages so each can be run and debugged alone; the
  orchestrator only sequences them.
- Generic artifact operations live in Common and take all values as variables; stage files only
  bind them to components and environments.
- Temporary clones and build output go to the scratch directory and are removed by the task that
  created them.

**Idempotence and output**
- Use `status` for "already done" checks and `sources`/`generates` for up-to-date checks on installs
  and builds.
- Guard tasks use `preconditions` with a `msg` that says how to fix the problem, and `silent: true`.
- Quote commands that contain `: ` so YAML does not read them as maps.
- Keep commands short; move logic beyond a few lines into a script or util that the task calls.
