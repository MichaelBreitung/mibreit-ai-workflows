from pathlib import Path

from pydantic import BaseModel


# >>> EXAMPLE: replace with the util's real config and result models.
class ExampleConfig(BaseModel):
    setting: str
    limit: int = 10


class ExampleResult(BaseModel):
    target: str
    summary: str | None
    files: list[Path] = []

    model_config = {"arbitrary_types_allowed": True}
# <<< EXAMPLE
