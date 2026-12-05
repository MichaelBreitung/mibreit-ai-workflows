---
name: create-api-tests
description:
  Scaffold a pytest-based API test suite that runs black-box against a deployed or locally running
  application, whatever language the application is written in — endpoint tests plus chained
  workflow tests, with OIDC login (client credentials or test user) configured via environment
  variables. Use when the user asks to create, add, or scaffold API tests, end-to-end tests, workflow
  tests, or REST/HTTP contract tests for an application.
---

# Create API Tests

Produces a self-contained pytest suite, in a folder the user chooses, that tests an application's
HTTP API over the network: `pytest.ini`, `conftest.py` with options and secrets read from the
environment, shared OIDC login and polling helpers in `common.py`, and test modules containing
endpoint tests and workflow tests.

## When to Activate

Use this skill when the user asks to:
- Create or scaffold API, end-to-end, workflow, or HTTP contract tests for an application.
- Add tests for a new endpoint, API area, or workflow to an existing suite built by this skill.

## Workflow

### Step 0 — Inspect the application's API

- Find the API definition: an OpenAPI/Swagger spec, route definitions, or request/response models.
  Note the base path, the endpoints, the request and response shapes, and how requests are
  authenticated.
- Check whether an API test suite already exists (a folder with `conftest.py` and `*_test.py` files
  that call the API over HTTP). If one exists, extend it in place and skip the scaffolding in Step 2.

### Step 1 — Derive candidate workflows

Find the flows a real client runs by chaining calls, and draft one workflow test for each:

- **Lifecycles** — create → read → list → update → delete of one resource.
- **Multi-step processes** — e.g. upload → start → poll status → fetch result.
- **State machines** — status or action enums; cover the main path and at least one failure or
  cancel transition.
- **Cross-resource dependencies** — an id or URL returned by one endpoint and consumed by another.
- **Access boundaries** — unauthenticated calls are rejected; a user cannot reach another user's
  resources.

For each candidate, write down the chain of endpoint calls and the assertion that proves the flow
worked. Rank them by how much breaks for users if the flow fails.

### Step 2 — Ask the user

Ask about every item you cannot derive from the code, together with the workflow proposal, in one
message:

- **Location** — the folder for the suite. Offer a concrete suggestion (e.g. `<app>/test/api/`) and
  use whatever the user names; the suite works from any folder.
- **Workflows** — present the ranked candidates from Step 1 as a numbered list (name, call chain,
  key assertion) and ask which to implement, drop, or add.
- **Endpoint tests** — which single endpoints need dedicated contract or error-case tests.
- **Authentication** — none, OIDC client credentials, OIDC test user (password grant), or both; the
  OIDC issuer URL and client id used in test environments.
- **Test data** — files or records the tests must upload or create, and whether the API offers a
  delete endpoint for cleanup.

Then scaffold from `reference/` into the chosen folder:

```
<tests-dir>/
├── __init__.py             (empty; makes the relative imports work)
├── pytest.ini              ← reference/pytest.ini
├── conftest.py             ← reference/conftest.py
├── common.py               ← reference/common.py
├── <area>_api_test.py      ← reference/example_api_test.py   (one module per API area)
├── requirements.txt        ← reference/requirements.txt
├── .env.example            ← reference/.env.example           (every API_TEST_* variable, secrets empty)
└── data/                   (test input files, only if needed)
```

Make sure `.env` is git-ignored for the tests folder; add the entry to the nearest `.gitignore` if
it is not.

The templates mark their content in three ways:
- **Unmarked code** is the fixed structure — keep it.
- **`# >>> EXAMPLE … # <<< EXAMPLE`** blocks only illustrate a pattern. Replace each with the real
  endpoints, payloads, workflows, and assertions, or delete it. Carry over no example path, field,
  or value.
- **`# >>> OPTIONAL … # <<< OPTIONAL`** blocks apply only when the condition in the marker holds —
  keep or delete them, and remove the code that depends on a deleted block (e.g. the auth options,
  fixtures, and access-boundary tests when the API is unauthenticated).

Remove every marker comment before finishing; a remaining `>>>`/`<<<` or `example`/`item` name from
the templates means the scaffold is incomplete.

### Step 3 — Write the tests

- Add one helper function per endpoint call (`create_<thing>`, `get_<thing>`, `delete_<thing>`)
  and build every test from these helpers.
- **Endpoint tests** check one endpoint's contract: status code, response shape, and its error cases
  (unknown id, invalid payload, missing auth).
- **Workflow tests** implement the flows the user confirmed: chain the helpers as numbered steps
  (`# 1) Create …`, `# 2) Start …`), pass ids and URLs returned by one step into the next, and assert
  after every step the later steps depend on, not only at the end.
- Wait for asynchronous steps with `wait_for` from `common.py`, with a timeout sized to the
  operation.
- Clean up everything a test creates in a `finally` block.

### Step 4 — Verify

- Install the requirements: `pip install -r <tests-dir>/requirements.txt`.
- Run `pytest <tests-dir> --collect-only` and confirm every test is collected.
- If the user has a running instance, ask them to set the required environment variables (see
  `conftest.py`), run the suite against it, and report the result; otherwise tell the user which
  variables to set and the command to run.

## API Test Rules

**Black-box**
- Talk to the application only over HTTP via `requests`; import nothing from the application's code,
  so the suite works for any implementation language and from any folder.
- Validate responses with pydantic models defined in the test module (or a `models.py` next to it)
  when the response shape matters; plain dict access is fine for single fields.

**Configuration and secrets**
- Read every environment-specific value (base URL, OIDC issuer, client id, test user, CA bundle)
  from a pytest option that falls back to an `API_TEST_*` environment variable.
- Read secrets (client secret, test user password) from environment variables only, through
  `_secret()` in `conftest.py`. Give them no default and no pytest option, and write no secret value
  into any file of the suite — the same applies when the current project hardcodes one.
- Resolve test data paths relative to the test file (`Path(__file__).parent / "data"`).

**Authentication**
- Get tokens only through `oidc_login` (client credentials) and `oidc_login_as_user` (password grant)
  in `common.py`; both discover the token endpoint from the issuer's
  `/.well-known/openid-configuration`, so they work with any OIDC provider.
- Use the function-scoped `client_headers` / `user_headers` fixtures so every test gets a fresh token.

**Requests**
- Pass `timeout=` and `verify=` (from the `verify` fixture) on every request.
- Call `raise_for_status()` on every response the test depends on; swallow errors only in cleanup
  helpers.
- Poll only through `wait_for`, which fails with a clear message once its deadline passes.
