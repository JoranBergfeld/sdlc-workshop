import os
from typing import Literal

from fastapi import FastAPI, HTTPException, Response, status
from fastapi.middleware.cors import CORSMiddleware

from .models import PRIORITY_RANK, Todo, TodoCreate, TodoUpdate
from .store import create_todo as store_create_todo
from .store import delete_todo as store_delete_todo
from .store import list_todos
from .store import update_todo as store_update_todo
from .version import get_version


app = FastAPI(title="SDLC Workshop Todo API")


def _allowed_origins() -> list[str]:
    frontend_origin = os.environ.get("FRONTEND_ORIGIN", "*")
    if frontend_origin == "*":
        return ["*"]
    return list(dict.fromkeys(["http://localhost:5173", frontend_origin]))


app.add_middleware(
    CORSMiddleware,
    allow_origins=_allowed_origins(),
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


def _configure_telemetry(fastapi_app: FastAPI) -> bool:
    """Enable Azure Monitor request/exception telemetry when a connection string is present.

    Activated in Azure (the Container App injects APPLICATIONINSIGHTS_CONNECTION_STRING).
    Imports are lazy so local dev and tests do not require the Azure packages at import time.
    """
    connection_string = os.environ.get("APPLICATIONINSIGHTS_CONNECTION_STRING")
    if not connection_string:
        return False
    from azure.monitor.opentelemetry import configure_azure_monitor
    from opentelemetry.instrumentation.fastapi import FastAPIInstrumentor

    configure_azure_monitor(connection_string=connection_string)
    FastAPIInstrumentor.instrument_app(fastapi_app)
    return True


TELEMETRY_ENABLED = _configure_telemetry(app)


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/version")
def version() -> dict[str, str]:
    return get_version()


@app.get("/todos", response_model=list[Todo])
def get_todos(sort: Literal["priority", "created"] = "created") -> list[Todo]:
    todos = list_todos()
    if sort == "priority":
        return sorted(todos, key=lambda todo: (PRIORITY_RANK[f"{todo.priority.value}_rank"], todo.created_at))
    return todos


@app.post("/todos", response_model=Todo, status_code=201)
def post_todo(payload: TodoCreate) -> Todo:
    return store_create_todo(title=payload.title, priority=payload.priority)


@app.patch("/todos/{todo_id}", response_model=Todo)
def patch_todo(todo_id: str, payload: TodoUpdate) -> Todo:
    updated = store_update_todo(todo_id, payload.model_dump(exclude_unset=True, exclude_none=True))
    if updated is None:
        raise HTTPException(status_code=404, detail="Todo not found")
    return updated


@app.delete("/todos/{todo_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_todo(todo_id: str) -> Response:
    deleted = store_delete_todo(todo_id)
    if not deleted:
        raise HTTPException(status_code=404, detail="Todo not found")
    return Response(status_code=status.HTTP_204_NO_CONTENT)
