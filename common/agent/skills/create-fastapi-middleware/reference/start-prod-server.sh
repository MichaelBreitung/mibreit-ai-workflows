#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

# >>> OPTIONAL SQL database
alembic upgrade head
# <<< OPTIONAL

exec gunicorn -c gunicorn_conf.py
