from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field

# >>> EXAMPLE the sessions resource - replace the fields with the real resource's, or delete it
_SESSION_ID_PATTERN = r"^[a-z0-9][a-z0-9-]{0,62}$"


class Session(BaseModel):
    # from_attributes lets the SQL service build it straight from an ORM row.
    model_config = ConfigDict(from_attributes=True)

    id: str
    title: str
    created_at: datetime


class SessionsPostRequest(BaseModel):
    id: str = Field(pattern=_SESSION_ID_PATTERN, description="URL-safe, lowercase id")
    title: str = Field(min_length=1, max_length=200)


class SessionsPutRequest(BaseModel):
    title: str = Field(min_length=1, max_length=200)


class SessionsGetResponse(BaseModel):
    sessions: list[Session]
# <<< EXAMPLE
