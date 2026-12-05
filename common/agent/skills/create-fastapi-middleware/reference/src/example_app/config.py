from os import environ

from pydantic import BaseModel


class Config(BaseModel):
    log_level: str = "INFO"
    # >>> OPTIONAL SQL database
    database_url: str
    # <<< OPTIONAL
    # >>> OPTIONAL OIDC authentication
    oidc_issuer: str
    oidc_audience: str
    # Only needed when the key set is reached under another (internal) URL than the public issuer.
    oidc_jwks_url: str | None = None
    # <<< OPTIONAL


def _required(name: str) -> str:
    value = environ.get(name)
    if not value:
        raise ValueError(f"Missing environment variable {name}")
    return value


def load_config() -> Config:
    return Config(
        log_level=environ.get("EXAMPLE_LOG_LEVEL", "INFO"),
        # >>> OPTIONAL SQL database
        database_url=_required("EXAMPLE_DATABASE_URL"),
        # <<< OPTIONAL
        # >>> OPTIONAL OIDC authentication
        oidc_issuer=_required("EXAMPLE_OIDC_ISSUER"),
        oidc_audience=_required("EXAMPLE_OIDC_AUDIENCE"),
        oidc_jwks_url=environ.get("EXAMPLE_OIDC_JWKS_URL") or None,
        # <<< OPTIONAL
    )
