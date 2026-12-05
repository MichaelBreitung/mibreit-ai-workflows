# type: ignore
import os

import pytest
from dotenv import find_dotenv, load_dotenv

from .common import auth_headers, auth_headers_as_user

# Local runs may keep settings and secrets in an uncommitted .env; CI sets real
# environment variables, which take precedence.
load_dotenv(find_dotenv(usecwd=True))

# Non-secret settings: pytest option first, environment variable as fallback.
_OPTIONS = {
    "--url": ("API_TEST_URL", "Base URL of the API under test."),
    "--ca-bundle": (
        "API_TEST_CA_BUNDLE",
        "CA bundle path for TLS verification (default: system trust store).",
    ),
    # >>> OPTIONAL: keep only if the API requires OIDC authentication.
    "--oidc-issuer": ("API_TEST_OIDC_ISSUER", "OIDC issuer URL."),
    "--oidc-client-id": ("API_TEST_OIDC_CLIENT_ID", "OIDC client ID."),
    "--test-user": ("API_TEST_USER", "Test user name (password grant)."),
    # <<< OPTIONAL
}


def pytest_addoption(parser):
    for option, (env_var, help_text) in _OPTIONS.items():
        parser.addoption(
            option,
            action="store",
            default=os.environ.get(env_var),
            help=f"{help_text} Env: {env_var}.",
        )


def _option(request, name: str, required: bool = True):
    value = request.config.getoption(name)
    if required and not value:
        pytest.fail(f"Missing {name} (or env {_OPTIONS[name][0]}).", pytrace=False)
    return value


# Secrets come from environment variables only, never from pytest options, so
# they stay out of command lines, shell history, and CI logs.
def _secret(env_var: str) -> str:
    value = os.environ.get(env_var)
    if not value:
        pytest.fail(f"Missing secret: set environment variable {env_var}.", pytrace=False)
    return value


@pytest.fixture(name="url", scope="session")
def setup_url(request):
    return _option(request, "--url").rstrip("/")


@pytest.fixture(name="verify", scope="session")
def setup_verify(request):
    return _option(request, "--ca-bundle", required=False) or True


# >>> OPTIONAL: keep only if the API requires OIDC authentication.
@pytest.fixture(name="oidc_issuer", scope="session")
def setup_oidc_issuer(request):
    return _option(request, "--oidc-issuer")


@pytest.fixture(name="oidc_client_id", scope="session")
def setup_oidc_client_id(request):
    return _option(request, "--oidc-client-id")


@pytest.fixture(name="test_user", scope="session")
def setup_test_user(request):
    return _option(request, "--test-user")


@pytest.fixture(name="oidc_client_secret", scope="session")
def setup_oidc_client_secret():
    return _secret("API_TEST_OIDC_CLIENT_SECRET")


@pytest.fixture(name="test_user_password", scope="session")
def setup_test_user_password():
    return _secret("API_TEST_USER_PASSWORD")


@pytest.fixture(name="client_headers")
def setup_client_headers(oidc_issuer, oidc_client_id, oidc_client_secret, verify):
    return auth_headers(oidc_issuer, oidc_client_id, oidc_client_secret, verify)


@pytest.fixture(name="user_headers")
def setup_user_headers(oidc_issuer, oidc_client_id, test_user, test_user_password, verify):
    client_secret = os.environ.get("API_TEST_OIDC_CLIENT_SECRET")
    return auth_headers_as_user(
        oidc_issuer, oidc_client_id, test_user, test_user_password, client_secret, verify
    )
# <<< OPTIONAL


@pytest.fixture(name="init_tests", scope="module", autouse=True)
def setup_init_tests():
    # >>> EXAMPLE: module-wide setup before the yield, teardown after it.
    yield
    # <<< EXAMPLE
