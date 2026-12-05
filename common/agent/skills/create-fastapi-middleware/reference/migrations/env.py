# >>> OPTIONAL SQL database - the whole migrations/ folder
import os
from logging.config import fileConfig

from alembic import context
from sqlalchemy import engine_from_config, pool

# >>> EXAMPLE the package name; importing data registers every row class on Base.metadata
from example_app.data import Base

# <<< EXAMPLE

config = context.config
if config.config_file_name is not None:
    fileConfig(config.config_file_name)

# The URL comes from the same variable the app reads, never from alembic.ini.
# >>> EXAMPLE the environment prefix
_DATABASE_URL_VAR = "EXAMPLE_DATABASE_URL"
# <<< EXAMPLE
_database_url = os.environ.get(_DATABASE_URL_VAR)
if not _database_url:
    raise ValueError(f"Missing environment variable {_DATABASE_URL_VAR}")
config.set_main_option("sqlalchemy.url", _database_url)

target_metadata = Base.metadata


def run_migrations_offline() -> None:
    context.configure(
        url=_database_url,
        target_metadata=target_metadata,
        literal_binds=True,
        dialect_opts={"paramstyle": "named"},
    )
    with context.begin_transaction():
        context.run_migrations()


def run_migrations_online() -> None:
    connectable = engine_from_config(
        config.get_section(config.config_ini_section, {}),
        prefix="sqlalchemy.",
        poolclass=pool.NullPool,
    )
    with connectable.connect() as connection:
        context.configure(connection=connection, target_metadata=target_metadata)
        with context.begin_transaction():
            context.run_migrations()


if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()
# <<< OPTIONAL
