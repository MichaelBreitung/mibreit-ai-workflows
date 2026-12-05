---
name: create-fastapi-middleware
description:
  Scaffold a FastAPI backend service ("middleware") — an installable Python package with an app
  factory, environment-based config, model → service → router layering, an example sessions
  resource, and a gunicorn/uvicorn container setup — with an SQL database (SQLAlchemy + Alembic)
  and OIDC bearer-token authentication as opt-in decisions. Use when the user asks to create or
  scaffold a FastAPI app, REST backend, middleware, or API service, or to add a resource to one
  built by this skill.
---

# Create FastAPI Middleware

Produces a runnable FastAPI service in its own folder: hatchling packaging, a `src/` layout, an app
factory in `main.py`, config read from environment variables, one resource (`sessions`) built
through every layer, and a container image served by gunicorn with uvicorn workers. The SQL
database and OIDC authentication are only included when the user asks for them. Tests are out of
scope; the `create-api-tests` skill covers them.

## When to Activate

Use this skill when the user asks to:
- Create or scaffold a FastAPI service, REST backend, middleware, or API server.
- Add a resource (model, service, router) to a service built by this skill.
- Add the SQL database or OIDC authentication to a service built by this skill.

## Workflow

### Step 0 — Locate the service

- Check for an existing service built by this skill (a folder with `pyproject.toml`, `gunicorn_conf.py`,
  and `src/<package>/main.py` containing `create_app`). If one exists, extend it in place and skip the
  scaffolding of files that already exist in Step 2.
- Otherwise find where services live in the repository (sibling folders with a `Dockerfile` and a
  `pyproject.toml`) and propose a folder there; at the root of an empty repository propose
  `<service-name>/`.

### Step 1 — Clarify the contract

Ask about every item you cannot derive from the request, in one message. Ask the two decisions as
explicit yes/no questions and never assume an answer:

- **Package name** — `snake_case`; also the folder name of the source package.
- **Purpose** — one sentence; it becomes the `description` and the OpenAPI title.
- **Do you need an SQL database?** — if yes: which engine (PostgreSQL by default) and whether the
  sessions example should be persisted there. If no, services keep their state in memory.
- **Do you need OIDC authentication?** — if yes: the issuer URL, the expected audience, and whether
  the service reaches the key set under a different (internal) URL than the public issuer. If no,
  every route is public.
- **Resources** — what the service manages beyond the sessions example, or whether the example
  stays as the only resource for now.
- **Environment prefix** — the `UPPER_SNAKE` prefix of the service's environment variables.

### Step 2 — Scaffold from `reference/`

Copy the templates into the target layout and replace `example_app` / `example-app` / `Example` /
`EXAMPLE_` with the real package name, distribution name, title, and environment prefix:

```
<service-dir>/
├── pyproject.toml              ← reference/pyproject.toml
├── requirements.txt            ← reference/requirements.txt
├── gunicorn_conf.py            ← reference/gunicorn_conf.py
├── Dockerfile                  ← reference/Dockerfile
├── .dockerignore               ← reference/.dockerignore         (keeps .env and caches out of the image)
├── start-dev-server.sh         ← reference/start-dev-server.sh   (chmod +x)
├── start-prod-server.sh        ← reference/start-prod-server.sh  (chmod +x)
├── .env.example                ← reference/.env.example          (every variable, secrets empty)
├── src/<package_name>/
│   ├── __init__.py             ← reference/src/example_app/__init__.py
│   ├── main.py                 ← reference/src/example_app/main.py
│   ├── config.py               ← reference/src/example_app/config.py
│   ├── logger.py               ← reference/src/example_app/logger.py
│   ├── auth.py                 ← reference/src/example_app/auth.py   (only with OIDC)
│   ├── data.py                 ← reference/src/example_app/data.py   (only with SQL)
│   ├── api/__init__.py         (empty)
│   ├── api/sessions.py         ← reference/src/example_app/api/sessions.py
│   ├── model/__init__.py       (empty)
│   ├── model/session.py        ← reference/src/example_app/model/session.py
│   ├── services/__init__.py    (empty)
│   └── services/sessions.py    ← reference/src/example_app/services/sessions.py
```

With the SQL database, also set up the data layer and its migrations:

```
<service-dir>/
├── alembic.ini                         (from `alembic init migrations`)
└── migrations/
    ├── script.py.mako                  (from `alembic init migrations`)
    ├── env.py                          ← reference/migrations/env.py
    └── versions/
        └── 0001_create_sessions.py     ← reference/migrations/versions/0001_create_sessions.py
```

- Run `alembic init migrations` in the service folder for `alembic.ini` and `script.py.mako`, then
  replace the generated `env.py` with the template. It imports `Base` from `<package_name>.data`
  and reads the URL from `<PREFIX>_DATABASE_URL`; leave `sqlalchemy.url` in `alembic.ini` empty.
