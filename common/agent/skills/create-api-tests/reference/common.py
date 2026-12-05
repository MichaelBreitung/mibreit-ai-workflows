"""Shared helpers for API tests: OIDC login, auth headers, and polling."""

import time
from collections.abc import Callable
from typing import TypeVar

import requests

_TIMEOUT = 30

T = TypeVar("T")


def wait_for(
    check: Callable[[], T | None],
    timeout_s: float,
    what: str,
    interval_s: float = 5,
) -> T:
    """Call ``check`` until it returns a value other than None; fail after ``timeout_s``."""
    deadline = time.monotonic() + timeout_s
    while True:
        result = check()
        if result is not None:
            return result
        if time.monotonic() >= deadline:
            raise AssertionError(f"Timed out after {timeout_s}s waiting for {what}.")
        time.sleep(interval_s)


def _token_endpoint(issuer: str, verify: bool | str) -> str:
    discovery_url = f"{issuer.rstrip('/')}/.well-known/openid-configuration"
    response = requests.get(discovery_url, timeout=_TIMEOUT, verify=verify)
    response.raise_for_status()
    return str(response.json()["token_endpoint"])


def _request_token(issuer: str, payload: dict[str, str], verify: bool | str) -> str:
    response = requests.post(
        _token_endpoint(issuer, verify),
        headers={"Content-Type": "application/x-www-form-urlencoded"},
        data=payload,
        timeout=_TIMEOUT,
        verify=verify,
    )
    response.raise_for_status()
    token = response.json().get("access_token")
    assert isinstance(token, str) and token, "OIDC response contained no access_token."
    return token


def oidc_login(
    issuer: str, client_id: str, client_secret: str, verify: bool | str = True
) -> str:
    """Return an access token for a confidential client (client credentials grant)."""
    return _request_token(
        issuer,
        {
            "grant_type": "client_credentials",
            "client_id": client_id,
            "client_secret": client_secret,
        },
        verify,
    )


def oidc_login_as_user(
    issuer: str,
    client_id: str,
    user: str,
    password: str,
    client_secret: str | None = None,
    verify: bool | str = True,
) -> str:
    """Return an access token for a test user (resource owner password grant)."""
    payload = {
        "grant_type": "password",
        "client_id": client_id,
        "username": user,
        "password": password,
    }
    if client_secret:
        payload["client_secret"] = client_secret
    return _request_token(issuer, payload, verify)


def auth_headers(
    issuer: str, client_id: str, client_secret: str, verify: bool | str = True
) -> dict[str, str]:
    """Return Authorization headers with a fresh client-credentials token."""
    token = oidc_login(issuer, client_id, client_secret, verify)
    return {"Authorization": f"Bearer {token}"}


def auth_headers_as_user(
    issuer: str,
    client_id: str,
    user: str,
    password: str,
    client_secret: str | None = None,
    verify: bool | str = True,
) -> dict[str, str]:
    """Return Authorization headers with a fresh token for the test user."""
    token = oidc_login_as_user(issuer, client_id, user, password, client_secret, verify)
    return {"Authorization": f"Bearer {token}"}
