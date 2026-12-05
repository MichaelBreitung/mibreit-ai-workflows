import logging
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from typing import Any

from fastapi import FastAPI

from . import __version__
from .api.sessions import create_sessions_router
from .config import Config, load_config
from .logger import logger
from .services.sessions import SessionsService

# >>> OPTIONAL OIDC authentication
from fastapi import Depends

from .auth import OidcVerifier, current_user

# <<< OPTIONAL
# >>> OPTIONAL SQL database
from .data import create_db_engine
from .services.sessions import SqlSessionsService

# <<< OPTIONAL
# >>> OPTIONAL no SQL database
from .services.sessions import InMemorySessionsService

# <<< OPTIONAL


def create_app(config: Config | None = None) -> FastAPI:
    """Build the service. Production: `gunicorn 'example_app.main:create_app()'`."""
    config = config or load_config()
    logging.basicConfig(
        level=config.log_level,
        format="%(asctime)s %(levelname)s %(name)s: %(message)s",
    )

    # >>> OPTIONAL SQL database
    engine = create_db_engine(config.database_url)
    sessions_service: SessionsService = SqlSessionsService(engine)
    # <<< OPTIONAL
    # >>> OPTIONAL no SQL database
    sessions_service: SessionsService = InMemorySessionsService()
    # <<< OPTIONAL

    @asynccontextmanager
    async def lifespan(app: FastAPI) -> AsyncIterator[None]:
        logger.info("Starting up...")
        yield
        # >>> OPTIONAL SQL database
        engine.dispose()
        # <<< OPTIONAL
        logger.info("Shutting down...")

    app = FastAPI(
        # >>> EXAMPLE the service's title
        title="Example App",
        # <<< EXAMPLE
        version=__version__,
        lifespan=lifespan,
        docs_url="/api/docs",
        openapi_url="/api/openapi.json",
        redoc_url=None,
    )

    # Applied to every resource router; /api/health stays public.
    dependencies: list[Any] = []
    # >>> OPTIONAL OIDC authentication
    app.state.oidc_verifier = OidcVerifier(config)
    dependencies.append(Depends(current_user))
    # <<< OPTIONAL

    @app.get("/api/health", tags=["health"])
    def health() -> dict[str, str]:
        return {"status": "ok"}

    app.include_router(
        create_sessions_router(sessions_service), prefix="/api", dependencies=dependencies
    )
    return app