- `data.py` holds one row class per persisted resource; `services/<things>.py` maps rows to the
  pydantic models via `model_validate` (the models set `from_attributes=True`).
- Keep the first revision in sync with the row classes. For every later schema change, edit
  `data.py` first, then run `alembic revision --autogenerate -m "<change>"` and review the
  generated file before committing it.
- Both start scripts run `alembic upgrade head` before the server starts.

Make sure `.env` is git-ignored for the service folder.

The templates mark their content in three ways:
- **Unmarked code** is the fixed structure — keep it.
- **`# >>> EXAMPLE … # <<< EXAMPLE`** blocks only illustrate a pattern. Replace each with the
  service's real values, or delete it.
- **`# >>> OPTIONAL … # <<< OPTIONAL`** blocks apply only when the condition in the marker holds:
  `SQL database`, `no SQL database`, or `OIDC authentication`. Keep or delete them by the answers from
  Step 1, delete `auth.py` / `data.py` with their decision, and remove the imports and dependencies
  that point at deleted code. `SQL database` and `no SQL database` blocks are mutually exclusive —
  exactly one of each pair stays.

The sessions resource is the worked example, not a placeholder: keep it running until the first real
resource exists, then keep or delete it as the user decides. Remove every marker comment before
finishing; a remaining `>>>`/`<<<` or `example_app` / `EXAMPLE_` name means the scaffold is
incomplete.

### Step 3 — Add a resource

For every resource, walk all layers in this order, using sessions as the template:

1. **Model** — `model/<thing>.py`: the stored entity and one request/response model per operation
   (`<Things>PostRequest`, `<Things>PutRequest`, `<Things>GetResponse`).
2. **Service** — `services/<things>.py`: the domain exceptions and the logic. Services know nothing
   about HTTP.
3. **Router** — `api/<things>.py`: `create_<things>_router(service)` returning an `APIRouter`; map each
   domain exception to one status code.
4. **Wiring** — create the service in `create_app` and `include_router` it with the shared
   `dependencies`.

### Step 4 — Verify

- Install the service editable: `pip install -e <service-dir>` plus `pip install -r
  <service-dir>/requirements.txt`.
- With the SQL database, run `alembic upgrade head` against a local database first.
- Start `./start-dev-server.sh` with a filled `.env` and call `GET /api/health` and
  `GET /api/sessions`; open `/api/docs` and check that every route is listed.
- Build the image (`docker build -t <service-name>:dev <service-dir>`) only when the user asks for it.
- To add tests for the service, offer the `create-api-tests` skill; do not write tests in this skill.

## Middleware Rules

**Structure**
- `main.py` holds `create_app(config: Config | None = None)`, the only place where services are
  created and routers wired. Without an argument it loads the config from the environment; callers
  may pass a `Config` directly. Nothing runs at import time.
- Layers depend downwards only: `api` → `services` → `model` / `data`. Routers never touch the
  database; services never import FastAPI.
- One router module per resource, built by a factory that receives its services as arguments — no
  module-level singletons, no global state.
- Every route lives under `/api`; `/api/health` stays public and cheap.

**Configuration and secrets**
- Every setting comes from an environment variable named `<PREFIX>_<NAME>`, read only in
  `config.load_config()`. A missing required value fails startup with the variable's name.
- Secrets (database password inside the URL, client secrets) come from the environment only — never
  defaults, never in `.env.example` values, never in code or logs.

**Routes and errors**
- Routes that call synchronous services (SQLAlchemy sessions) are plain `def` so FastAPI runs them in
  its threadpool; use `async def` only when the whole call chain is async.
- Declare request and response types as pydantic models in the signature; never return ORM objects or
  raw dicts from resource routes.
- Services raise domain exceptions; routers translate them with
  `raise HTTPException(status_code=…, detail=str(error)) from error`. 404 for not found, 409 for
  conflicts, 422 for domain validation failures.
- Creating routes return 201, deleting routes return 204 with an empty body.

**Database (only with SQL)**
- One engine per app, created in `create_app` and disposed in the lifespan.
- One SQLAlchemy session per service call (`with Session(engine) as db, db.begin():`).
- Schema changes go through Alembic revisions only; never create tables from application code.

**Authentication (only with OIDC)**
- Tokens are verified locally against the issuer's JWKS (signature, `iss`, `aud`, `exp`); the
  service never calls the provider per request.
- Protection is applied per router via `dependencies=[Depends(current_user)]`; a route needing the
  caller's identity declares `user: User = Depends(current_user)`.

**Logging and code style**
- Library code logs through `from .logger import logger`; logging is configured once in `create_app`.
  Never log tokens, passwords, or full request bodies.
- Type-annotate everything with modern syntax. Prefix module-internal helpers with `_`. Document only
  the public API; keep internal code self-explanatory.
