from pathlib import Path

import requests
from pydantic import BaseModel

from .common import wait_for

_TIMEOUT = 30
_DATA_DIR = Path(__file__).parent / "data"


# >>> EXAMPLE: response models for the API area under test.
class ItemCreated(BaseModel):
    id: str


class Item(BaseModel):
    id: str
    name: str
    status: str


class ItemList(BaseModel):
    ids: list[str]
# <<< EXAMPLE


# >>> EXAMPLE: one helper per endpoint call; tests are built only from these.
def create_item(url: str, headers: dict[str, str], verify: bool | str, name: str) -> str:
    resp = requests.post(
        f"{url}/api/items",
        headers=headers,
        json={"name": name},
        timeout=_TIMEOUT,
        verify=verify,
    )
    resp.raise_for_status()
    return ItemCreated.model_validate(resp.json()).id


def list_items(url: str, headers: dict[str, str], verify: bool | str) -> list[str]:
    resp = requests.get(f"{url}/api/items", headers=headers, timeout=_TIMEOUT, verify=verify)
    resp.raise_for_status()
    return ItemList.model_validate(resp.json()).ids


def get_item(url: str, headers: dict[str, str], verify: bool | str, item_id: str) -> Item:
    resp = requests.get(
        f"{url}/api/items/{item_id}", headers=headers, timeout=_TIMEOUT, verify=verify
    )
    resp.raise_for_status()
    return Item.model_validate(resp.json())


def upload_input(
    url: str, headers: dict[str, str], verify: bool | str, item_id: str, file_path: Path
) -> None:
    with file_path.open("rb") as f:
        requests.post(
            f"{url}/api/items/{item_id}/input",
            headers=headers,
            files={"file": (file_path.name, f)},
            timeout=_TIMEOUT,
            verify=verify,
        ).raise_for_status()


def start_item(url: str, headers: dict[str, str], verify: bool | str, item_id: str) -> None:
    requests.put(
        f"{url}/api/items/{item_id}",
        headers=headers,
        json={"action": "start"},
        timeout=_TIMEOUT,
        verify=verify,
    ).raise_for_status()


def delete_item(url: str, headers: dict[str, str], verify: bool | str, item_id: str) -> None:
    try:
        requests.delete(
            f"{url}/api/items/{item_id}", headers=headers, timeout=_TIMEOUT, verify=verify
        )
    except requests.RequestException:
        pass
# <<< EXAMPLE


# >>> EXAMPLE: endpoint tests — one endpoint's contract and its error cases.
def test_get_unknown_item_returns_404(url, user_headers, verify) -> None:
    resp = requests.get(
        f"{url}/api/items/does-not-exist", headers=user_headers, timeout=_TIMEOUT, verify=verify
    )
    assert resp.status_code == 404
# <<< EXAMPLE


# >>> OPTIONAL: keep only if the API requires authentication.
def test_items_require_authentication(url, verify) -> None:
    resp = requests.get(f"{url}/api/items", timeout=_TIMEOUT, verify=verify)
    assert resp.status_code in (401, 403)
# <<< OPTIONAL


# >>> EXAMPLE: workflow test — chains the calls a real client makes, passes
# returned ids into later steps, and asserts after every step that matters.
def test_item_processing_workflow(url, user_headers, verify) -> None:
    item_id = None
    try:
        # 1) Create an item
        item_id = create_item(url, user_headers, verify, name="api-test-item")

        # 2) It shows up in the list
        assert item_id in list_items(url, user_headers, verify)

        # 3) Upload its input and start processing
        upload_input(url, user_headers, verify, item_id, _DATA_DIR / "input.bin")
        start_item(url, user_headers, verify, item_id)

        # 4) Wait until processing finishes
        item = wait_for(
            lambda: _finished(get_item(url, user_headers, verify, item_id)),
            timeout_s=300,
            what=f"item {item_id} to finish processing",
        )

        # 5) The result is complete
        assert item.status == "completed"
    finally:
        # 6) Clean up
        if item_id:
            delete_item(url, user_headers, verify, item_id)


def _finished(item: Item) -> Item | None:
    return item if item.status in ("completed", "failed") else None
# <<< EXAMPLE
