from fastapi import APIRouter, HTTPException, Response

from ..model.session import (
    Session,
    SessionsGetResponse,
    SessionsPostRequest,
    SessionsPutRequest,
)
from ..services.sessions import SessionExistsError, SessionNotFoundError, SessionsService


# >>> EXAMPLE the sessions resource - one router factory per resource
def create_sessions_router(sessions_service: SessionsService) -> APIRouter:
    router = APIRouter(prefix="/sessions", tags=["sessions"])

    # Plain `def`: the service is synchronous, so FastAPI runs these in its threadpool.
    @router.post("", status_code=201)
    def create_session(request: SessionsPostRequest) -> Session:
        try:
            return sessions_service.create(request)
        except SessionExistsError as error:
            raise HTTPException(status_code=409, detail=str(error)) from error

    @router.get("")
    def list_sessions() -> SessionsGetResponse:
        return SessionsGetResponse(sessions=sessions_service.list_sessions())

    @router.get("/{session_id}")
    def get_session(session_id: str) -> Session:
        try:
            return sessions_service.get(session_id)
        except SessionNotFoundError as error:
            raise HTTPException(status_code=404, detail=str(error)) from error

    @router.put("/{session_id}")
    def update_session(session_id: str, request: SessionsPutRequest) -> Session:
        try:
            return sessions_service.update(session_id, request)
        except SessionNotFoundError as error:
            raise HTTPException(status_code=404, detail=str(error)) from error

    @router.delete("/{session_id}", status_code=204)
    def delete_session(session_id: str) -> Response:
        try:
            sessions_service.delete(session_id)
        except SessionNotFoundError as error:
            raise HTTPException(status_code=404, detail=str(error)) from error
        return Response(status_code=204)

    return router
# <<< EXAMPLE
