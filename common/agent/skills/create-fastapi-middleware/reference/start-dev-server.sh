#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

# Load .env without overriding variables already set in the shell.
if [[ -f .env ]]; then
  while IFS='=' read -r key value || [[ -n "$key" ]]; do
    [[ -z "$key" || "$key" == \#* ]] && continue
    if [[ -z "${!key:-}" ]]; then
      export "$key=$value"
    fi
  done < .env
fi

# >>> OPTIONAL SQL database
alembic upgrade head
# <<< OPTIONAL

# >>> EXAMPLE the package name
exec uvicorn --factory example_app.main:create_app --reload --app-dir src --host 0.0.0.0 --port "${PORT:-8000}"
# <<< EXAMPLE
