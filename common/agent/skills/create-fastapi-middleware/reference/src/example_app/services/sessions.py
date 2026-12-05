from datetime import UTC, datetime
from typing import Protocol

from ..model.session import Session, SessionsPostRequest, SessionsPutRequest

# >>> OPTIONAL SQL database
from sqlalchemy import Engine, select
from sqlalchemy.orm import Session as DbSession

from ..data import SessionRow

# <<< OPTIONAL


# >>> EXAMPLE the sessions resource - replace with the real resource's errors and logic, or delete it
class SessionNotFoundError(Exception):
    """No session with the given id exists."""


class SessionExistsError(Exception):
    """A session with the given id already exists."""


class SessionsService(Protocol):
    def create(self, request: SessionsPostRequest) -> Session: ...
    def list_sessions(self) -> list[Session]: ...
    def get(self, session_id: str) -> Session: ...
    def update(self, session_id: str, request: SessionsPutRequest) -> Session: ...
    def delete(self, session_id: str) -> None: ...


# >>> OPTIONAL no SQL database
class InMemorySessionsService:
    def __init__(self) -> None:
        self._sessions: dict[str, Session] = {}

    def create(self, request: SessionsPostRequest) -> Session:
        if request.id in self._sessions:
            raise SessionExistsError(f"Session '{request.id}' already exists")
        session = Session(id=request.id, title=request.title, created_at=datetime.now(UTC))
        self._sessions[session.id] = session
        return session

    def list_sessions(self) -> list[Session]:
        return sorted(self._sessions.values(), key=lambda session: session.created_at)

    def get(self, session_id: str) -> Session:
        try:
            return self._sessions[session_id]
        except KeyError:
            raise SessionNotFoundError(f"Session '{session_id}' not found") from None

    def update(self, session_id: str, request: SessionsPutRequest) -> Session:
        session = self.get(session_id).model_copy(update={"title": request.title})
        self._sessions[session_id] = session
        return session

    def delete(self, session_id: str) -> None:
        self.get(session_id)
        del self._sessions[session_id]
# <<< OPTIONAL


# >>> OPTIONAL SQL database
class SqlSessionsService:
    def __init__(self, engine: Engine) -> None:
        self._engine = engine

    def create(self, request: SessionsPostRequest) -> Session:
        with DbSession(self._engine) as db, db.begin():
            if db.get(SessionRow, request.id) is not None:
                raise SessionExistsError(f"Session '{request.id}' already exists")
            row = SessionRow(id=request.id, title=request.title, created_at=datetime.now(UTC))
            db.add(row)
            db.flush()
            return Session.model_validate(row)

    def list_sessions(self) -> list[Session]:
        with DbSession(self._engine) as db:
            rows = db.scalars(select(SessionRow).order_by(SessionRow.created_at))
            return [Session.model_validate(row) for row in rows]

    def get(self, session_id: str) -> Session:
        with DbSession(self._engine) as db:
            return Session.model_validate(self._get_row(db, session_id))

    def update(self, session_id: str, request: SessionsPutRequest) -> Session:
        with DbSession(self._engine) as db, db.begin():
            row = self._get_row(db, session_id)
            row.title = request.title
            db.flush()
            return Session.model_validate(row)

    def delete(self, session_id: str) -> None:
        with DbSession(self._engine) as db, db.begin():
            db.delete(self._get_row(db, session_id))

    def _get_row(self, db: DbSession, session_id: str) -> SessionRow:
        row = db.get(SessionRow, session_id)
        if row is None:
            raise SessionNotFoundError(f"Session '{session_id}' not found")
        return row
# <<< OPTIONAL
# <<< EXAMPLE
