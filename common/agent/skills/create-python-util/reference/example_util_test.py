import asyncio
from pathlib import Path

import httpx
import pytest
from example_util import ExampleClient, ExampleConfig, ExampleNotFound
from example_util import example_client as example_client_module


# Route every httpx.AsyncClient created by the module under test through a
# MockTransport, so tests never touch the network. Returns the captured requests.
def _patch_http(monkeypatch: pytest.MonkeyPatch, handler) -> list[httpx.Request]:
    requests: list[httpx.Request] = []

    def _handle(request: httpx.Request) -> httpx.Response:
        requests.append(request)
        return handler(request)

    real_client = httpx.AsyncClient

    def _client(*args, **kwargs):
        return real_client(*args, transport=httpx.MockTransport(_handle), **kwargs)

    monkeypatch.setattr(example_client_module.httpx, "AsyncClient", _client)
    return requests


def _client(**overrides) -> ExampleClient:
    config = ExampleConfig(**{"setting": "value", "limit": 10, **overrides})
    return ExampleClient(config=config, secret="secret")


# >>> EXAMPLE: replace with tests of the util's real behaviour.
def test_process_writes_one_file_per_item(monkeypatch, tmp_path: Path):
    _patch_http(monkeypatch, lambda r: httpx.Response(200, json={}))

    result = asyncio.run(_client().process(target="t1", work_dir=tmp_path))

    assert result.target == "t1"
    assert [p.name for p in result.files] == ["0.txt"]


def test_process_raises_when_nothing_found(monkeypatch, tmp_path: Path):
    _patch_http(monkeypatch, lambda r: httpx.Response(200, json={}))
    client = _client()

    async def _no_items(target: str) -> list[str]:
        return []

    monkeypatch.setattr(client, "_fetch_items", _no_items)

    with pytest.raises(ExampleNotFound):
        asyncio.run(client.process(target="t1", work_dir=tmp_path))
# <<< EXAMPLE
