from pathlib import Path

import httpx

from .errors import ExampleNotFound
from .logger import logger
from .types import ExampleConfig, ExampleResult


class ExampleClient:
    """Public entry point of the util; usable as a library or from the CLI."""

    def __init__(self, config: ExampleConfig, secret: str) -> None:
        self._config = config
        # >>> OPTIONAL: keep only if the util talks to an HTTP service.
        self._http = httpx.AsyncClient(
            headers={"Authorization": f"Bearer {secret}"},
            timeout=30,
        )
        # <<< OPTIONAL

    async def process(self, target: str, work_dir: Path) -> ExampleResult:
        """Process ``target`` and return the result; raises ``ExampleNotFound``."""
        logger.debug("Processing %s in %s", target, work_dir)

        # >>> EXAMPLE: replace with the util's real logic.
        items = await self._fetch_items(target)
        if not items:
            raise ExampleNotFound(f"No items found for {target}")

        files: list[Path] = []
        for index, item in enumerate(items[: self._config.limit]):
            path = work_dir / f"{index}.txt"
            path.write_text(item, encoding="utf-8")
            files.append(path)

        return ExampleResult(target=target, summary=f"{len(files)} item(s)", files=files)
        # <<< EXAMPLE

    async def close(self) -> None:
        await self._http.aclose()

    # >>> EXAMPLE: private helpers are prefixed with "_" and stay undocumented.
    async def _fetch_items(self, target: str) -> list[str]:
        return [f"{self._config.setting}:{target}"]
    # <<< EXAMPLE
