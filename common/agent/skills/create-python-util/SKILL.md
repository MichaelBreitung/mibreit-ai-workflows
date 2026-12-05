---
name: create-python-util
description:
  Scaffold a new Python util — a standalone, pip-installable package with an optional CLI that runs in
  any Python environment (host interpreter or virtual env) — or add a command to an existing one. Use
  when the user asks to create or scaffold a Python util, helper package, client library, or
  command-line tool.
---

# Create Python Util

Produces an installable Python package next to the project's existing utils, with hatchling
packaging, a `src/` layout, a typed public API, console-script entry points, and tests.

## When to Activate

Use this skill when the user asks to:
- Create or scaffold a new Python util, library, client, or CLI tool.
- Add a new command to an existing Python util.

## Workflow

### Step 0 — Locate the utils and tests directories

- Find the directory holding the existing Python utils (folders containing a `pyproject.toml` with a
  `src/<package>/` tree). Create the new util as a sibling there.
- Find where util tests live (a shared test folder or a `tests/` folder per util) and put the new
  tests in the same place.
- If either cannot be found, ask the user, then continue.
- Open one or two existing utils and adopt their logger name, author entry, and dependency style in
  place of the placeholders in `reference/`.

### Step 1 — Clarify the contract

Collect every item you cannot derive from the request and ask about all of them in one message:

- **Package name** — `snake_case`.
- **Purpose** — one sentence; it becomes the `description` in `pyproject.toml`.
- **Commands** — hyphenated command names and what each does. A util may expose none (library only).
- **Public API** — the classes/functions other code imports from the package.
- **Configuration** — which values come from environment variables, which are secrets.
- **Dependencies** — third-party packages and sibling utils it builds on.
- **Sync or async** — async when the work is I/O-bound (HTTP, many files), sync otherwise.

### Step 2 — Scaffold from `reference/`

Copy the templates in `reference/` into the target layout and replace `example_util` /
`example-util` / `Example` / `EXAMPLE_` with the real package name, command name, class prefix, and
environment variable prefix.

```
<utils-dir>/<package_name>/
├── pyproject.toml          ← reference/pyproject.toml
└── src/<package_name>/
    ├── __init__.py         ← reference/__init__.py
    ├── __main__.py         ← reference/__main__.py        (only if the util has a CLI)
    ├── <name>_client.py    ← reference/example_client.py  (the logic; one concern per module)
    ├── errors.py           ← reference/errors.py
    ├── logger.py           ← reference/logger.py
    ├── types.py            ← reference/types.py
    └── py.typed            ← reference/py.typed           (empty marker file)
<tests-dir>/<package_name>_<topic>_test.py  ← reference/example_util_test.py
```

The templates mark their content in three ways:
- **Unmarked code** is the fixed structure — keep it.
- **`# >>> EXAMPLE … # <<< EXAMPLE`** blocks only illustrate a pattern. Replace each with the util's
  real defaults, arguments, models, and logic from Step 1, or delete it. Carry over no example
  argument, default, or env var.
- **`# >>> OPTIONAL … # <<< OPTIONAL`** blocks apply only when the condition in the marker holds —
  keep or delete them, and remove the code that depends on a deleted block (e.g. `close()` when the
  HTTP client goes).

The templates are async. For a sync util, make `_main()` and the client methods plain functions,
call `_main()` directly from `main()`, and drop `asyncio` from the code and the tests.

Remove every marker comment before finishing; a remaining `>>>`/`<<<`, `Example`, or `EXAMPLE_`
name means the scaffold is incomplete.

### Step 3 — Implement

- Put the logic in focused modules; keep `__main__.py` limited to argument parsing, wiring, and
  user-facing output.
- For every additional command, add a module with its own `main()` and register it under
  `[project.scripts]`.
- Export the public API from `__init__.py` and list it in `__all__`.
- Test the public API: one test file per topic, plain `test_*` functions, and no network access.

### Step 4 — Verify

- Install the util editable into the active environment: `pip install -e <utils-dir>/<package_name>`.
- Run every registered command with `--help` and confirm it starts.
- Run the new tests with `pytest <tests-dir>/<package_name>_*_test.py`.
- Run the project's linter/formatter on the new files if the project configures one.

## Util Rules

**Packaging**
- Build backend is `hatchling`; the version is `dynamic` and read from `__version__` in
  `src/<package_name>/__init__.py`. Start new utils at `0.1.0`; bump the version when you change an
  existing util.
- List dependencies unpinned and alphabetically. Reference sibling utils by their package name.
- Command names are hyphenated; the main command points at `<package_name>.__main__:main`.

**Package surface**
- `__init__.py` starts with `__version__`, then re-exports the public API, then `__all__`.
- Type-annotate public functions with modern syntax (`str | None`, `list[str]`).
- Model configuration and results as pydantic `BaseModel`s in `types.py`.
- Define domain exceptions in `errors.py`, one `Exception` subclass each with a one-line docstring.
  Library code raises them; only `__main__.py` turns them into an exit code.
- Library code logs through `from .logger import logger` and never prints or configures logging.

**CLI (`__main__.py`)**
- Load `.env` at import time, preferring the file found from the caller's working directory
  (`find_dotenv(usecwd=True)`) over one next to the package.
- Keep defaults as module-level `_DEFAULT_*` constants; each option defaults to
  `os.environ.get("<PREFIX>_<NAME>", _DEFAULT_<NAME>)` and states the default in its help text.
- Build the parser in `_build_arg_parser()` with `prog` set to the command name; group related
  options with `add_argument_group`; always offer `-l/--log-level` (`DEBUG|INFO|WARNING|ERROR`).
- Read secrets (tokens, passwords) from the environment or an interactive `getpass` prompt only, so
  they stay out of shell history and process lists.
- Configure logging here only, via `logging.basicConfig` with
  `"%(asctime)s %(levelname)s %(name)s: %(message)s"`.
- Show progress to the user with `print`; report failures as `print(f"error: …", file=sys.stderr)`
  followed by `sys.exit(1)`.
- Keep `def main()` as the console-script target and end the file with
  `if __name__ == "__main__": main()`.
- Release resources in `try/finally`; use `tempfile.TemporaryDirectory()` when no work directory is
  given.

**Tests**
- Import the util by its package name, as an installed package.
- Isolate I/O: patch `httpx.AsyncClient` with an `httpx.MockTransport` via `monkeypatch`, use small
  fake classes for collaborators, and `tmp_path` for files.
- Drive async code with `asyncio.run(...)` inside plain test functions.

**Code style**
- Prefix module-internal helpers with `_`. Document only the public API; keep internal code
  self-explanatory and comment only non-obvious steps.
