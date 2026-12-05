import httpx
import jwt
from fastapi import Depends, HTTPException, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from jwt import PyJWKClient
from pydantic import BaseModel

from .config import Config

_ALGORITHMS = ["RS256", "RS384", "RS512", "ES256", "ES384", "ES512", "PS256"]


class User(BaseModel):
    subject: str
    username: str | None = None
    email: str | None = None


class OidcVerifier:
    """Verifies OIDC access tokens locally against the issuer's JWKS; works with any provider."""

    def __init__(self, config: Config) -> None:
        self._issuer = config.oidc_issuer
        self._audience = config.oidc_audience
        self._jwks_url = config.oidc_jwks_url
        self._jwks_client: PyJWKClient | None = None

    def verify(self, token: str) -> User:
        key = self._get_jwks_client().get_signing_key_from_jwt(token).key
        claims = jwt.decode(
            token,
            key,
            algorithms=_ALGORITHMS,
            audience=self._audience,
            issuer=self._issuer,
            options={"require": ["exp", "iss", "aud", "sub"]},
        )
        return User(
            subject=claims["sub"],
            username=claims.get("preferred_username"),
            email=claims.get("email"),
        )

    # Resolved on first use, so the app starts (and tests run) without reaching the provider.
    def _get_jwks_client(self) -> PyJWKClient:
        if self._jwks_client is None:
            jwks_url = self._jwks_url or _discover_jwks_url(self._issuer)
            self._jwks_client = PyJWKClient(jwks_url, cache_keys=True)
        return self._jwks_client


def _discover_jwks_url(issuer: str) -> str:
    response = httpx.get(f"{issuer.rstrip('/')}/.well-known/openid-configuration", timeout=10)
    response.raise_for_status()
    return response.json()["jwks_uri"]


_bearer = HTTPBearer(auto_error=False)


def current_user(
    request: Request,
    credentials: HTTPAuthorizationCredentials | None = Depends(_bearer),
) -> User:
    if credentials is None:
        raise HTTPException(
            status_code=401, detail="Missing bearer token", headers={"WWW-Authenticate": "Bearer"}
        )
    verifier: OidcVerifier = request.app.state.oidc_verifier
    try:
        return verifier.verify(credentials.credentials)
    except jwt.PyJWTError as error:
        raise HTTPException(
            status_code=401, detail="Invalid token", headers={"WWW-Authenticate": "Bearer"}
        ) from error
