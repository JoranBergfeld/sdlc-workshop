import os
from typing import Literal

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .models import PRIORITY_RANK, Todo, TodoCreate
from .store import create_todo as store_create_todo
from .store import list_todos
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
        return sorted(todos, key=lambda todo: (PRIORITY_RANK[todo.priority.value], todo.created_at))
    return todos


@app.post("/todos", response_model=Todo, status_code=201)
def post_todo(payload: TodoCreate) -> Todo:
    return store_create_todo(title=payload.title, priority=payload.priority)
