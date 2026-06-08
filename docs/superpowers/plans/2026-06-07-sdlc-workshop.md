# SDLC Workshop Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the complete `sdlc-workshop-todo` reference repo — a Python (FastAPI) + React TODO app plus all Plan/Implement/Operate workshop materials (specs, Squad config + skills, Azure infra, SRE/Cloud-Agent loop assets, and facilitator docs) — so the 3-hour workshop can be run from a single repo.

**Architecture:** A FastAPI backend (in-memory store, Pydantic v2) and a React+TypeScript+Vite+Tailwind frontend implement a TODO app whose running example is a `priority` field. The same app is specced in the Plan station, built/extended by a pre-built Squad in the Implement station, and deployed to Azure (Container Apps + Static Web Apps) in the Operate station, where a deliberate regression drives a closed SRE-Agent → Issue → Copilot Cloud Agent → PR → redeploy loop. The backend surfaces its build SHA (`/version`) so the SRE Agent can ground its diagnosis.

**Tech Stack:** FastAPI / Python 3.12 / uv / pytest; React / TypeScript / Vite / Tailwind / Vitest + RTL; Docker; Azure Bicep (ACR, Container Apps, Static Web Apps, Log Analytics, Application Insights, metric alert); GitHub Actions; Squad CLI; Azure SRE Agent + GitHub Copilot coding agent.

**Phase dependency graph:**
- Phase 0 (bootstrap) → everything
- Phase 1 (backend) and Phase 2 (frontend) → Phase 0
- Phase 3 (infra/CI/CD) → Phases 1, 2
- Phase 4 (Plan materials) → Phase 1
- Phase 5 (Squad materials) → Phases 1, 2
- Phase 6 (Operate materials) → Phases 1, 3
- Phase 7 (facilitator/prereqs/validation) → all prior (authored last)

**Out of scope of this repo:** the slide deck (lives in a separate Deckio/slide repo) and the security-incident scenario (GHAS/MDASH are referenced only as "go further"). App persistence is intentionally in-memory.

---


---

## Phase 0: Repository Bootstrap

**Depends on:** nothing (run first).

### Task 0.1: Initialize the repository skeleton

**Files:**
- Create: `.gitignore`
- Create: `README.md` (placeholder; fleshed out in Phase 7)

- [ ] **Step 1: Initialize git**

Run: `git init -b main`
Expected: `Initialized empty Git repository in .../sdlc-workshop-todo/.git/` and the default branch is `main` (verify with `git branch --show-current` after the first commit; later phases and the CD workflow assume `main`).

- [ ] **Step 2: Create the directory skeleton**

```bash
mkdir -p app/backend/app app/backend/tests \
  app/frontend/src/components app/frontend/src/__tests__ \
  specs/openspec specs/speckit squad/skills infra/modules scripts \
  labs/01-plan labs/02-implement labs/03-sre facilitator \
  .github/workflows .github/ISSUE_TEMPLATE
```

- [ ] **Step 3: Create `.gitignore`**

```gitignore
# Python
__pycache__/
*.pyc
.venv/
.pytest_cache/
# Node
node_modules/
dist/
.vite/
# Env / secrets
.env
*.local
# Azure
.azure/
```

- [ ] **Step 4: Create placeholder `README.md`**

```markdown
# SDLC Workshop — TODO Reference Repo

A Python (FastAPI) + React reference app used across the Plan → Implement → Operate workshop.
Start with `prerequisites.md`, then the labs under `labs/`. Full design: `docs/plan.md`.
```

- [ ] **Step 5: Commit**

```bash
git add -A && git commit -m "chore: scaffold repo skeleton"
```
Expected: one commit created with the skeleton.


---

## Phase 1: Reference App — Backend (FastAPI)
**Depends on:** Phase 0

### Task 1.1: Add backend project metadata and health endpoint

**Files:**
- Create: `app/backend/pyproject.toml`
- Create: `app/backend/app/__init__.py`
- Create: `app/backend/app/main.py`
- Test: `app/backend/tests/test_health.py`

- [ ] **Step 1: Write the failing health test and uv project metadata**

Create `app/backend/pyproject.toml`:

```toml
[project]
name = "sdlc-workshop-backend"
version = "0.1.0"
description = "FastAPI todo API for the SDLC workshop reference app"
requires-python = ">=3.12"
dependencies = [
    "fastapi>=0.115.0,<1.0.0",
    "pydantic>=2.8.0,<3.0.0",
    "uvicorn[standard]>=0.30.0,<1.0.0",
]

[dependency-groups]
dev = [
    "httpx>=0.27.0,<1.0.0",
    "pytest>=8.3.0,<9.0.0",
]
```

Create `app/backend/tests/test_health.py`:

```python
from fastapi.testclient import TestClient

from app.main import app


client = TestClient(app)


def test_health_returns_ok() -> None:
    response = client.get("/health")

    assert response.status_code == 200
    assert response.json() == {"status": "ok"}
```

- [ ] **Step 2: Run the health test and verify it fails**

Run:

```bash
cd app/backend && uv run pytest tests/test_health.py -q
```

Expected output includes:

```text
E   ModuleNotFoundError: No module named 'app'
```

- [ ] **Step 3: Write the minimal health implementation**

Create an empty `app/backend/app/__init__.py`.

Create `app/backend/app/main.py`:

```python
from fastapi import FastAPI


app = FastAPI(title="SDLC Workshop Todo API")


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}
```

- [ ] **Step 4: Run the health test and verify it passes**

Run:

```bash
cd app/backend && uv run pytest tests/test_health.py -q
```

Expected output includes:

```text
1 passed
```

- [ ] **Step 5: Commit the health endpoint**

Run:

```bash
git add app/backend/pyproject.toml app/backend/app/__init__.py app/backend/app/main.py app/backend/tests/test_health.py && git commit -m "feat(backend): add health endpoint" -m "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
```

### Task 1.2: Add build version reporting

**Files:**
- Create: `app/backend/app/version.py`
- Modify: `app/backend/app/main.py`
- Test: `app/backend/tests/test_version.py`

- [ ] **Step 1: Write the failing version tests**

Create `app/backend/tests/test_version.py`:

```python
from fastapi.testclient import TestClient

from app.main import app
from app.version import get_version


client = TestClient(app)


def test_get_version_defaults_to_dev(monkeypatch) -> None:
    monkeypatch.delenv("BUILD_SHA", raising=False)

    assert get_version() == {"version": "dev", "commit": "dev"}

    response = client.get("/version")

    assert response.status_code == 200
    assert response.json() == {"version": "dev", "commit": "dev"}


def test_get_version_reads_build_sha(monkeypatch) -> None:
    monkeypatch.setenv("BUILD_SHA", "abc1234")

    assert get_version() == {"version": "abc1234", "commit": "abc1234"}

    response = client.get("/version")

    assert response.status_code == 200
    assert response.json() == {"version": "abc1234", "commit": "abc1234"}
```

- [ ] **Step 2: Run the version tests and verify they fail**

Run:

```bash
cd app/backend && uv run pytest tests/test_version.py -q
```

Expected output includes:

```text
E   ModuleNotFoundError: No module named 'app.version'
```

- [ ] **Step 3: Write the minimal version implementation**

Create `app/backend/app/version.py`:

```python
import os


def get_version() -> dict[str, str]:
    build_sha = os.environ.get("BUILD_SHA", "dev")
    return {"version": build_sha, "commit": build_sha}
```

Replace `app/backend/app/main.py` with:

```python
from fastapi import FastAPI

from .version import get_version


app = FastAPI(title="SDLC Workshop Todo API")


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/version")
def version() -> dict[str, str]:
    return get_version()
```

- [ ] **Step 4: Run the backend tests and verify they pass**

Run:

```bash
cd app/backend && uv run pytest tests/test_health.py tests/test_version.py -q
```

Expected output includes:

```text
3 passed
```

- [ ] **Step 5: Commit version reporting**

Run:

```bash
git add app/backend/app/main.py app/backend/app/version.py app/backend/tests/test_version.py && git commit -m "feat(backend): expose build version" -m "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
```

### Task 1.3: Add todo models and seeded in-memory store migration

**Files:**
- Create: `app/backend/app/models.py`
- Create: `app/backend/app/store.py`
- Test: `app/backend/tests/test_todos.py`

- [ ] **Step 1: Write the failing seeded migration test**

Create `app/backend/tests/test_todos.py`:

```python
from app.models import Priority
from app.store import list_todos, reset_store


def test_seeded_legacy_items_default_to_medium_priority() -> None:
    reset_store()

    todos = list_todos()

    assert len(todos) == 3
    assert [todo.title for todo in todos] == [
        "Draft workshop plan",
        "Review deployment guide",
        "Rehearse SRE demo",
    ]
    assert [todo.priority for todo in todos] == [
        Priority.medium,
        Priority.medium,
        Priority.medium,
    ]
```

- [ ] **Step 2: Run the seeded migration test and verify it fails**

Run:

```bash
cd app/backend && uv run pytest tests/test_todos.py -q
```

Expected output includes:

```text
E   ModuleNotFoundError: No module named 'app.models'
```

- [ ] **Step 3: Write the complete models and minimal seeded store implementation**

Create `app/backend/app/models.py` exactly as follows:

```python
from enum import Enum
from datetime import datetime, timezone
from pydantic import BaseModel, Field
import uuid

class Priority(str, Enum):
    low = "low"
    medium = "medium"
    high = "high"

# Lower rank sorts first when sort=priority (high first).
PRIORITY_RANK: dict[str, int] = {"high": 0, "medium": 1, "low": 2}

class Todo(BaseModel):
    id: str = Field(default_factory=lambda: uuid.uuid4().hex)
    title: str
    completed: bool = False
    priority: Priority = Priority.medium
    created_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))

class TodoCreate(BaseModel):
    title: str
    priority: Priority = Priority.medium

class TodoUpdate(BaseModel):
    title: str | None = None
    completed: bool | None = None
    priority: Priority | None = None
```

Create `app/backend/app/store.py`:

```python
from datetime import datetime, timezone
from typing import Any

from .models import Priority, Todo


_todos: list[Todo] = []


def seed() -> None:
    global _todos
    legacy_items: list[dict[str, Any]] = [
        {
            "id": "legacy-1",
            "title": "Draft workshop plan",
            "completed": False,
            "created_at": datetime(2026, 1, 1, 9, 0, tzinfo=timezone.utc),
        },
        {
            "id": "legacy-2",
            "title": "Review deployment guide",
            "completed": False,
            "created_at": datetime(2026, 1, 1, 9, 5, tzinfo=timezone.utc),
        },
        {
            "id": "legacy-3",
            "title": "Rehearse SRE demo",
            "completed": False,
            "created_at": datetime(2026, 1, 1, 9, 10, tzinfo=timezone.utc),
        },
    ]
    _todos = migrate_priorities(legacy_items)


def migrate_priorities(items: list[Todo | dict[str, Any]]) -> list[Todo]:
    migrated: list[Todo] = []
    for item in items:
        if isinstance(item, Todo):
            migrated.append(item)
            continue
        data = dict(item)
        data.setdefault("priority", Priority.medium)
        migrated.append(Todo.model_validate(data))
    return migrated


def reset_store() -> None:
    seed()


def list_todos() -> list[Todo]:
    return list(_todos)


seed()
```

- [ ] **Step 4: Run the backend tests and verify they pass**

Run:

```bash
cd app/backend && uv run pytest tests/test_health.py tests/test_version.py tests/test_todos.py -q
```

Expected output includes:

```text
4 passed
```

- [ ] **Step 5: Commit models and store migration**

Run:

```bash
git add app/backend/app/models.py app/backend/app/store.py app/backend/tests/test_todos.py && git commit -m "feat(backend): add todo models and store migration" -m "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
```

### Task 1.4: Add create, list, priority sort, and CORS support

**Files:**
- Modify: `app/backend/app/main.py`
- Modify: `app/backend/app/store.py`
- Test: `app/backend/tests/test_todos.py`

- [ ] **Step 1: Expand todo tests for create, default list order, and priority sorting**

Replace `app/backend/tests/test_todos.py` with:

```python
import pytest
from fastapi.testclient import TestClient

from app.main import app
from app.models import Priority
from app.store import list_todos, reset_store


client = TestClient(app)


@pytest.fixture(autouse=True)
def reset_between_tests() -> None:
    reset_store()
    yield
    reset_store()


def test_seeded_legacy_items_default_to_medium_priority() -> None:
    todos = list_todos()

    assert len(todos) == 3
    assert [todo.title for todo in todos] == [
        "Draft workshop plan",
        "Review deployment guide",
        "Rehearse SRE demo",
    ]
    assert [todo.priority for todo in todos] == [
        Priority.medium,
        Priority.medium,
        Priority.medium,
    ]


def test_create_todo_returns_201_and_defaults_to_medium() -> None:
    response = client.post("/todos", json={"title": "Add priority selector"})

    assert response.status_code == 201
    body = response.json()
    assert body["title"] == "Add priority selector"
    assert body["completed"] is False
    assert body["priority"] == "medium"
    assert isinstance(body["id"], str)
    assert isinstance(body["created_at"], str)


def test_list_todos_keeps_created_order_by_default() -> None:
    client.post("/todos", json={"title": "Low priority follow-up", "priority": "low"})
    client.post("/todos", json={"title": "High priority outage fix", "priority": "high"})

    response = client.get("/todos")

    assert response.status_code == 200
    assert [todo["title"] for todo in response.json()] == [
        "Draft workshop plan",
        "Review deployment guide",
        "Rehearse SRE demo",
        "Low priority follow-up",
        "High priority outage fix",
    ]


def test_list_todos_sort_priority_orders_high_medium_low() -> None:
    client.post("/todos", json={"title": "Low priority follow-up", "priority": "low"})
    client.post("/todos", json={"title": "High priority outage fix", "priority": "high"})

    response = client.get("/todos", params={"sort": "priority"})

    assert response.status_code == 200
    data = response.json()
    assert [todo["title"] for todo in data] == [
        "High priority outage fix",
        "Draft workshop plan",
        "Review deployment guide",
        "Rehearse SRE demo",
        "Low priority follow-up",
    ]
    assert [todo["priority"] for todo in data] == [
        "high",
        "medium",
        "medium",
        "medium",
        "low",
    ]
```

- [ ] **Step 2: Run the expanded todo tests and verify they fail**

Run:

```bash
cd app/backend && uv run pytest tests/test_todos.py -q
```

Expected output includes:

```text
E       assert 404 == 201
```

- [ ] **Step 3: Write the create/list implementation and CORS configuration**

Replace `app/backend/app/store.py` with:

```python
from datetime import datetime, timezone
from typing import Any

from .models import Priority, Todo


_todos: list[Todo] = []


def seed() -> None:
    global _todos
    legacy_items: list[dict[str, Any]] = [
        {
            "id": "legacy-1",
            "title": "Draft workshop plan",
            "completed": False,
            "created_at": datetime(2026, 1, 1, 9, 0, tzinfo=timezone.utc),
        },
        {
            "id": "legacy-2",
            "title": "Review deployment guide",
            "completed": False,
            "created_at": datetime(2026, 1, 1, 9, 5, tzinfo=timezone.utc),
        },
        {
            "id": "legacy-3",
            "title": "Rehearse SRE demo",
            "completed": False,
            "created_at": datetime(2026, 1, 1, 9, 10, tzinfo=timezone.utc),
        },
    ]
    _todos = migrate_priorities(legacy_items)


def migrate_priorities(items: list[Todo | dict[str, Any]]) -> list[Todo]:
    migrated: list[Todo] = []
    for item in items:
        if isinstance(item, Todo):
            migrated.append(item)
            continue
        data = dict(item)
        data.setdefault("priority", Priority.medium)
        migrated.append(Todo.model_validate(data))
    return migrated


def reset_store() -> None:
    seed()


def list_todos() -> list[Todo]:
    return list(_todos)


def create_todo(title: str, priority: Priority) -> Todo:
    todo = Todo(title=title, priority=priority)
    _todos.append(todo)
    return todo


seed()
```

Replace `app/backend/app/main.py` with:

```python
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
```

- [ ] **Step 4: Run the backend tests and verify they pass**

Run:

```bash
cd app/backend && uv run pytest tests/test_health.py tests/test_version.py tests/test_todos.py -q
```

Expected output includes:

```text
7 passed
```

- [ ] **Step 5: Commit create/list endpoints**

Run:

```bash
git add app/backend/app/main.py app/backend/app/store.py app/backend/tests/test_todos.py && git commit -m "feat(backend): add todo create and list endpoints" -m "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
```

### Task 1.5: Add partial todo updates

**Files:**
- Modify: `app/backend/app/main.py`
- Modify: `app/backend/app/store.py`
- Test: `app/backend/tests/test_todos.py`

- [ ] **Step 1: Expand todo tests for patch success and patch 404**

Replace `app/backend/tests/test_todos.py` with:

```python
import pytest
from fastapi.testclient import TestClient

from app.main import app
from app.models import Priority
from app.store import list_todos, reset_store


client = TestClient(app)


@pytest.fixture(autouse=True)
def reset_between_tests() -> None:
    reset_store()
    yield
    reset_store()


def test_seeded_legacy_items_default_to_medium_priority() -> None:
    todos = list_todos()

    assert len(todos) == 3
    assert [todo.title for todo in todos] == [
        "Draft workshop plan",
        "Review deployment guide",
        "Rehearse SRE demo",
    ]
    assert [todo.priority for todo in todos] == [
        Priority.medium,
        Priority.medium,
        Priority.medium,
    ]


def test_create_todo_returns_201_and_defaults_to_medium() -> None:
    response = client.post("/todos", json={"title": "Add priority selector"})

    assert response.status_code == 201
    body = response.json()
    assert body["title"] == "Add priority selector"
    assert body["completed"] is False
    assert body["priority"] == "medium"
    assert isinstance(body["id"], str)
    assert isinstance(body["created_at"], str)


def test_list_todos_keeps_created_order_by_default() -> None:
    client.post("/todos", json={"title": "Low priority follow-up", "priority": "low"})
    client.post("/todos", json={"title": "High priority outage fix", "priority": "high"})

    response = client.get("/todos")

    assert response.status_code == 200
    assert [todo["title"] for todo in response.json()] == [
        "Draft workshop plan",
        "Review deployment guide",
        "Rehearse SRE demo",
        "Low priority follow-up",
        "High priority outage fix",
    ]


def test_list_todos_sort_priority_orders_high_medium_low() -> None:
    client.post("/todos", json={"title": "Low priority follow-up", "priority": "low"})
    client.post("/todos", json={"title": "High priority outage fix", "priority": "high"})

    response = client.get("/todos", params={"sort": "priority"})

    assert response.status_code == 200
    data = response.json()
    assert [todo["title"] for todo in data] == [
        "High priority outage fix",
        "Draft workshop plan",
        "Review deployment guide",
        "Rehearse SRE demo",
        "Low priority follow-up",
    ]
    assert [todo["priority"] for todo in data] == [
        "high",
        "medium",
        "medium",
        "medium",
        "low",
    ]


def test_patch_todo_updates_partial_fields() -> None:
    created = client.post(
        "/todos",
        json={"title": "Add sort toggle", "priority": "low"},
    ).json()

    response = client.patch(
        f"/todos/{created['id']}",
        json={"completed": True, "priority": "high"},
    )

    assert response.status_code == 200
    body = response.json()
    assert body["id"] == created["id"]
    assert body["title"] == "Add sort toggle"
    assert body["completed"] is True
    assert body["priority"] == "high"

    listed = next(todo for todo in client.get("/todos").json() if todo["id"] == created["id"])
    assert listed == body


def test_patch_todo_ignores_explicit_null_fields() -> None:
    created = client.post(
        "/todos",
        json={"title": "Keep priority", "priority": "high"},
    ).json()

    response = client.patch(
        f"/todos/{created['id']}",
        json={"title": None, "priority": None},
    )

    assert response.status_code == 200
    body = response.json()
    assert body["title"] == "Keep priority"
    assert body["priority"] == "high"

    sorted_response = client.get("/todos", params={"sort": "priority"})
    assert sorted_response.status_code == 200


def test_patch_todo_returns_404_for_missing_id() -> None:
    response = client.patch("/todos/missing-id", json={"completed": True})

    assert response.status_code == 404
    assert response.json() == {"detail": "Todo not found"}
```

- [ ] **Step 2: Run the expanded todo tests and verify they fail**

Run:

```bash
cd app/backend && uv run pytest tests/test_todos.py -q
```

Expected output includes:

```text
E       assert 405 == 200
```

- [ ] **Step 3: Write the patch implementation**

Replace `app/backend/app/store.py` with:

```python
from datetime import datetime, timezone
from typing import Any

from .models import Priority, Todo


_todos: list[Todo] = []


def seed() -> None:
    global _todos
    legacy_items: list[dict[str, Any]] = [
        {
            "id": "legacy-1",
            "title": "Draft workshop plan",
            "completed": False,
            "created_at": datetime(2026, 1, 1, 9, 0, tzinfo=timezone.utc),
        },
        {
            "id": "legacy-2",
            "title": "Review deployment guide",
            "completed": False,
            "created_at": datetime(2026, 1, 1, 9, 5, tzinfo=timezone.utc),
        },
        {
            "id": "legacy-3",
            "title": "Rehearse SRE demo",
            "completed": False,
            "created_at": datetime(2026, 1, 1, 9, 10, tzinfo=timezone.utc),
        },
    ]
    _todos = migrate_priorities(legacy_items)


def migrate_priorities(items: list[Todo | dict[str, Any]]) -> list[Todo]:
    migrated: list[Todo] = []
    for item in items:
        if isinstance(item, Todo):
            migrated.append(item)
            continue
        data = dict(item)
        data.setdefault("priority", Priority.medium)
        migrated.append(Todo.model_validate(data))
    return migrated


def reset_store() -> None:
    seed()


def list_todos() -> list[Todo]:
    return list(_todos)


def create_todo(title: str, priority: Priority) -> Todo:
    todo = Todo(title=title, priority=priority)
    _todos.append(todo)
    return todo


def update_todo(todo_id: str, updates: dict[str, object]) -> Todo | None:
    for index, todo in enumerate(_todos):
        if todo.id == todo_id:
            updated = todo.model_copy(update=updates)
            _todos[index] = updated
            return updated
    return None


seed()
```

Replace `app/backend/app/main.py` with:

```python
import os
from typing import Literal

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware

from .models import PRIORITY_RANK, Todo, TodoCreate, TodoUpdate
from .store import create_todo as store_create_todo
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


@app.patch("/todos/{todo_id}", response_model=Todo)
def patch_todo(todo_id: str, payload: TodoUpdate) -> Todo:
    updated = store_update_todo(todo_id, payload.model_dump(exclude_unset=True, exclude_none=True))
    if updated is None:
        raise HTTPException(status_code=404, detail="Todo not found")
    return updated
```

- [ ] **Step 4: Run the backend tests and verify they pass**

Run:

```bash
cd app/backend && uv run pytest tests/test_health.py tests/test_version.py tests/test_todos.py -q
```

Expected output includes:

```text
9 passed
```

- [ ] **Step 5: Commit patch support**

Run:

```bash
git add app/backend/app/main.py app/backend/app/store.py app/backend/tests/test_todos.py && git commit -m "feat(backend): support partial todo updates" -m "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
```

### Task 1.6: Add delete endpoint and container packaging

**Files:**
- Create: `app/backend/Dockerfile`
- Modify: `app/backend/app/main.py`
- Modify: `app/backend/app/store.py`
- Test: `app/backend/tests/test_todos.py`

- [ ] **Step 1: Expand todo tests for delete success and delete 404**

Replace `app/backend/tests/test_todos.py` with:

```python
import pytest
from fastapi.testclient import TestClient

from app.main import app
from app.models import Priority
from app.store import list_todos, reset_store


client = TestClient(app)


@pytest.fixture(autouse=True)
def reset_between_tests() -> None:
    reset_store()
    yield
    reset_store()


def test_seeded_legacy_items_default_to_medium_priority() -> None:
    todos = list_todos()

    assert len(todos) == 3
    assert [todo.title for todo in todos] == [
        "Draft workshop plan",
        "Review deployment guide",
        "Rehearse SRE demo",
    ]
    assert [todo.priority for todo in todos] == [
        Priority.medium,
        Priority.medium,
        Priority.medium,
    ]


def test_create_todo_returns_201_and_defaults_to_medium() -> None:
    response = client.post("/todos", json={"title": "Add priority selector"})

    assert response.status_code == 201
    body = response.json()
    assert body["title"] == "Add priority selector"
    assert body["completed"] is False
    assert body["priority"] == "medium"
    assert isinstance(body["id"], str)
    assert isinstance(body["created_at"], str)


def test_list_todos_keeps_created_order_by_default() -> None:
    client.post("/todos", json={"title": "Low priority follow-up", "priority": "low"})
    client.post("/todos", json={"title": "High priority outage fix", "priority": "high"})

    response = client.get("/todos")

    assert response.status_code == 200
    assert [todo["title"] for todo in response.json()] == [
        "Draft workshop plan",
        "Review deployment guide",
        "Rehearse SRE demo",
        "Low priority follow-up",
        "High priority outage fix",
    ]


def test_list_todos_sort_priority_orders_high_medium_low() -> None:
    client.post("/todos", json={"title": "Low priority follow-up", "priority": "low"})
    client.post("/todos", json={"title": "High priority outage fix", "priority": "high"})

    response = client.get("/todos", params={"sort": "priority"})

    assert response.status_code == 200
    data = response.json()
    assert [todo["title"] for todo in data] == [
        "High priority outage fix",
        "Draft workshop plan",
        "Review deployment guide",
        "Rehearse SRE demo",
        "Low priority follow-up",
    ]
    assert [todo["priority"] for todo in data] == [
        "high",
        "medium",
        "medium",
        "medium",
        "low",
    ]


def test_patch_todo_updates_partial_fields() -> None:
    created = client.post(
        "/todos",
        json={"title": "Add sort toggle", "priority": "low"},
    ).json()

    response = client.patch(
        f"/todos/{created['id']}",
        json={"completed": True, "priority": "high"},
    )

    assert response.status_code == 200
    body = response.json()
    assert body["id"] == created["id"]
    assert body["title"] == "Add sort toggle"
    assert body["completed"] is True
    assert body["priority"] == "high"

    listed = next(todo for todo in client.get("/todos").json() if todo["id"] == created["id"])
    assert listed == body


def test_patch_todo_ignores_explicit_null_fields() -> None:
    created = client.post(
        "/todos",
        json={"title": "Keep priority", "priority": "high"},
    ).json()

    response = client.patch(
        f"/todos/{created['id']}",
        json={"title": None, "priority": None},
    )

    assert response.status_code == 200
    body = response.json()
    assert body["title"] == "Keep priority"
    assert body["priority"] == "high"

    sorted_response = client.get("/todos", params={"sort": "priority"})
    assert sorted_response.status_code == 200


def test_patch_todo_returns_404_for_missing_id() -> None:
    response = client.patch("/todos/missing-id", json={"completed": True})

    assert response.status_code == 404
    assert response.json() == {"detail": "Todo not found"}


def test_delete_todo_returns_204_and_removes_item() -> None:
    created = client.post("/todos", json={"title": "Delete me"}).json()

    response = client.delete(f"/todos/{created['id']}")

    assert response.status_code == 204
    assert response.content == b""
    ids = [todo["id"] for todo in client.get("/todos").json()]
    assert created["id"] not in ids


def test_delete_todo_returns_404_for_missing_id() -> None:
    response = client.delete("/todos/missing-id")

    assert response.status_code == 404
    assert response.json() == {"detail": "Todo not found"}
```

- [ ] **Step 2: Run the expanded todo tests and verify they fail**

Run:

```bash
cd app/backend && uv run pytest tests/test_todos.py -q
```

Expected output includes:

```text
E       assert 405 == 204
```

- [ ] **Step 3: Write the delete implementation and Dockerfile**

Replace `app/backend/app/store.py` with:

```python
from datetime import datetime, timezone
from typing import Any

from .models import Priority, Todo


_todos: list[Todo] = []


def seed() -> None:
    global _todos
    legacy_items: list[dict[str, Any]] = [
        {
            "id": "legacy-1",
            "title": "Draft workshop plan",
            "completed": False,
            "created_at": datetime(2026, 1, 1, 9, 0, tzinfo=timezone.utc),
        },
        {
            "id": "legacy-2",
            "title": "Review deployment guide",
            "completed": False,
            "created_at": datetime(2026, 1, 1, 9, 5, tzinfo=timezone.utc),
        },
        {
            "id": "legacy-3",
            "title": "Rehearse SRE demo",
            "completed": False,
            "created_at": datetime(2026, 1, 1, 9, 10, tzinfo=timezone.utc),
        },
    ]
    _todos = migrate_priorities(legacy_items)


def migrate_priorities(items: list[Todo | dict[str, Any]]) -> list[Todo]:
    migrated: list[Todo] = []
    for item in items:
        if isinstance(item, Todo):
            migrated.append(item)
            continue
        data = dict(item)
        data.setdefault("priority", Priority.medium)
        migrated.append(Todo.model_validate(data))
    return migrated


def reset_store() -> None:
    seed()


def list_todos() -> list[Todo]:
    return list(_todos)


def create_todo(title: str, priority: Priority) -> Todo:
    todo = Todo(title=title, priority=priority)
    _todos.append(todo)
    return todo


def update_todo(todo_id: str, updates: dict[str, object]) -> Todo | None:
    for index, todo in enumerate(_todos):
        if todo.id == todo_id:
            updated = todo.model_copy(update=updates)
            _todos[index] = updated
            return updated
    return None


def delete_todo(todo_id: str) -> bool:
    for index, todo in enumerate(_todos):
        if todo.id == todo_id:
            del _todos[index]
            return True
    return False


seed()
```

Replace `app/backend/app/main.py` with:

```python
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
```

Create `app/backend/Dockerfile`:

```dockerfile
FROM python:3.12-slim

ARG BUILD_SHA=dev
ENV BUILD_SHA=${BUILD_SHA}
ENV PYTHONUNBUFFERED=1

WORKDIR /app

COPY pyproject.toml ./
RUN pip install --no-cache-dir uv \
    && uv sync --no-dev --no-install-project

COPY app ./app

EXPOSE 8000
CMD ["uv", "run", "--no-sync", "uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
```

- [ ] **Step 4: Run the backend tests and verify they pass**

Run:

```bash
cd app/backend && uv run pytest tests/test_health.py tests/test_version.py tests/test_todos.py -q
```

Expected output includes:

```text
11 passed
```

- [ ] **Step 5: Build the backend container and verify BUILD_SHA is accepted**

Run:

```bash
cd app/backend && docker build --build-arg BUILD_SHA=abc1234 -t sdlc-workshop-backend:test .
```

Expected output includes:

```text
naming to docker.io/library/sdlc-workshop-backend:test
```

- [ ] **Step 6: Commit delete support and Docker packaging**

Run:

```bash
git add app/backend/Dockerfile app/backend/app/main.py app/backend/app/store.py app/backend/tests/test_todos.py && git commit -m "feat(backend): add delete endpoint and docker packaging" -m "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
```

### Task 1.7: Add optional Application Insights instrumentation

Without this, the FastAPI backend emits no request telemetry, so the Phase 3 Application Insights `requests/failed` alert (the trigger for the whole Operate loop) never fires. Instrumentation is **env-gated**: it only activates when `APPLICATIONINSIGHTS_CONNECTION_STRING` is set (Phase 3 injects it into the Container App), so local runs and tests are unaffected.

**Files:**
- Modify: `app/backend/pyproject.toml`
- Modify: `app/backend/app/main.py`
- Test: `app/backend/tests/test_telemetry.py`

- [ ] **Step 1: Write the failing test**

Create `app/backend/tests/test_telemetry.py`:

```python
import importlib


def test_telemetry_disabled_by_default(monkeypatch) -> None:
    monkeypatch.delenv("APPLICATIONINSIGHTS_CONNECTION_STRING", raising=False)
    main = importlib.reload(importlib.import_module("app.main"))
    assert main.TELEMETRY_ENABLED is False


def test_app_still_serves_health_without_telemetry() -> None:
    from fastapi.testclient import TestClient
    from app.main import app

    response = TestClient(app).get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `cd app/backend && uv run pytest tests/test_telemetry.py -v`
Expected: FAIL with `AttributeError: module 'app.main' has no attribute 'TELEMETRY_ENABLED'`.

- [ ] **Step 3: Add the Azure Monitor dependency**

In `app/backend/pyproject.toml`, add `azure-monitor-opentelemetry` to `dependencies`:

```toml
dependencies = [
    "fastapi>=0.115.0,<1.0.0",
    "pydantic>=2.8.0,<3.0.0",
    "uvicorn[standard]>=0.30.0,<1.0.0",
    "azure-monitor-opentelemetry>=1.6.0,<2.0.0",
]
```

- [ ] **Step 4: Add the env-gated instrumentation to `app/backend/app/main.py`**

Immediately after the `app.add_middleware(CORSMiddleware, ...)` block, add:

```python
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
```

- [ ] **Step 5: Run the test to verify it passes**

Run: `cd app/backend && uv run pytest tests/test_telemetry.py -v`
Expected: PASS (both tests green).

- [ ] **Step 6: Commit**

```bash
git add app/backend/pyproject.toml app/backend/app/main.py app/backend/tests/test_telemetry.py && git commit -m "feat(backend): add env-gated Application Insights instrumentation" -m "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
```

> **Operate-loop note:** because a 5xx response is recorded by the FastAPI OpenTelemetry instrumentation as a failed request, the Phase 6 broken handler's HTTP 500 increments App Insights `requests/failed`, which fires the Phase 3 metric alert and starts the SRE Agent loop. The `/version` build SHA lets the SRE Agent correlate the failure to the deployed commit.


---

## Phase 2: Reference App — Frontend (React + TypeScript + Vite + Tailwind)

**Depends on:** Phase 0, Phase 1 (API contract)

### Task 2.1: Scaffold the Vite React frontend

**Files:**
- Create: `app/frontend/package.json`
- Create: `app/frontend/index.html`
- Create: `app/frontend/vite.config.ts`
- Create: `app/frontend/tailwind.config.js`
- Create: `app/frontend/src/index.css`
- Create: `app/frontend/src/main.tsx`
- Create: `app/frontend/src/App.tsx`

- [ ] **Step 1: Create `app/frontend/package.json`**

```json
{
  "name": "sdlc-workshop-todo-frontend",
  "version": "0.1.0",
  "private": true,
  "scripts": {
    "dev": "vite",
    "build": "vite build",
    "preview": "vite preview",
    "test": "vitest run"
  },
  "dependencies": {
    "react": "18.3.1",
    "react-dom": "18.3.1"
  },
  "devDependencies": {
    "@testing-library/dom": "10.4.0",
    "@testing-library/react": "16.1.0",
    "@types/react": "18.3.12",
    "@types/react-dom": "18.3.1",
    "@vitejs/plugin-react": "4.3.3",
    "autoprefixer": "10.4.20",
    "jsdom": "25.0.1",
    "postcss": "8.4.49",
    "tailwindcss": "3.4.17",
    "typescript": "5.6.3",
    "vite": "5.4.11",
    "vitest": "2.1.5"
  },
  "postcss": {
    "plugins": {
      "tailwindcss": {},
      "autoprefixer": {}
    }
  }
}
```

- [ ] **Step 2: Create `app/frontend/index.html`**

```html
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>SDLC Workshop Todo</title>
  </head>
  <body class="bg-slate-100">
    <div id="root"></div>
    <script type="module" src="/src/main.tsx"></script>
  </body>
</html>
```

- [ ] **Step 3: Create `app/frontend/vite.config.ts`**

```ts
import react from '@vitejs/plugin-react';
import { defineConfig } from 'vite';
import { configDefaults } from 'vitest/config';

export default defineConfig({
  plugins: [react()],
  test: {
    environment: 'jsdom',
    globals: true,
    exclude: [...configDefaults.exclude, 'dist'],
  },
});
```

- [ ] **Step 4: Create Tailwind config and global CSS**

`app/frontend/tailwind.config.js`:

```js
/** @type {import('tailwindcss').Config} */
module.exports = {
  content: ['./index.html', './src/**/*.{ts,tsx}'],
  theme: {
    extend: {},
  },
  plugins: [],
};
```

`app/frontend/src/index.css`:

```css
@tailwind base;
@tailwind components;
@tailwind utilities;

@layer base {
  body {
    @apply min-h-screen text-slate-900 antialiased;
  }

  button,
  input,
  select {
    @apply focus:outline-none focus:ring-2 focus:ring-blue-500 focus:ring-offset-2;
  }
}
```

- [ ] **Step 5: Create the initial React entrypoint and app shell**

`app/frontend/src/main.tsx`:

```tsx
import React from 'react';
import ReactDOM from 'react-dom/client';
import { App } from './App';
import './index.css';

ReactDOM.createRoot(document.getElementById('root') as HTMLElement).render(
  <React.StrictMode>
    <App />
  </React.StrictMode>,
);
```

`app/frontend/src/App.tsx`:

```tsx
export function App() {
  return (
    <main className="mx-auto max-w-3xl px-4 py-10">
      <section className="rounded-2xl bg-white p-6 shadow-sm ring-1 ring-slate-200">
        <p className="text-sm font-semibold uppercase tracking-wide text-blue-700">
          SDLC Workshop
        </p>
        <h1 className="mt-2 text-3xl font-bold text-slate-950">Todo priority reference app</h1>
        <p className="mt-3 text-slate-600">
          Frontend scaffold is ready. The API client and todo components are added in later tasks.
        </p>
      </section>
    </main>
  );
}
```

- [ ] **Step 6: Install frontend dependencies for local verification**

Run: `cd app/frontend && npm install`

Expected: PASS with npm printing an `added ... packages` summary and no `ERR!` lines. This generates `app/frontend/package-lock.json`, which CI/CD (`npm ci`) requires — commit it in Step 8.

- [ ] **Step 7: Run the empty Vitest project smoke check**

Run: `cd app/frontend && npm run test -- --passWithNoTests`

Expected: PASS with output containing:

```text
No test files found, exiting with code 0
```

- [ ] **Step 8: Commit the scaffold**

```bash
git add app/frontend/package.json app/frontend/package-lock.json app/frontend/index.html app/frontend/vite.config.ts app/frontend/tailwind.config.js app/frontend/src/index.css app/frontend/src/main.tsx app/frontend/src/App.tsx && git commit -m "chore(frontend): scaffold vite app"
```

### Task 2.2: Add typed backend API client

**Files:**
- Create: `app/frontend/src/types.ts`
- Create: `app/frontend/src/api.ts`
- Test: `app/frontend/src/__tests__/api.test.ts`

- [ ] **Step 1: Write the failing API client tests**

Create `app/frontend/src/__tests__/api.test.ts`:

```ts
import { afterEach, beforeEach, describe, expect, test, vi } from 'vitest';
import { createTodo, deleteTodo, getTodos, getVersion, updateTodo } from '../api';
import type { Todo } from '../types';

let fetchMock: ReturnType<typeof vi.fn>;

const todo: Todo = {
  id: 'todo-1',
  title: 'Write workshop plan',
  completed: false,
  priority: 'high',
  created_at: '2026-06-07T12:00:00.000Z',
};

function mockJsonResponse(data: unknown, status = 200) {
  fetchMock.mockResolvedValueOnce({
    ok: status >= 200 && status < 300,
    status,
    json: vi.fn().mockResolvedValue(data),
  } as unknown as Response);
}

describe('api client', () => {
  beforeEach(() => {
    fetchMock = vi.fn();
    vi.stubGlobal('fetch', fetchMock);
  });

  afterEach(() => {
    vi.unstubAllGlobals();
    vi.restoreAllMocks();
  });

  test('getTodos calls the backend without a query by default', async () => {
    mockJsonResponse([todo]);

    await expect(getTodos()).resolves.toEqual([todo]);

    expect(fetchMock).toHaveBeenCalledWith('http://localhost:8000/todos', {
      method: 'GET',
    });
  });

  test('getTodos includes sort=priority when requested', async () => {
    mockJsonResponse([todo]);

    await expect(getTodos('priority')).resolves.toEqual([todo]);

    expect(fetchMock).toHaveBeenCalledWith('http://localhost:8000/todos?sort=priority', {
      method: 'GET',
    });
  });

  test('createTodo posts title and priority using backend field names', async () => {
    mockJsonResponse(todo, 201);

    await expect(createTodo('Write workshop plan', 'high')).resolves.toEqual(todo);

    expect(fetchMock).toHaveBeenCalledWith('http://localhost:8000/todos', {
      method: 'POST',
      body: JSON.stringify({ title: 'Write workshop plan', priority: 'high' }),
      headers: { 'Content-Type': 'application/json' },
    });
  });

  test('updateTodo patches the requested todo', async () => {
    const updatedTodo: Todo = { ...todo, completed: true, priority: 'medium' };
    mockJsonResponse(updatedTodo);

    await expect(updateTodo('todo-1', { completed: true, priority: 'medium' })).resolves.toEqual(
      updatedTodo,
    );

    expect(fetchMock).toHaveBeenCalledWith('http://localhost:8000/todos/todo-1', {
      method: 'PATCH',
      body: JSON.stringify({ completed: true, priority: 'medium' }),
      headers: { 'Content-Type': 'application/json' },
    });
  });

  test('deleteTodo sends a DELETE request', async () => {
    fetchMock.mockResolvedValueOnce({
      ok: true,
      status: 204,
      json: vi.fn(),
    } as unknown as Response);

    await expect(deleteTodo('todo-1')).resolves.toBeUndefined();

    expect(fetchMock).toHaveBeenCalledWith('http://localhost:8000/todos/todo-1', {
      method: 'DELETE',
    });
  });

  test('getVersion reads the backend build version', async () => {
    const version = { version: 'abc123', commit: 'abc123' };
    mockJsonResponse(version);

    await expect(getVersion()).resolves.toEqual(version);

    expect(fetchMock).toHaveBeenCalledWith('http://localhost:8000/version', {
      method: 'GET',
    });
  });
});
```

- [ ] **Step 2: Run the API client test and verify it fails**

Run: `cd app/frontend && npm run test -- src/__tests__/api.test.ts`

Expected: FAIL with output containing:

```text
Error: Failed to resolve import "../api" from "src/__tests__/api.test.ts"
```

- [ ] **Step 3: Create the typed API client implementation**

`app/frontend/src/types.ts`:

```ts
export type Priority = 'low' | 'medium' | 'high';

export interface Todo {
  id: string;
  title: string;
  completed: boolean;
  priority: Priority;
  created_at: string;
}
```

`app/frontend/src/api.ts`:

```ts
/// <reference types="vite/client" />

import type { Priority, Todo } from './types';

export type TodoSort = 'created' | 'priority';
export type TodoPatch = Partial<Pick<Todo, 'title' | 'completed' | 'priority'>>;

export interface VersionInfo {
  version: string;
  commit: string;
}

const API_BASE_URL = (import.meta.env.VITE_API_BASE_URL ?? 'http://localhost:8000').replace(
  /\/$/,
  '',
);

async function request<T>(path: string, options: RequestInit): Promise<T> {
  const init: RequestInit = { ...options };

  if (init.body) {
    init.headers = {
      'Content-Type': 'application/json',
      ...(init.headers as Record<string, string> | undefined),
    };
  }

  const response = await fetch(`${API_BASE_URL}${path}`, init);

  if (!response.ok) {
    throw new Error(`API request failed with status ${response.status}`);
  }

  if (response.status === 204) {
    return undefined as T;
  }

  return response.json() as Promise<T>;
}

export function getTodos(sort?: TodoSort): Promise<Todo[]> {
  const query = sort ? `?sort=${encodeURIComponent(sort)}` : '';
  return request<Todo[]>(`/todos${query}`, { method: 'GET' });
}

export function createTodo(title: string, priority: Priority): Promise<Todo> {
  return request<Todo>('/todos', {
    method: 'POST',
    body: JSON.stringify({ title, priority }),
  });
}

export function updateTodo(id: string, patch: TodoPatch): Promise<Todo> {
  return request<Todo>(`/todos/${encodeURIComponent(id)}`, {
    method: 'PATCH',
    body: JSON.stringify(patch),
  });
}

export function deleteTodo(id: string): Promise<void> {
  return request<void>(`/todos/${encodeURIComponent(id)}`, { method: 'DELETE' });
}

export function getVersion(): Promise<VersionInfo> {
  return request<VersionInfo>('/version', { method: 'GET' });
}
```

- [ ] **Step 4: Run the API client test and verify it passes**

Run: `cd app/frontend && npm run test -- src/__tests__/api.test.ts`

Expected: PASS with output containing:

```text
✓ src/__tests__/api.test.ts (6 tests)
```

- [ ] **Step 5: Commit the API client**

```bash
git add app/frontend/src/types.ts app/frontend/src/api.ts app/frontend/src/__tests__/api.test.ts && git commit -m "feat(frontend): add todo api client"
```

### Task 2.3: Add todo list display components

**Files:**
- Create: `app/frontend/src/components/PrioritySelect.tsx`
- Create: `app/frontend/src/components/TodoItem.tsx`
- Create: `app/frontend/src/components/TodoList.tsx`
- Test: `app/frontend/src/__tests__/TodoList.test.tsx`

- [ ] **Step 1: Write the failing todo list component tests**

Create `app/frontend/src/__tests__/TodoList.test.tsx`:

```tsx
import { render, screen, within } from '@testing-library/react';
import { describe, expect, test, vi } from 'vitest';
import { TodoList } from '../components/TodoList';
import type { Todo } from '../types';

const todos: Todo[] = [
  {
    id: 'low-1',
    title: 'Polish lab guide',
    completed: false,
    priority: 'low',
    created_at: '2026-06-07T09:00:00.000Z',
  },
  {
    id: 'high-1',
    title: 'Fix production incident',
    completed: false,
    priority: 'high',
    created_at: '2026-06-07T10:00:00.000Z',
  },
  {
    id: 'medium-1',
    title: 'Review squad config',
    completed: true,
    priority: 'medium',
    created_at: '2026-06-07T11:00:00.000Z',
  },
];

function renderTodoList(sortMode: 'created' | 'priority' = 'created') {
  render(
    <TodoList
      todos={todos}
      sortMode={sortMode}
      onToggleComplete={vi.fn()}
      onDelete={vi.fn()}
    />,
  );
}

describe('TodoList', () => {
  test('renders todo titles and priority badges', () => {
    renderTodoList();

    expect(screen.getByText('Polish lab guide')).toBeTruthy();
    expect(screen.getByText('Fix production incident')).toBeTruthy();
    expect(screen.getByText('Review squad config')).toBeTruthy();
    expect(screen.getByText('low')).toBeTruthy();
    expect(screen.getByText('high')).toBeTruthy();
    expect(screen.getByText('medium')).toBeTruthy();
  });

  test('shows high-priority items first when sorted by priority', () => {
    renderTodoList('priority');

    const items = screen.getAllByRole('listitem');

    expect(within(items[0]).getByText('Fix production incident')).toBeTruthy();
    expect(within(items[1]).getByText('Review squad config')).toBeTruthy();
    expect(within(items[2]).getByText('Polish lab guide')).toBeTruthy();
  });
});
```

- [ ] **Step 2: Run the todo list test and verify it fails**

Run: `cd app/frontend && npm run test -- src/__tests__/TodoList.test.tsx`

Expected: FAIL with output containing:

```text
Error: Failed to resolve import "../components/TodoList" from "src/__tests__/TodoList.test.tsx"
```

- [ ] **Step 3: Create the todo list display components**

`app/frontend/src/components/PrioritySelect.tsx`:

```tsx
import type { Priority } from '../types';

const priorities: Priority[] = ['low', 'medium', 'high'];

interface PrioritySelectProps {
  value: Priority;
  onChange: (priority: Priority) => void;
  id?: string;
  label?: string;
  disabled?: boolean;
}

export function PrioritySelect({
  value,
  onChange,
  id = 'priority',
  label = 'Priority',
  disabled = false,
}: PrioritySelectProps) {
  return (
    <label htmlFor={id} className="flex flex-col gap-1 text-sm font-medium text-slate-700">
      {label}
      <select
        id={id}
        value={value}
        disabled={disabled}
        onChange={(event) => onChange(event.target.value as Priority)}
        className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-slate-900 shadow-sm disabled:cursor-not-allowed disabled:bg-slate-100"
      >
        {priorities.map((priority) => (
          <option key={priority} value={priority}>
            {priority}
          </option>
        ))}
      </select>
    </label>
  );
}
```

`app/frontend/src/components/TodoItem.tsx`:

```tsx
import type { Priority, Todo } from '../types';

const priorityClasses: Record<Priority, string> = {
  high: 'bg-red-100 text-red-800 ring-red-200',
  medium: 'bg-amber-100 text-amber-800 ring-amber-200',
  low: 'bg-emerald-100 text-emerald-800 ring-emerald-200',
};

interface TodoItemProps {
  todo: Todo;
  onToggleComplete: (id: string, completed: boolean) => void;
  onDelete: (id: string) => void;
}

export function TodoItem({ todo, onToggleComplete, onDelete }: TodoItemProps) {
  return (
    <li className="flex items-start justify-between gap-4 rounded-xl border border-slate-200 bg-white p-4 shadow-sm">
      <div className="flex min-w-0 flex-1 items-start gap-3">
        <input
          type="checkbox"
          checked={todo.completed}
          onChange={(event) => onToggleComplete(todo.id, event.target.checked)}
          aria-label={`Mark ${todo.title} complete`}
          className="mt-1 h-4 w-4 rounded border-slate-300 text-blue-600"
        />
        <div className="min-w-0">
          <p
            className={
              todo.completed
                ? 'break-words text-base font-medium text-slate-500 line-through'
                : 'break-words text-base font-medium text-slate-950'
            }
          >
            {todo.title}
          </p>
          <span
            className={`mt-2 inline-flex rounded-full px-2.5 py-1 text-xs font-semibold ring-1 ${priorityClasses[todo.priority]}`}
          >
            {todo.priority}
          </span>
        </div>
      </div>
      <button
        type="button"
        onClick={() => onDelete(todo.id)}
        className="rounded-lg border border-slate-300 px-3 py-2 text-sm font-semibold text-slate-700 hover:bg-slate-50"
      >
        Delete
      </button>
    </li>
  );
}
```

`app/frontend/src/components/TodoList.tsx`:

```tsx
import type { Priority, Todo } from '../types';
import { TodoItem } from './TodoItem';

export type SortMode = 'created' | 'priority';

const priorityRank: Record<Priority, number> = {
  high: 0,
  medium: 1,
  low: 2,
};

interface TodoListProps {
  todos: Todo[];
  sortMode: SortMode;
  onToggleComplete: (id: string, completed: boolean) => void;
  onDelete: (id: string) => void;
}

function visibleTodos(todos: Todo[], sortMode: SortMode): Todo[] {
  if (sortMode === 'created') {
    return todos;
  }

  return [...todos].sort((left, right) => {
    const priorityDelta = priorityRank[left.priority] - priorityRank[right.priority];

    if (priorityDelta !== 0) {
      return priorityDelta;
    }

    return left.created_at.localeCompare(right.created_at);
  });
}

export function TodoList({ todos, sortMode, onToggleComplete, onDelete }: TodoListProps) {
  const items = visibleTodos(todos, sortMode);

  if (items.length === 0) {
    return <p className="rounded-xl bg-slate-50 p-4 text-sm text-slate-600">No todos yet.</p>;
  }

  return (
    <ul className="space-y-3">
      {items.map((todo) => (
        <TodoItem
          key={todo.id}
          todo={todo}
          onToggleComplete={onToggleComplete}
          onDelete={onDelete}
        />
      ))}
    </ul>
  );
}
```

- [ ] **Step 4: Run the todo list test and verify it passes**

Run: `cd app/frontend && npm run test -- src/__tests__/TodoList.test.tsx`

Expected: PASS with output containing:

```text
✓ src/__tests__/TodoList.test.tsx (2 tests)
```

- [ ] **Step 5: Commit the todo list components**

```bash
git add app/frontend/src/components/PrioritySelect.tsx app/frontend/src/components/TodoItem.tsx app/frontend/src/components/TodoList.tsx app/frontend/src/__tests__/TodoList.test.tsx && git commit -m "feat(frontend): add todo list components"
```

### Task 2.4: Add todo creation form

**Files:**
- Create: `app/frontend/src/components/AddTodoForm.tsx`
- Test: `app/frontend/src/__tests__/AddTodoForm.test.tsx`

- [ ] **Step 1: Write the failing add form test**

Create `app/frontend/src/__tests__/AddTodoForm.test.tsx`:

```tsx
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { describe, expect, test, vi } from 'vitest';
import { AddTodoForm } from '../components/AddTodoForm';

describe('AddTodoForm', () => {
  test('submitting calls createTodo with title and priority and clears on success', async () => {
    const createTodo = vi.fn().mockResolvedValue(true);
    render(<AddTodoForm onCreate={createTodo} />);

    const titleInput = screen.getByLabelText('Todo title') as HTMLInputElement;
    fireEvent.change(titleInput, {
      target: { value: 'Ship the workshop app' },
    });
    fireEvent.change(screen.getByLabelText('Priority'), {
      target: { value: 'high' },
    });
    fireEvent.click(screen.getByRole('button', { name: /add todo/i }));

    await waitFor(() => {
      expect(createTodo).toHaveBeenCalledWith('Ship the workshop app', 'high');
    });
    await waitFor(() => {
      expect(titleInput.value).toBe('');
    });
  });

  test('keeps the typed title when creation fails', async () => {
    const createTodo = vi.fn().mockResolvedValue(false);
    render(<AddTodoForm onCreate={createTodo} />);

    const titleInput = screen.getByLabelText('Todo title') as HTMLInputElement;
    fireEvent.change(titleInput, {
      target: { value: 'Retry me' },
    });
    fireEvent.click(screen.getByRole('button', { name: /add todo/i }));

    await waitFor(() => {
      expect(createTodo).toHaveBeenCalledWith('Retry me', 'medium');
    });
    expect(titleInput.value).toBe('Retry me');
  });
});
```

- [ ] **Step 2: Run the add form test and verify it fails**

Run: `cd app/frontend && npm run test -- src/__tests__/AddTodoForm.test.tsx`

Expected: FAIL with output containing:

```text
Error: Failed to resolve import "../components/AddTodoForm" from "src/__tests__/AddTodoForm.test.tsx"
```

- [ ] **Step 3: Create the add form implementation**

Create `app/frontend/src/components/AddTodoForm.tsx`:

```tsx
import { FormEvent, useState } from 'react';
import type { Priority } from '../types';
import { PrioritySelect } from './PrioritySelect';

interface AddTodoFormProps {
  onCreate: (title: string, priority: Priority) => Promise<boolean> | boolean;
}

export function AddTodoForm({ onCreate }: AddTodoFormProps) {
  const [title, setTitle] = useState('');
  const [priority, setPriority] = useState<Priority>('medium');
  const [isSubmitting, setIsSubmitting] = useState(false);

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();

    const trimmedTitle = title.trim();

    if (!trimmedTitle) {
      return;
    }

    setIsSubmitting(true);

    try {
      const created = await onCreate(trimmedTitle, priority);
      if (created) {
        setTitle('');
        setPriority('medium');
      }
    } finally {
      setIsSubmitting(false);
    }
  }

  return (
    <form onSubmit={handleSubmit} className="grid gap-4 rounded-xl bg-slate-50 p-4">
      <label htmlFor="todo-title" className="flex flex-col gap-1 text-sm font-medium text-slate-700">
        Todo title
        <input
          id="todo-title"
          type="text"
          value={title}
          onChange={(event) => setTitle(event.target.value)}
          placeholder="Add a workshop task"
          disabled={isSubmitting}
          className="rounded-lg border border-slate-300 px-3 py-2 text-slate-900 shadow-sm disabled:cursor-not-allowed disabled:bg-slate-100"
        />
      </label>
      <div className="grid gap-3 sm:grid-cols-[1fr_auto] sm:items-end">
        <PrioritySelect value={priority} onChange={setPriority} disabled={isSubmitting} />
        <button
          type="submit"
          disabled={isSubmitting || title.trim().length === 0}
          className="rounded-lg bg-blue-700 px-4 py-2 font-semibold text-white shadow-sm hover:bg-blue-800 disabled:cursor-not-allowed disabled:bg-slate-400"
        >
          {isSubmitting ? 'Adding…' : 'Add todo'}
        </button>
      </div>
    </form>
  );
}
```

- [ ] **Step 4: Run the add form test and verify it passes**

Run: `cd app/frontend && npm run test -- src/__tests__/AddTodoForm.test.tsx`

Expected: PASS with output containing:

```text
✓ src/__tests__/AddTodoForm.test.tsx (1 test)
```

- [ ] **Step 5: Commit the add form**

```bash
git add app/frontend/src/components/AddTodoForm.tsx app/frontend/src/__tests__/AddTodoForm.test.tsx && git commit -m "feat(frontend): add todo creation form"
```

### Task 2.5: Wire the full frontend app state to the backend API

**Files:**
- Create: `app/frontend/src/components/SortToggle.tsx`
- Modify: `app/frontend/src/App.tsx`
- Test: `app/frontend/src/__tests__/api.test.ts`
- Test: `app/frontend/src/__tests__/TodoList.test.tsx`
- Test: `app/frontend/src/__tests__/AddTodoForm.test.tsx`

- [ ] **Step 1: Create the sort toggle component**

Create `app/frontend/src/components/SortToggle.tsx`:

```tsx
import type { SortMode } from './TodoList';

interface SortToggleProps {
  value: SortMode;
  onChange: (sortMode: SortMode) => void;
}

export function SortToggle({ value, onChange }: SortToggleProps) {
  const buttonClass = (sortMode: SortMode) =>
    sortMode === value
      ? 'rounded-lg bg-blue-700 px-3 py-2 text-sm font-semibold text-white shadow-sm'
      : 'rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm font-semibold text-slate-700 hover:bg-slate-50';

  return (
    <div className="flex items-center gap-2" aria-label="Todo sort order">
      <span className="text-sm font-medium text-slate-700">Sort</span>
      <button type="button" className={buttonClass('created')} onClick={() => onChange('created')}>
        Created
      </button>
      <button type="button" className={buttonClass('priority')} onClick={() => onChange('priority')}>
        Priority
      </button>
    </div>
  );
}
```

- [ ] **Step 2: Replace the app shell with API-backed state wiring**

Replace `app/frontend/src/App.tsx` with:

```tsx
import { useCallback, useEffect, useState } from 'react';
import { AddTodoForm } from './components/AddTodoForm';
import { SortToggle } from './components/SortToggle';
import { SortMode, TodoList } from './components/TodoList';
import { createTodo, deleteTodo, getTodos, getVersion, updateTodo } from './api';
import type { Priority, Todo } from './types';

export function App() {
  const [todos, setTodos] = useState<Todo[]>([]);
  const [sortMode, setSortMode] = useState<SortMode>('created');
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [version, setVersion] = useState<string | null>(null);

  const refreshTodos = useCallback(async () => {
    setIsLoading(true);
    setError(null);

    try {
      const nextTodos = await getTodos(sortMode);
      setTodos(nextTodos);
    } catch {
      setError('Could not load todos. Confirm the backend is running on http://localhost:8000.');
    } finally {
      setIsLoading(false);
    }
  }, [sortMode]);

  useEffect(() => {
    void refreshTodos();
  }, [refreshTodos]);

  useEffect(() => {
    void getVersion()
      .then((info) => setVersion(info.version))
      .catch(() => setVersion(null));
  }, []);

  async function handleCreate(title: string, priority: Priority): Promise<boolean> {
    setError(null);

    try {
      await createTodo(title, priority);
      await refreshTodos();
      return true;
    } catch {
      setError('Could not create the todo. Try again after the backend is available.');
      return false;
    }
  }

  async function handleToggleComplete(id: string, completed: boolean) {
    setError(null);

    try {
      const updatedTodo = await updateTodo(id, { completed });
      setTodos((currentTodos) =>
        currentTodos.map((todo) => (todo.id === updatedTodo.id ? updatedTodo : todo)),
      );
    } catch {
      setError('Could not update the todo. Try again after the backend is available.');
    }
  }

  async function handleDelete(id: string) {
    setError(null);

    try {
      await deleteTodo(id);
      setTodos((currentTodos) => currentTodos.filter((todo) => todo.id !== id));
    } catch {
      setError('Could not delete the todo. Try again after the backend is available.');
    }
  }

  return (
    <main className="mx-auto max-w-3xl px-4 py-10">
      <section className="rounded-2xl bg-white p-6 shadow-sm ring-1 ring-slate-200">
        <div className="flex flex-col gap-4 sm:flex-row sm:items-start sm:justify-between">
          <div>
            <p className="text-sm font-semibold uppercase tracking-wide text-blue-700">
              SDLC Workshop
            </p>
            <h1 className="mt-2 text-3xl font-bold text-slate-950">Todo priority reference app</h1>
            <p className="mt-3 text-slate-600">
              Add todos with low, medium, or high priority and sort them high to low.
            </p>
          </div>
          {version ? (
            <p className="rounded-full bg-slate-100 px-3 py-1 text-xs font-medium text-slate-600">
              Build {version}
            </p>
          ) : null}
        </div>

        <div className="mt-6">
          <AddTodoForm onCreate={handleCreate} />
        </div>

        <div className="mt-6 flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
          <h2 className="text-xl font-semibold text-slate-950">Todos</h2>
          <SortToggle value={sortMode} onChange={setSortMode} />
        </div>

        {error ? (
          <p className="mt-4 rounded-lg border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-800">
            {error}
          </p>
        ) : null}

        <div className="mt-4">
          {isLoading ? (
            <p className="rounded-xl bg-slate-50 p-4 text-sm text-slate-600">Loading todos…</p>
          ) : (
            <TodoList
              todos={todos}
              sortMode={sortMode}
              onToggleComplete={handleToggleComplete}
              onDelete={handleDelete}
            />
          )}
        </div>
      </section>
    </main>
  );
}
```

- [ ] **Step 3: Run the API client test to confirm the sort query contract still passes**

Run: `cd app/frontend && npm run test -- src/__tests__/api.test.ts`

Expected: PASS with output containing:

```text
✓ src/__tests__/api.test.ts (6 tests)
```

- [ ] **Step 4: Run the todo list test to confirm priority ordering still passes**

Run: `cd app/frontend && npm run test -- src/__tests__/TodoList.test.tsx`

Expected: PASS with output containing:

```text
✓ src/__tests__/TodoList.test.tsx (2 tests)
```

- [ ] **Step 5: Run the add form test to confirm create wiring still passes**

Run: `cd app/frontend && npm run test -- src/__tests__/AddTodoForm.test.tsx`

Expected: PASS with output containing:

```text
✓ src/__tests__/AddTodoForm.test.tsx (2 tests)
```

- [ ] **Step 6: Add an App-level create-failure test**

This locks the async wiring so a failed create surfaces an error, retains the typed title, and never produces an unhandled promise rejection.

Create `app/frontend/src/__tests__/App.test.tsx`:

```tsx
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, test, vi } from 'vitest';
import { App } from '../App';
import { createTodo, deleteTodo, getTodos, getVersion, updateTodo } from '../api';

vi.mock('../api', () => ({
  getTodos: vi.fn(),
  getVersion: vi.fn(),
  createTodo: vi.fn(),
  updateTodo: vi.fn(),
  deleteTodo: vi.fn(),
}));

const mockedGetTodos = vi.mocked(getTodos);
const mockedGetVersion = vi.mocked(getVersion);
const mockedCreateTodo = vi.mocked(createTodo);
const mockedUpdateTodo = vi.mocked(updateTodo);
const mockedDeleteTodo = vi.mocked(deleteTodo);

const rejections: unknown[] = [];
function trackRejection(event: PromiseRejectionEvent) {
  rejections.push(event.reason);
}

beforeEach(() => {
  rejections.length = 0;
  window.addEventListener('unhandledrejection', trackRejection);
  mockedGetTodos.mockResolvedValue([]);
  mockedGetVersion.mockResolvedValue({ version: 'dev', commit: 'dev' });
  mockedUpdateTodo.mockResolvedValue({
    id: 'x',
    title: 'x',
    completed: true,
    priority: 'medium',
    created_at: '2026-06-07T09:00:00.000Z',
  });
  mockedDeleteTodo.mockResolvedValue(undefined);
});

afterEach(() => {
  window.removeEventListener('unhandledrejection', trackRejection);
  vi.clearAllMocks();
});

describe('App', () => {
  test('surfaces an error and keeps input when creating a todo fails', async () => {
    mockedCreateTodo.mockRejectedValue(new Error('backend down'));
    render(<App />);

    await waitFor(() => {
      expect(screen.getByText('No todos yet.')).toBeTruthy();
    });

    const titleInput = screen.getByLabelText('Todo title') as HTMLInputElement;
    fireEvent.change(titleInput, { target: { value: 'Retry me' } });
    fireEvent.click(screen.getByRole('button', { name: /add todo/i }));

    await waitFor(() => {
      expect(
        screen.getByText('Could not create the todo. Try again after the backend is available.'),
      ).toBeTruthy();
    });

    expect(titleInput.value).toBe('Retry me');

    await new Promise((resolve) => setTimeout(resolve, 0));
    expect(rejections).toEqual([]);
  });
});
```

- [ ] **Step 7: Run the full frontend test suite**

Run: `cd app/frontend && npm run test`

Expected: PASS with output containing:

```text
Test Files  4 passed (4)
Tests  11 passed (11)
```

- [ ] **Step 8: Commit the app wiring**

```bash
git add app/frontend/src/components/SortToggle.tsx app/frontend/src/App.tsx app/frontend/src/components/AddTodoForm.tsx app/frontend/src/__tests__/AddTodoForm.test.tsx app/frontend/src/__tests__/App.test.tsx && git commit -m "feat(frontend): wire todos app to api"
```

### Task 2.9: Tag the "priority feature complete" skip-ahead checkpoint

**Files:**
- None (creates a git branch)

This branch is the skip-ahead checkpoint the facilitator points stuck participants at (referenced in Phase 7 / `facilitator/notes.md`).

- [ ] **Step 1: Create the checkpoint branch at the current state**

Run:

```bash
git switch main
git branch -f checkpoint/02-priority-complete
```

Expected: `git branch --list 'checkpoint/*'` lists `checkpoint/02-priority-complete`. It points at the commit where the backend + frontend priority feature is complete, so a participant can start the Implement or Operate section from a known-good app.


---

## Phase 3: Infra, Scripts & CI/CD
**Depends on:** Phase 1 (backend image), Phase 2 (frontend build)

> **Validation tooling:** the verification steps below use `shellcheck` (shell), `actionlint` (workflows), and a Python `yaml` parse. These are optional dev-only linters. If one is not installed, fall back to: `bash -n <script>` for shell syntax, `python3 -c "import yaml,sys; yaml.safe_load(open(sys.argv[1]))" <file>` for YAML, and `az bicep build` for Bicep. Install the optional linters with `sudo apt-get install -y shellcheck` and `go install github.com/rhysd/actionlint/cmd/actionlint@latest` (or `brew install shellcheck actionlint`).

### Task 3.1: Provision Azure infrastructure with Bicep

**Files:**
- Create: `infra/main.bicep`
- Modify: none
- Test: `infra/main.bicep` with Bicep build and Azure deployment what-if

- [ ] **Step 1: Write `infra/main.bicep`**

Replace `infra/main.bicep` with this complete file:

```bicep
@description('Azure region for regional resources.')
param location string = resourceGroup().location

@description('Lowercase prefix used for resource names. Use letters, numbers, and hyphens.')
param namePrefix string

@description('Backend container image to run in Azure Container Apps.')
param backendImage string = 'mcr.microsoft.com/azuredocs/containerapps-helloworld:latest'

@description('Backend HTTP port exposed by the FastAPI container.')
param backendPort int = 8000

@description('Minimum number of backend replicas kept warm.')
param minReplicas int = 1

@description('Git build SHA exposed through the backend BUILD_SHA environment variable.')
param buildSha string = 'dev'

@description('Allowed production frontend origin for backend CORS.')
param frontendOrigin string = '*'

var cleanPrefix = take(replace(replace(toLower(namePrefix), '-', ''), '_', ''), 32)
var uniqueSuffix = uniqueString(resourceGroup().id, namePrefix)
var acrName = take('${cleanPrefix}${uniqueSuffix}', 50)
var logAnalyticsName = take('${namePrefix}-law-${uniqueSuffix}', 63)
var appInsightsName = take('${namePrefix}-appi-${uniqueSuffix}', 64)
var containerEnvName = take('${namePrefix}-aca-env-${uniqueSuffix}', 32)
var containerAppName = take('${namePrefix}-backend', 32)
var staticWebAppName = take('${namePrefix}-swa-${uniqueSuffix}', 60)
var staticWebAppLocation = 'eastus2'
var alertName = take('${namePrefix}-backend-5xx', 64)
var commonTags = {
  workshop: 'sdlc'
  app: namePrefix
}

resource acr 'Microsoft.ContainerRegistry/registries@2023-07-01' = {
  name: acrName
  location: location
  tags: union(commonTags, {
    component: 'registry'
  })
  sku: {
    name: 'Basic'
  }
  properties: {
    adminUserEnabled: true
  }
}

resource logAnalytics 'Microsoft.OperationalInsights/workspaces@2022-10-01' = {
  name: logAnalyticsName
  location: location
  tags: union(commonTags, {
    component: 'observability'
  })
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 30
    features: {
      enableLogAccessUsingOnlyResourcePermissions: true
    }
  }
}

resource appInsights 'Microsoft.Insights/components@2020-02-02' = {
  name: appInsightsName
  location: location
  kind: 'web'
  tags: union(commonTags, {
    component: 'observability'
  })
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: logAnalytics.id
    publicNetworkAccessForIngestion: 'Enabled'
    publicNetworkAccessForQuery: 'Enabled'
  }
}

resource containerEnv 'Microsoft.App/managedEnvironments@2023-05-01' = {
  name: containerEnvName
  location: location
  tags: union(commonTags, {
    component: 'containerapps'
  })
  properties: {
    appLogsConfiguration: {
      destination: 'log-analytics'
      logAnalyticsConfiguration: {
        customerId: logAnalytics.properties.customerId
        sharedKey: logAnalytics.listKeys().primarySharedKey
      }
    }
  }
}

resource backend 'Microsoft.App/containerApps@2023-05-01' = {
  name: containerAppName
  location: location
  tags: union(commonTags, {
    component: 'backend'
  })
  properties: {
    managedEnvironmentId: containerEnv.id
    configuration: {
      activeRevisionsMode: 'Single'
      ingress: {
        external: true
        targetPort: backendPort
        transport: 'auto'
        allowInsecure: false
        traffic: [
          {
            latestRevision: true
            weight: 100
          }
        ]
      }
      registries: [
        {
          server: acr.properties.loginServer
          username: acr.name
          passwordSecretRef: 'acr-password'
        }
      ]
      secrets: [
        {
          name: 'acr-password'
          value: acr.listCredentials().passwords[0].value
        }
      ]
    }
    template: {
      containers: [
        {
          name: 'backend'
          image: backendImage
          env: [
            {
              name: 'BUILD_SHA'
              value: buildSha
            }
            {
              name: 'FRONTEND_ORIGIN'
              value: frontendOrigin
            }
            {
              name: 'APPLICATIONINSIGHTS_CONNECTION_STRING'
              value: appInsights.properties.ConnectionString
            }
          ]
          resources: {
            cpu: json('0.5')
            memory: '1Gi'
          }
        }
      ]
      scale: {
        minReplicas: minReplicas
        maxReplicas: 3
      }
    }
  }
}

resource staticWebApp 'Microsoft.Web/staticSites@2022-09-01' = {
  name: staticWebAppName
  location: staticWebAppLocation
  tags: union(commonTags, {
    component: 'frontend'
  })
  sku: {
    name: 'Free'
    tier: 'Free'
  }
  properties: {}
}

resource backend5xxAlert 'Microsoft.Insights/metricAlerts@2018-03-01' = {
  name: alertName
  location: 'global'
  tags: union(commonTags, {
    component: 'observability'
  })
  properties: {
    description: 'Auto-resolving alert for backend 5xx responses observed in Application Insights request telemetry.'
    severity: 2
    enabled: true
    scopes: [
      appInsights.id
    ]
    targetResourceType: 'Microsoft.Insights/components'
    targetResourceRegion: location
    evaluationFrequency: 'PT1M'
    windowSize: 'PT5M'
    autoMitigate: true
    criteria: {
      'odata.type': 'Microsoft.Azure.Monitor.SingleResourceMultipleMetricCriteria'
      allOf: [
        {
          name: 'Backend5xxRequests'
          metricNamespace: 'microsoft.insights/components'
          metricName: 'requests/failed'
          dimensions: [
            {
              name: 'request/resultCode'
              operator: 'Include'
              values: [
                '500'
                '501'
                '502'
                '503'
                '504'
                '505'
              ]
            }
          ]
          operator: 'GreaterThan'
          threshold: 0
          timeAggregation: 'Count'
          criterionType: 'StaticThresholdCriterion'
        }
      ]
    }
    actions: []
  }
}

output acrLoginServer string = acr.properties.loginServer
output backendUrl string = 'https://${backend.properties.configuration.ingress.fqdn}'
output swaUrl string = 'https://${staticWebApp.properties.defaultHostname}'
```

- [ ] **Step 2: Validate the Bicep template**

Run:

```bash
az group create --name rg-sdlc-workshop --location westeurope --tags workshop=sdlc
az bicep build -f infra/main.bicep
az deployment group what-if \
  --resource-group rg-sdlc-workshop \
  --template-file infra/main.bicep \
  --parameters location=westeurope namePrefix=sdlcworkshop buildSha=validation backendImage=mcr.microsoft.com/azuredocs/containerapps-helloworld:latest frontendOrigin='*'
rm -f infra/main.json
```

Expected:

```text
az bicep build exits 0 and emits no errors.
az deployment group what-if exits 0 and lists Create changes for Microsoft.ContainerRegistry/registries, Microsoft.OperationalInsights/workspaces, Microsoft.Insights/components, Microsoft.App/managedEnvironments, Microsoft.App/containerApps, Microsoft.Web/staticSites, and Microsoft.Insights/metricAlerts.
```

- [ ] **Step 3: Commit the infrastructure template**

Run:

```bash
git add infra/main.bicep && git commit -m "feat(infra): add Azure deployment template"
```

Expected: Git creates one commit with subject `feat(infra): add Azure deployment template`.

### Task 3.2: Add day-before preflight checks

**Files:**
- Create: `scripts/preflight.sh`
- Modify: none
- Test: `scripts/preflight.sh` with Bash syntax check and ShellCheck

- [ ] **Step 1: Write `scripts/preflight.sh`**

Replace `scripts/preflight.sh` with this complete file:

```bash
#!/usr/bin/env bash
set -euo pipefail

required_providers=(
  Microsoft.App
  Microsoft.OperationalInsights
  Microsoft.Insights
  Microsoft.ContainerRegistry
  Microsoft.Web
)

required_tools=(
  docker
  node
  npm
  python3.12
  uv
)

print_section() {
  printf '\n==> %s\n' "$1"
}

require_command() {
  local command_name="$1"

  if ! command -v "$command_name" >/dev/null 2>&1; then
    printf 'Missing required command: %s\n' "$command_name" >&2
    exit 1
  fi
}

print_section "Checking Azure CLI login and active subscription"
require_command az

if ! az account show >/dev/null 2>&1; then
  printf 'Azure CLI is not logged in. Run: az login\n' >&2
  exit 1
fi

az account show --query "{subscription:name, subscriptionId:id, tenantId:tenantId}" -o table

subscription_id=$(az account show --query id -o tsv)
if [[ -z "$subscription_id" ]]; then
  printf 'Azure CLI did not return an active subscription id.\n' >&2
  exit 1
fi

print_section "Registering required Azure resource providers"
for namespace in "${required_providers[@]}"; do
  registration_state=$(az provider show --namespace "$namespace" --query registrationState -o tsv 2>/dev/null || true)

  if [[ "$registration_state" == "Registered" ]]; then
    printf '%s already registered.\n' "$namespace"
  else
    printf 'Registering %s...\n' "$namespace"
    az provider register --namespace "$namespace" --wait >/dev/null
    printf '%s registered.\n' "$namespace"
  fi
done

print_section "Checking GitHub CLI authentication"
require_command gh

if ! gh auth status >/dev/null 2>&1; then
  printf 'GitHub CLI is not authenticated. Run: gh auth login\n' >&2
  exit 1
fi

printf 'GitHub CLI authentication OK.\n'

print_section "Checking Copilot coding agent prerequisites"
repo_slug=$(gh repo view --json nameWithOwner --jq .nameWithOwner 2>/dev/null || true)
if [[ -z "$repo_slug" ]]; then
  printf 'Could not resolve the current GitHub repository. Run this inside the cloned workshop repo.\n' >&2
  exit 1
fi
printf 'Repository: %s\n' "$repo_slug"
if ! gh api "repos/$repo_slug" >/dev/null 2>&1; then
  printf 'Cannot reach %s via the GitHub API. Check your gh auth scopes (need repo access).\n' "$repo_slug" >&2
  exit 1
fi
printf 'Copilot coding agent must be enabled for this repo. Verify at:\n'
printf '  https://github.com/%s/settings/copilot/coding_agent\n' "$repo_slug"
printf 'Model availability for the Squad is validated by `squad doctor` below.\n'

print_section "Checking local developer tools"
for tool in "${required_tools[@]}"; do
  require_command "$tool"
  version_output=$("$tool" --version 2>/dev/null | head -n 1 || true)
  printf '%s found: %s\n' "$tool" "${version_output:-version unavailable}"
done

if ! docker info >/dev/null 2>&1; then
  printf 'Docker CLI is installed, but the Docker daemon is not reachable.\n' >&2
  exit 1
fi

print_section "Running Squad health check"
require_command squad
squad doctor

print_section "Preflight complete"
printf 'Run this script the day before the workshop so provider registration, auth, Docker, models, and Squad setup are ready.\n'
```

- [ ] **Step 2: Mark the script executable**

Run:

```bash
chmod +x scripts/preflight.sh
```

Expected: Command exits 0 with no output.

- [ ] **Step 3: Validate the preflight script**

Run:

```bash
bash -n scripts/preflight.sh
shellcheck scripts/preflight.sh
```

Expected: Both commands exit 0 with no output.

- [ ] **Step 4: Commit the preflight script**

Run:

```bash
git add scripts/preflight.sh && git commit -m "chore(scripts): add workshop preflight checks"
```

Expected: Git creates one commit with subject `chore(scripts): add workshop preflight checks`.

### Task 3.3: Add deploy script

**Files:**
- Create: `scripts/deploy.sh`
- Modify: none
- Test: `scripts/deploy.sh` with Bash syntax check and ShellCheck

- [ ] **Step 1: Write `scripts/deploy.sh`**

Replace `scripts/deploy.sh` with this complete file:

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
RESOURCE_GROUP="${RESOURCE_GROUP:-rg-sdlc-workshop}"
LOCATION="${LOCATION:-westeurope}"
NAME_PREFIX="${NAME_PREFIX:-sdlcworkshop}"
IMAGE_REPOSITORY="${IMAGE_REPOSITORY:-todo-backend}"
BUILD_SHA=$(git -C "$ROOT_DIR" rev-parse HEAD)
BICEP_FILE="$ROOT_DIR/infra/main.bicep"
BACKEND_DIR="$ROOT_DIR/app/backend"
FRONTEND_DIR="$ROOT_DIR/app/frontend"

log() {
  printf '\n==> %s\n' "$1"
}

require_command() {
  local command_name="$1"

  if ! command -v "$command_name" >/dev/null 2>&1; then
    printf 'Missing required command: %s\n' "$command_name" >&2
    exit 1
  fi
}

require_command az
require_command docker
require_command git
require_command npm
require_command node

log "Ensuring Azure resource group exists"
az group create --name "$RESOURCE_GROUP" --location "$LOCATION" --tags workshop=sdlc >/dev/null

log "Bootstrapping infrastructure so Azure Container Registry exists"
az deployment group create \
  --name infra-bootstrap \
  --resource-group "$RESOURCE_GROUP" \
  --template-file "$BICEP_FILE" \
  --parameters location="$LOCATION" namePrefix="$NAME_PREFIX" buildSha="$BUILD_SHA" frontendOrigin='*' \
  >/dev/null

ACR_LOGIN_SERVER=$(az deployment group show \
  --name infra-bootstrap \
  --resource-group "$RESOURCE_GROUP" \
  --query properties.outputs.acrLoginServer.value \
  -o tsv)

if [[ -z "$ACR_LOGIN_SERVER" ]]; then
  printf 'Bicep deployment did not return acrLoginServer.\n' >&2
  exit 1
fi

ACR_NAME=${ACR_LOGIN_SERVER%%.*}
BACKEND_IMAGE="$ACR_LOGIN_SERVER/$IMAGE_REPOSITORY:$BUILD_SHA"

log "Building backend image $BACKEND_IMAGE"
docker build \
  --build-arg BUILD_SHA="$BUILD_SHA" \
  --tag "$BACKEND_IMAGE" \
  "$BACKEND_DIR"

log "Pushing backend image to Azure Container Registry"
az acr login --name "$ACR_NAME" >/dev/null
docker push "$BACKEND_IMAGE"

log "Deploying infrastructure with the workshop backend image"
az deployment group create \
  --name infra \
  --resource-group "$RESOURCE_GROUP" \
  --template-file "$BICEP_FILE" \
  --parameters location="$LOCATION" namePrefix="$NAME_PREFIX" backendImage="$BACKEND_IMAGE" buildSha="$BUILD_SHA" frontendOrigin="${FRONTEND_ORIGIN:-*}" \
  >/dev/null

BACKEND_URL=$(az deployment group show \
  --name infra \
  --resource-group "$RESOURCE_GROUP" \
  --query properties.outputs.backendUrl.value \
  -o tsv)
if [[ -z "$BACKEND_URL" ]]; then
  printf 'Deployment did not return a backend URL.\n' >&2
  exit 1
fi

SWA_URL=$(az deployment group show \
  --name infra \
  --resource-group "$RESOURCE_GROUP" \
  --query properties.outputs.swaUrl.value \
  -o tsv)
if [[ -z "$SWA_URL" ]]; then
  printf 'Deployment did not return a Static Web App URL.\n' >&2
  exit 1
fi

if [[ -z "${FRONTEND_ORIGIN:-}" ]]; then
  FRONTEND_ORIGIN="$SWA_URL"
  log "Updating backend CORS origin to $FRONTEND_ORIGIN"
  az deployment group create \
    --name infra \
    --resource-group "$RESOURCE_GROUP" \
    --template-file "$BICEP_FILE" \
    --parameters location="$LOCATION" namePrefix="$NAME_PREFIX" backendImage="$BACKEND_IMAGE" buildSha="$BUILD_SHA" frontendOrigin="$FRONTEND_ORIGIN" \
    >/dev/null
fi

log "Building frontend against $BACKEND_URL"
(
  cd "$FRONTEND_DIR"
  npm ci
  VITE_API_BASE_URL="$BACKEND_URL" npm run build
)

SWA_NAME=$(az staticwebapp list \
  --resource-group "$RESOURCE_GROUP" \
  --query "[?tags.workshop=='sdlc' && tags.component=='frontend'].name | [0]" \
  -o tsv)

if [[ -z "$SWA_NAME" ]]; then
  printf 'Could not find a Static Web App tagged workshop=sdlc and component=frontend.\n' >&2
  exit 1
fi

SWA_TOKEN=$(az staticwebapp secrets list \
  --name "$SWA_NAME" \
  --resource-group "$RESOURCE_GROUP" \
  --query properties.apiKey \
  -o tsv)

if [[ -z "$SWA_TOKEN" ]]; then
  printf 'Could not read the Static Web App deployment token.\n' >&2
  exit 1
fi

log "Deploying frontend to Azure Static Web Apps"
npm exec --yes --package @azure/static-web-apps-cli@latest -- swa deploy "$FRONTEND_DIR/dist" \
  --deployment-token "$SWA_TOKEN" \
  --env production

printf '\nDeployment complete.\nBackend: %s\nFrontend: %s\nBuild SHA: %s\n' "$BACKEND_URL" "$SWA_URL" "$BUILD_SHA"
```

- [ ] **Step 2: Mark the script executable**

Run:

```bash
chmod +x scripts/deploy.sh
```

Expected: Command exits 0 with no output.

- [ ] **Step 3: Validate the deploy script**

Run:

```bash
bash -n scripts/deploy.sh
shellcheck scripts/deploy.sh
```

Expected: Both commands exit 0 with no output.

- [ ] **Step 4: Commit the deploy script**

Run:

```bash
git add scripts/deploy.sh && git commit -m "feat(scripts): add Azure deploy script"
```

Expected: Git creates one commit with subject `feat(scripts): add Azure deploy script`.

### Task 3.4: Add reset script

**Files:**
- Create: `scripts/reset.sh`
- Modify: none
- Test: `scripts/reset.sh` with Bash syntax check and ShellCheck

- [ ] **Step 1: Write `scripts/reset.sh`**

Replace `scripts/reset.sh` with this complete file:

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
RESOURCE_GROUP="${RESOURCE_GROUP:-rg-sdlc-workshop}"
IMAGE_REPOSITORY="${IMAGE_REPOSITORY:-todo-backend}"
# Defaults to the current HEAD. During the Operate loop HEAD may be the broken
# commit, so pass GOOD_BUILD_SHA (or GOOD_IMAGE) to roll back to a known-good build.
GOOD_BUILD_SHA="${GOOD_BUILD_SHA:-$(git -C "$ROOT_DIR" rev-parse HEAD)}"

log() {
  printf '\n==> %s\n' "$1"
}

require_command() {
  local command_name="$1"

  if ! command -v "$command_name" >/dev/null 2>&1; then
    printf 'Missing required command: %s\n' "$command_name" >&2
    exit 1
  fi
}

require_command az
require_command git

log "Resolving Azure resources"
ACR_LOGIN_SERVER=$(az acr list \
  --resource-group "$RESOURCE_GROUP" \
  --query "[?tags.workshop=='sdlc'].loginServer | [0]" \
  -o tsv)

APP_NAME=$(az containerapp list \
  --resource-group "$RESOURCE_GROUP" \
  --query "[?tags.workshop=='sdlc' && tags.component=='backend'].name | [0]" \
  -o tsv)

SWA_HOSTNAME=$(az staticwebapp list \
  --resource-group "$RESOURCE_GROUP" \
  --query "[?tags.workshop=='sdlc' && tags.component=='frontend'].defaultHostname | [0]" \
  -o tsv)

if [[ -z "$ACR_LOGIN_SERVER" ]]; then
  printf 'Could not find an Azure Container Registry tagged workshop=sdlc in %s.\n' "$RESOURCE_GROUP" >&2
  exit 1
fi

if [[ -z "$APP_NAME" ]]; then
  printf 'Could not find an Azure Container Apps backend tagged workshop=sdlc in %s.\n' "$RESOURCE_GROUP" >&2
  exit 1
fi

if [[ -z "${FRONTEND_ORIGIN:-}" ]]; then
  if [[ -n "$SWA_HOSTNAME" ]]; then
    FRONTEND_ORIGIN="https://$SWA_HOSTNAME"
  else
    FRONTEND_ORIGIN='*'
  fi
fi

GOOD_IMAGE="${GOOD_IMAGE:-$ACR_LOGIN_SERVER/$IMAGE_REPOSITORY:$GOOD_BUILD_SHA}"

log "Redeploying known-good backend image $GOOD_IMAGE"
az containerapp update \
  --resource-group "$RESOURCE_GROUP" \
  --name "$APP_NAME" \
  --image "$GOOD_IMAGE" \
  --set-env-vars BUILD_SHA="$GOOD_BUILD_SHA" FRONTEND_ORIGIN="$FRONTEND_ORIGIN" \
  >/dev/null

ACTIVE_REVISION=$(az containerapp revision list \
  --resource-group "$RESOURCE_GROUP" \
  --name "$APP_NAME" \
  --query "[?properties.active].name | [0]" \
  -o tsv)

if [[ -z "$ACTIVE_REVISION" ]]; then
  printf 'Could not resolve an active revision for %s.\n' "$APP_NAME" >&2
  exit 1
fi

log "Restarting active revision to reseed in-memory app state"
az containerapp revision restart \
  --resource-group "$RESOURCE_GROUP" \
  --name "$APP_NAME" \
  --revision "$ACTIVE_REVISION" \
  >/dev/null

printf '\nReset complete.\nBackend app: %s\nImage: %s\nRevision restarted: %s\n' "$APP_NAME" "$GOOD_IMAGE" "$ACTIVE_REVISION"
```

- [ ] **Step 2: Mark the script executable**

Run:

```bash
chmod +x scripts/reset.sh
```

Expected: Command exits 0 with no output.

- [ ] **Step 3: Validate the reset script**

Run:

```bash
bash -n scripts/reset.sh
shellcheck scripts/reset.sh
```

Expected: Both commands exit 0 with no output.

- [ ] **Step 4: Commit the reset script**

Run:

```bash
git add scripts/reset.sh && git commit -m "feat(scripts): add workshop reset script"
```

Expected: Git creates one commit with subject `feat(scripts): add workshop reset script`.

### Task 3.5: Add destroy script and tag sweeper

**Files:**
- Create: `scripts/destroy.sh`
- Modify: none
- Test: `scripts/destroy.sh` with Bash syntax check and ShellCheck

- [ ] **Step 1: Write `scripts/destroy.sh`**

Replace `scripts/destroy.sh` with this complete file:

```bash
#!/usr/bin/env bash
set -euo pipefail

RESOURCE_GROUP="${RESOURCE_GROUP:-rg-sdlc-workshop}"

log() {
  printf '\n==> %s\n' "$1"
}

require_command() {
  local command_name="$1"

  if ! command -v "$command_name" >/dev/null 2>&1; then
    printf 'Missing required command: %s\n' "$command_name" >&2
    exit 1
  fi
}

require_command az

log "Deleting resource group $RESOURCE_GROUP"
if az group show --name "$RESOURCE_GROUP" >/dev/null 2>&1; then
  az group delete --name "$RESOURCE_GROUP" --yes --no-wait
  az group wait --name "$RESOURCE_GROUP" --deleted || true
else
  printf 'Resource group %s does not exist.\n' "$RESOURCE_GROUP"
fi

log "Listing leftover resources tagged workshop=sdlc (subscription-wide)"
# NOTE: this sweep is intentionally subscription-wide to catch resources that
# leaked outside $RESOURCE_GROUP. In a shared subscription it will also match
# other workshop=sdlc instances — review the table below before it deletes.
az resource list \
  --tag workshop=sdlc \
  --query "[].{name:name,type:type,resourceGroup:resourceGroup,id:id}" \
  -o table

leftover_ids=$(az resource list --tag workshop=sdlc --query "[].id" -o tsv)

if [[ -z "$leftover_ids" ]]; then
  printf 'No tagged leftovers found.\n'
  exit 0
fi

log "Deleting tagged leftovers"
while IFS= read -r resource_id; do
  if [[ -z "$resource_id" ]]; then
    continue
  fi

  printf 'Deleting %s\n' "$resource_id"
  if ! az resource delete --ids "$resource_id"; then
    printf 'Failed to delete %s. Inspect it manually in the Azure portal.\n' "$resource_id" >&2
  fi
done <<< "$leftover_ids"

printf '\nDestroy complete.\n'
```

- [ ] **Step 2: Mark the script executable**

Run:

```bash
chmod +x scripts/destroy.sh
```

Expected: Command exits 0 with no output.

- [ ] **Step 3: Validate the destroy script**

Run:

```bash
bash -n scripts/destroy.sh
shellcheck scripts/destroy.sh
```

Expected: Both commands exit 0 with no output.

- [ ] **Step 4: Commit the destroy script**

Run:

```bash
git add scripts/destroy.sh && git commit -m "feat(scripts): add Azure destroy sweeper"
```

Expected: Git creates one commit with subject `feat(scripts): add Azure destroy sweeper`.

### Task 3.6: Add Makefile wrappers

**Files:**
- Create: `Makefile`
- Modify: none
- Test: `Makefile` with dry-run targets

- [ ] **Step 1: Write `Makefile`**

Replace `Makefile` with this complete file:

```makefile
SHELL := /bin/bash

.PHONY: preflight deploy reset destroy

preflight:
	./scripts/preflight.sh

deploy:
	./scripts/deploy.sh

reset:
	./scripts/reset.sh

destroy:
	./scripts/destroy.sh
```

- [ ] **Step 2: Validate the Makefile targets**

Run:

```bash
make -n preflight
make -n deploy
make -n reset
make -n destroy
```

Expected:

```text
./scripts/preflight.sh
./scripts/deploy.sh
./scripts/reset.sh
./scripts/destroy.sh
```

- [ ] **Step 3: Commit the Makefile**

Run:

```bash
git add Makefile && git commit -m "chore: add workshop script make targets"
```

Expected: Git creates one commit with subject `chore: add workshop script make targets`.

### Task 3.7: Add pull request CI workflow

**Files:**
- Create: `.github/workflows/ci.yml`
- Modify: none
- Test: `.github/workflows/ci.yml` with actionlint

- [ ] **Step 1: Write `.github/workflows/ci.yml`**

Replace `.github/workflows/ci.yml` with this complete file:

```yaml
name: CI

on:
  pull_request:
    branches:
      - main

permissions:
  contents: read

jobs:
  backend:
    name: Backend pytest
    runs-on: ubuntu-latest

    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Set up Python
        uses: actions/setup-python@v5
        with:
          python-version: "3.12"

      - name: Set up uv
        uses: astral-sh/setup-uv@v5

      - name: Install backend dependencies
        working-directory: app/backend
        run: uv sync --dev

      - name: Run backend tests
        working-directory: app/backend
        run: uv run pytest

  frontend:
    name: Frontend vitest
    runs-on: ubuntu-latest

    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Set up Node
        uses: actions/setup-node@v4
        with:
          node-version: "22"
          cache: npm
          cache-dependency-path: app/frontend/package-lock.json

      - name: Install frontend dependencies
        working-directory: app/frontend
        run: npm ci

      - name: Run frontend tests
        working-directory: app/frontend
        run: npm run test -- --run
```

- [ ] **Step 2: Validate the CI workflow**

Run:

```bash
actionlint .github/workflows/ci.yml
```

Expected: Command exits 0 with no output.

- [ ] **Step 3: Commit the CI workflow**

Run:

```bash
git add .github/workflows/ci.yml && git commit -m "ci: add pull request validation"
```

Expected: Git creates one commit with subject `ci: add pull request validation`.

### Task 3.8: Add main-branch deployment workflow

**Files:**
- Create: `.github/workflows/cd.yml`
- Modify: none
- Test: `.github/workflows/cd.yml` with actionlint

- [ ] **Step 1: Write `.github/workflows/cd.yml`**

Replace `.github/workflows/cd.yml` with this complete file:

```yaml
name: CD

on:
  push:
    branches:
      - main

permissions:
  contents: read

env:
  IMAGE_REPOSITORY: todo-backend

jobs:
  deploy:
    name: Deploy Azure app
    runs-on: ubuntu-latest

    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Azure login
        uses: azure/login@v2
        with:
          creds: ${{ secrets.AZURE_CREDENTIALS }}

      - name: Resolve deployed Azure resources
        id: azure
        shell: bash
        run: |
          set -euo pipefail

          RESOURCE_GROUP="${{ vars.AZURE_RESOURCE_GROUP }}"
          if [[ -z "$RESOURCE_GROUP" ]]; then
            echo "Set repository variable AZURE_RESOURCE_GROUP to the deployed workshop resource group." >&2
            exit 1
          fi

          ACR_LOGIN_SERVER=$(az acr list \
            --resource-group "$RESOURCE_GROUP" \
            --query "[?tags.workshop=='sdlc'].loginServer | [0]" \
            -o tsv)

          ACA_APP_NAME=$(az containerapp list \
            --resource-group "$RESOURCE_GROUP" \
            --query "[?tags.workshop=='sdlc' && tags.component=='backend'].name | [0]" \
            -o tsv)

          SWA_NAME=$(az staticwebapp list \
            --resource-group "$RESOURCE_GROUP" \
            --query "[?tags.workshop=='sdlc' && tags.component=='frontend'].name | [0]" \
            -o tsv)

          if [[ -z "$ACR_LOGIN_SERVER" || -z "$ACA_APP_NAME" || -z "$SWA_NAME" ]]; then
            echo "Could not resolve ACR, Container App, and Static Web App from workshop=sdlc tags." >&2
            exit 1
          fi

          BACKEND_HOSTNAME=$(az containerapp show \
            --resource-group "$RESOURCE_GROUP" \
            --name "$ACA_APP_NAME" \
            --query properties.configuration.ingress.fqdn \
            -o tsv)

          SWA_HOSTNAME=$(az staticwebapp show \
            --resource-group "$RESOURCE_GROUP" \
            --name "$SWA_NAME" \
            --query defaultHostname \
            -o tsv)

          SWA_TOKEN=$(az staticwebapp secrets list \
            --resource-group "$RESOURCE_GROUP" \
            --name "$SWA_NAME" \
            --query properties.apiKey \
            -o tsv)

          if [[ -z "$BACKEND_HOSTNAME" || -z "$SWA_HOSTNAME" || -z "$SWA_TOKEN" ]]; then
            echo "Could not resolve backend hostname, SWA hostname, or SWA deployment token." >&2
            exit 1
          fi

          echo "::add-mask::$SWA_TOKEN"
          {
            echo "resource-group=$RESOURCE_GROUP"
            echo "acr-login-server=$ACR_LOGIN_SERVER"
            echo "aca-app-name=$ACA_APP_NAME"
            echo "swa-token=$SWA_TOKEN"
            echo "backend-url=https://$BACKEND_HOSTNAME"
            echo "frontend-origin=https://$SWA_HOSTNAME"
          } >> "$GITHUB_OUTPUT"

      - name: Build and push backend image
        id: backend-image
        shell: bash
        env:
          ACR_LOGIN_SERVER: ${{ steps.azure.outputs.acr-login-server }}
        run: |
          set -euo pipefail

          ACR_NAME="${ACR_LOGIN_SERVER%%.*}"
          IMAGE="$ACR_LOGIN_SERVER/$IMAGE_REPOSITORY:${{ github.sha }}"

          az acr login --name "$ACR_NAME"
          docker build --build-arg BUILD_SHA="${{ github.sha }}" --tag "$IMAGE" app/backend
          docker push "$IMAGE"

          echo "image=$IMAGE" >> "$GITHUB_OUTPUT"

      - name: Update Azure Container App
        shell: bash
        run: |
          set -euo pipefail

          az containerapp update \
            --resource-group "${{ steps.azure.outputs.resource-group }}" \
            --name "${{ steps.azure.outputs.aca-app-name }}" \
            --image "${{ steps.backend-image.outputs.image }}" \
            --set-env-vars BUILD_SHA="${{ github.sha }}" FRONTEND_ORIGIN="${{ steps.azure.outputs.frontend-origin }}"

      - name: Set up Node
        uses: actions/setup-node@v4
        with:
          node-version: "22"
          cache: npm
          cache-dependency-path: app/frontend/package-lock.json

      - name: Build frontend
        working-directory: app/frontend
        env:
          VITE_API_BASE_URL: ${{ steps.azure.outputs.backend-url }}
        run: |
          npm ci
          npm run build

      - name: Deploy frontend to Azure Static Web Apps
        shell: bash
        env:
          SWA_TOKEN: ${{ steps.azure.outputs.swa-token }}
        run: |
          set -euo pipefail

          npm exec --yes --package @azure/static-web-apps-cli@latest -- swa deploy app/frontend/dist \
            --deployment-token "$SWA_TOKEN" \
            --env production
```

- [ ] **Step 2: Validate the CD workflow**

Run:

```bash
actionlint .github/workflows/cd.yml
```

Expected: Command exits 0 with no output.

- [ ] **Step 3: Commit the CD workflow**

Run:

```bash
git add .github/workflows/cd.yml && git commit -m "ci: add main branch deployment"
```

Expected: Git creates one commit with subject `ci: add main branch deployment`.

### Task 3.10: Tag the "operate ready" skip-ahead checkpoint

**Files:**
- None (creates a git branch)

This branch is the skip-ahead checkpoint the facilitator points participants at when they want to start the Operate section without building the app + infra from scratch (referenced in Phase 7 / `facilitator/notes.md`).

- [ ] **Step 1: Create the checkpoint branch at the current state**

Run:

```bash
git switch main
git branch -f checkpoint/03-operate-ready
```

Expected: `git branch --list 'checkpoint/*'` lists `checkpoint/03-operate-ready`. It points at the commit where the app, Bicep, scripts, and CI/CD are all in place, so a participant can jump straight to deploying and onboarding the SRE Agent.


---

## Phase 4: Plan Section Materials
**Depends on:** Phase 1 (feature/API defined)

### Task 4.1: Author the Plan Agent reference spec

**Files:**
- Create: `specs/plan-agent.md`
- Modify: none
- Test: acceptance commands in Step 3

- [ ] **Step 1: Create `specs/plan-agent.md` with the required reference-spec outline**

  Write the file with these exact section headings and content points:

  ```markdown
  # Priority Field Feature Spec (Plan Agent Reference)

  ## Goal
  Add a `priority` field to TODO items with allowed values `low`, `medium`, and `high`; make TODOs sortable in the UI from high to low; and apply the default `medium` priority to existing seeded items.

  ## Acceptance
  - Every TODO returned by `GET /todos` includes `priority`.
  - `POST /todos` accepts an optional `priority`; when omitted, the API stores `medium`.
  - `PATCH /todos/{todo_id}` accepts `priority` so users can change an item's priority.
  - `GET /todos?sort=priority` returns items ordered `high`, then `medium`, then `low`, with existing created/insertion order preserved inside the same priority rank.
  - The React UI lets users choose priority while adding a TODO, displays the priority on each TODO, and provides a sort control for high-to-low priority order.
  - Seeded legacy items without a `priority` key appear as `medium` after migration.

  ## Frontend changes
  - Add `priority: "low" | "medium" | "high"` to the TODO TypeScript type.
  - Add `src/components/PrioritySelect.tsx` for the low/medium/high selector, defaulting to `medium`.
  - Update `src/components/AddTodoForm.tsx` to submit the selected priority with the title.
  - Update `src/components/TodoItem.tsx` to render a visible priority badge.
  - Add `src/components/SortToggle.tsx` so users can request high-to-low priority sorting.
  - Update `src/api.ts` so list calls can send `sort=priority`.

  ## Backend changes
  - Add a Pydantic v2 `Priority` enum with values `low`, `medium`, and `high`.
  - Add `priority: Priority = Priority.medium` to `Todo` and `TodoCreate`.
  - Add `priority: Priority | None = None` to `TodoUpdate`.
  - Add `PRIORITY_RANK = {"high": 0, "medium": 1, "low": 2}`.
  - Extend `GET /todos` with optional query parameter `sort`; supported values are `created` and `priority`.
  - Keep `created` as the default list order and use priority rank plus created/insertion order for `sort=priority`.

  ## API contract additions
  - `GET /todos?sort=priority` returns `200 list[Todo]` sorted high to low.
  - `POST /todos` accepts `{"title": string, "priority": "low" | "medium" | "high"}` and returns `201 Todo`.
  - `PATCH /todos/{todo_id}` accepts partial updates including `priority`.
  - Invalid priority values are rejected by Pydantic validation.

  ## Data and migration note
  There is no database migration because the workshop app uses an in-memory store. `seed()` creates three legacy dict items without `priority`, and `migrate_priorities()` converts them to `Todo` objects with `Priority.medium`.

  ## Sort behavior
  Priority sort is high-to-low: `high` first, `medium` second, `low` third. Items with the same priority keep their created/insertion order so sorting is predictable.

  ## Out of scope
  - Persistent database schema changes
  - Due dates, labels, comments, sharing, or custom priority values
  - Authentication or per-user TODO lists
  - Drag-and-drop ordering
  ```

- [ ] **Step 2: Check the spec mentions every required feature concern**

  Confirm the document contains these exact phrases:
  - `GET /todos?sort=priority`
  - `migrate_priorities()`
  - `Priority.medium`
  - `high-to-low`
  - `Out of scope`

- [ ] **Step 3: Run the documentation acceptance check**

  Run:

  ```bash
  grep -q "## Acceptance" specs/plan-agent.md && \
  grep -q "GET /todos?sort=priority" specs/plan-agent.md && \
  grep -q "migrate_priorities()" specs/plan-agent.md && \
  grep -q "Priority sort is high-to-low" specs/plan-agent.md
  ```

  Expected: command exits 0 with no output.

- [ ] **Step 4: Commit the Plan Agent reference spec**

  Run:

  ```bash
  git add specs/plan-agent.md && git commit -m "docs: add plan agent priority spec" -m "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
  ```

### Task 4.2: Author the OpenSpec reference project

**Files:**
- Create: `specs/openspec/changes/priority-field/proposal.md`
- Create: `specs/openspec/changes/priority-field/tasks.md`
- Create: `specs/openspec/changes/priority-field/design.md`
- Create: `specs/openspec/changes/priority-field/specs/todos/spec.md`
- Modify: none
- Test: acceptance commands in Step 5

- [ ] **Step 1: Create `specs/openspec/changes/priority-field/proposal.md`**

  Write the file with this required outline and content:

  ```markdown
  # Add TODO priority field

  ## Why
  The workshop needs a small feature that crosses the API, UI, tests, and seed-data shape so participants can compare planning approaches. Priority is intentionally limited to `low`, `medium`, and `high` to keep the feature focused.

  ## What changes
  - Add a `priority` field to TODO items with values `low`, `medium`, and `high`.
  - Default new TODOs to `medium` when no priority is provided.
  - Migrate existing seeded legacy items without `priority` to `medium` through `migrate_priorities()`.
  - Add `GET /todos?sort=priority` to sort high-to-low using `PRIORITY_RANK`.
  - Update the React UI to select, display, and sort by priority.

  ## Impact
  - Backend models change in `app/backend/app/models.py`.
  - Backend list behavior changes in `app/backend/app/main.py` and `app/backend/app/store.py`.
  - Frontend API and components change under `app/frontend/src/`.
  - Tests must cover default priority, update priority, migration of seeded items, and priority sorting.

  ## Out of scope
  Persistent database migrations, custom priorities, due dates, labels, sharing, authentication, and drag-and-drop ordering are out of scope for this change.
  ```

- [ ] **Step 2: Create `specs/openspec/changes/priority-field/tasks.md`**

  Write the file with this required outline and content:

  ```markdown
  # Tasks

  ## 1. Backend API
  - [ ] Add `Priority` enum and `PRIORITY_RANK` to `app/backend/app/models.py`.
  - [ ] Add `priority` to `Todo`, `TodoCreate`, and `TodoUpdate`.
  - [ ] Add `migrate_priorities()` to convert seeded legacy dicts to `Todo` objects with `Priority.medium`.
  - [ ] Add optional `sort` query support to `GET /todos` with `created` as default and `priority` as high-to-low sorting.

  ## 2. Frontend UI
  - [ ] Add priority to the TypeScript TODO type.
  - [ ] Add `PrioritySelect` for low/medium/high selection with `medium` as the default.
  - [ ] Update add and edit flows to send priority to the API.
  - [ ] Render a priority badge for each TODO.
  - [ ] Add a sort toggle that requests `GET /todos?sort=priority`.

  ## 3. Verification
  - [ ] Backend tests prove default priority, seeded migration, PATCH priority update, and high-to-low sorting.
  - [ ] Frontend tests prove selection default, submitted priority, badge rendering, and sort toggle behavior.
  - [ ] Manual smoke test creates low, medium, and high TODOs and verifies the sorted UI order is high, medium, low.
  ```

- [ ] **Step 3: Create `specs/openspec/changes/priority-field/design.md`**

  Write the file with this required outline and content:

  ```markdown
  # Design: TODO priority field

  ## Context
  The app is an in-memory FastAPI and React TODO app used as a workshop running example. The feature must be small enough for a planning lab while still touching frontend, backend, API contract, and data-shape concerns.

  ## Decisions
  ### Priority representation
  Priority is a string enum with exactly three values: `low`, `medium`, and `high`. The backend owns validation through Pydantic v2, and the frontend mirrors the same union type.

  ### Default behavior
  `medium` is the default for new TODOs and for seeded legacy items. This avoids making users classify every item while still making priority visible.

  ### Migration behavior
  The in-memory store has no database migration. `seed()` intentionally creates legacy dicts without `priority`, and `migrate_priorities()` converts those dicts into `Todo` objects with `Priority.medium`.

  ### Sorting behavior
  `GET /todos?sort=priority` uses `PRIORITY_RANK = {"high": 0, "medium": 1, "low": 2}` so high-priority work appears first. Items with equal rank keep created/insertion order.

  ## Alternatives considered
  - Numeric priorities were rejected because the workshop should teach readable API contracts.
  - Custom priority labels were rejected because they add persistence and validation complexity outside the lab goal.
  - Database migrations were rejected because the app intentionally uses an in-memory store.

  ## Risks
  The frontend and backend can drift if priority values are duplicated incorrectly. Tests should assert the same low/medium/high values in API payloads and UI behavior.
  ```

- [ ] **Step 4: Create `specs/openspec/changes/priority-field/specs/todos/spec.md`**

  Write the OpenSpec delta with these required requirements and scenarios:

  ```markdown
  # TODOs specification delta

  ## ADDED Requirements

  ### Requirement: TODO items expose priority
  TODO items MUST expose a `priority` field with value `low`, `medium`, or `high`.

  #### Scenario: New item defaults to medium
  - **GIVEN** a client posts a TODO with only a title
  - **WHEN** `POST /todos` succeeds
  - **THEN** the returned TODO has `priority` set to `medium`

  #### Scenario: New item accepts explicit priority
  - **GIVEN** a client posts a TODO with title and `priority` set to `high`
  - **WHEN** `POST /todos` succeeds
  - **THEN** the returned TODO has `priority` set to `high`

  #### Scenario: Existing seeded item is migrated
  - **GIVEN** the in-memory store contains a seeded legacy item without `priority`
  - **WHEN** `migrate_priorities()` runs
  - **THEN** the item is returned as a TODO with `priority` set to `medium`

  ### Requirement: TODO priority can be updated
  A client MUST be able to update priority through `PATCH /todos/{todo_id}`.

  #### Scenario: Priority is patched
  - **GIVEN** an existing TODO with `priority` set to `medium`
  - **WHEN** the client patches `{"priority": "low"}`
  - **THEN** the response has `priority` set to `low`

  ## MODIFIED Requirements

  ### Requirement: TODO list supports priority sorting
  The TODO list endpoint MUST support `sort=priority` in addition to the default created/insertion order.

  #### Scenario: Priority sort returns high to low
  - **GIVEN** TODOs exist with priorities `low`, `high`, and `medium`
  - **WHEN** the client requests `GET /todos?sort=priority`
  - **THEN** the response order is `high`, then `medium`, then `low`

  #### Scenario: Default list keeps created order
  - **GIVEN** TODOs exist in created/insertion order
  - **WHEN** the client requests `GET /todos`
  - **THEN** the response keeps created/insertion order
  ```

- [ ] **Step 5: Run the OpenSpec acceptance check**

  Run:

  ```bash
  grep -q "## Why" specs/openspec/changes/priority-field/proposal.md && \
  grep -q "## 1. Backend API" specs/openspec/changes/priority-field/tasks.md && \
  grep -q "### Sorting behavior" specs/openspec/changes/priority-field/design.md && \
  grep -q "### Requirement: TODO list supports priority sorting" specs/openspec/changes/priority-field/specs/todos/spec.md
  ```

  Expected: command exits 0 with no output.

- [ ] **Step 6: Commit the OpenSpec reference project**

  Run:

  ```bash
  git add specs/openspec/changes/priority-field && git commit -m "docs: add openspec priority reference" -m "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
  ```

### Task 4.3: Author the SpecKit reference project

**Files:**
- Create: `specs/speckit/constitution.md`
- Create: `specs/speckit/spec.md`
- Create: `specs/speckit/plan.md`
- Create: `specs/speckit/tasks.md`
- Modify: none
- Test: acceptance commands in Step 5

- [ ] **Step 1: Create `specs/speckit/constitution.md`**

  Write the file with this required outline and content:

  ```markdown
  # Priority Feature Constitution

  ## Principle 1: Workshop scope first
  The feature must remain a small TODO-app exercise that can be understood in one lab session. The implementation must not add persistence, authentication, or unrelated product concepts.

  ## Principle 2: API contract is authoritative
  Backend Pydantic models define the canonical `priority` values: `low`, `medium`, and `high`. Frontend types and tests must match that API contract.

  ## Principle 3: Existing seeded data must keep working
  Seeded legacy items without `priority` must be converted by `migrate_priorities()` and must appear as `medium`.

  ## Principle 4: User-visible behavior drives acceptance
  Users must be able to choose priority, see priority, and sort TODOs high-to-low from the UI.

  ## Principle 5: Tests prove the contract
  Backend and frontend tests must prove default priority, explicit priority, priority update, seeded migration, and high-to-low sorting.
  ```

- [ ] **Step 2: Create `specs/speckit/spec.md`**

  Write the file with this required outline and content:

  ```markdown
  # Feature Specification: TODO Priority Field

  ## User story
  As a TODO app user, I want to mark each item as low, medium, or high priority so I can focus on the most important work first.

  ## Functional requirements
  - The system MUST support priority values `low`, `medium`, and `high`.
  - The system MUST default new TODOs to `medium` when priority is omitted.
  - The system MUST migrate seeded legacy items without priority to `medium`.
  - The system MUST allow priority changes through `PATCH /todos/{todo_id}`.
  - The system MUST support `GET /todos?sort=priority` sorted high-to-low.
  - The UI MUST let users choose priority when adding a TODO.
  - The UI MUST display each TODO's priority.
  - The UI MUST provide a priority sort control.

  ## Acceptance scenarios
  - Given I create a TODO without choosing priority, when it is saved, then it appears with priority `medium`.
  - Given I create TODOs with `low`, `medium`, and `high`, when I sort by priority, then the high-priority TODO appears first and the low-priority TODO appears last.
  - Given seeded items were created before the priority feature, when the app starts, then those items appear as `medium`.

  ## Non-goals
  Database migrations, custom priority values, due dates, labels, authentication, sharing, and drag-and-drop ordering are not part of this feature.
  ```

- [ ] **Step 3: Create `specs/speckit/plan.md`**

  Write the file with this required outline and content:

  ```markdown
  # Implementation Plan: TODO Priority Field

  ## Summary
  Implement priority as a small full-stack feature across FastAPI models, in-memory store migration, API sorting, React types, form controls, badges, and sort UI.

  ## Phase-gated artifact chain
  1. `constitution.md` defines workshop guardrails and the authoritative API contract principle.
  2. `spec.md` defines user-visible requirements and acceptance scenarios.
  3. `plan.md` maps the requirements to backend, frontend, and verification work.
  4. `tasks.md` breaks the plan into executable implementation tasks.

  ## Technical context
  Backend uses FastAPI, Python 3.12, Pydantic v2, pytest, and an in-memory store. Frontend uses React, TypeScript, Vite, Tailwind CSS, Vitest, and React Testing Library.

  ## Backend plan
  Add `Priority`, `PRIORITY_RANK`, priority fields on `Todo`, `TodoCreate`, and `TodoUpdate`, `migrate_priorities()`, and `sort=priority` handling in `GET /todos`.

  ## Frontend plan
  Add the priority type, `PrioritySelect`, priority submission in `AddTodoForm`, priority badge display in `TodoItem`, and `SortToggle` that calls the API with `sort=priority`.

  ## Verification plan
  Backend tests cover default priority, explicit priority, PATCH priority update, seeded migration, invalid priority rejection, and high-to-low sorting. Frontend tests cover default selector value, submitted priority, rendered priority badge, and sort toggle API behavior.

  ## Constitution check
  The plan stays in workshop scope, keeps the API contract authoritative, migrates seeded data in memory, exposes user-visible behavior, and requires tests for the contract.
  ```

- [ ] **Step 4: Create `specs/speckit/tasks.md`**

  Write the file with this required outline and content:

  ```markdown
  # Tasks: TODO Priority Field

  ## Phase 1: Backend contract and store
  - [ ] T001 Add backend tests for default priority, explicit priority, PATCH priority update, seeded migration, and priority sorting.
  - [ ] T002 Add `Priority`, `PRIORITY_RANK`, and priority fields to Pydantic models.
  - [ ] T003 Implement `migrate_priorities()` so seeded legacy items become `Priority.medium`.
  - [ ] T004 Implement `GET /todos?sort=priority` high-to-low sorting.

  ## Phase 2: Frontend behavior
  - [ ] T005 Add frontend tests for default selector value, submitted priority, priority badge rendering, and priority sort request.
  - [ ] T006 Add priority to frontend types and API helpers.
  - [ ] T007 Add `PrioritySelect` and wire it into `AddTodoForm`.
  - [ ] T008 Render priority in `TodoItem`.
  - [ ] T009 Add `SortToggle` to request priority sorting.

  ## Phase 3: End-to-end verification
  - [ ] T010 Run backend pytest for TODO behavior.
  - [ ] T011 Run frontend Vitest tests for TODO UI behavior.
  - [ ] T012 Manually create low, medium, and high TODOs and verify the sorted UI order is high, medium, low.
  ```

- [ ] **Step 5: Run the SpecKit acceptance check**

  Run:

  ```bash
  grep -q "## Principle 2: API contract is authoritative" specs/speckit/constitution.md && \
  grep -q "## Functional requirements" specs/speckit/spec.md && \
  grep -q "## Phase-gated artifact chain" specs/speckit/plan.md && \
  grep -q "T004 Implement \`GET /todos?sort=priority\` high-to-low sorting" specs/speckit/tasks.md
  ```

  Expected: command exits 0 with no output.

- [ ] **Step 6: Commit the SpecKit reference project**

  Run:

  ```bash
  git add specs/speckit && git commit -m "docs: add speckit priority reference" -m "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
  ```

### Task 4.4: Author the Plan station comparison and decision aid

**Files:**
- Create: `labs/01-plan/README.md`
- Modify: none
- Test: acceptance commands in Step 3

- [ ] **Step 1: Create `labs/01-plan/README.md` with the required one-page structure**

  Write the file with these exact section headings:

  ```markdown
  # Plan Station: Choose Your Spec Path

  This station compares three ways to specify the same priority-field feature: Plan Agent, OpenSpec, and SpecKit. Pick one path for the lab, then use the other two reference specs to compare trade-offs.

  ## Target feature
  Add a `priority` field to TODO items with `low`, `medium`, and `high`; default existing seeded items to `medium`; and sort TODOs high-to-low in the UI.

  ## Comparison table
  | Tool | Primary artifact | Best fit | Trade-off | Reference |
  |---|---|---|---|---|
  | Plan Agent | Conversational Markdown spec from `/plan` | Fast drafting with no extra tool install | Least structured and easiest to let drift unless saved carefully | `specs/plan-agent.md` |
  | OpenSpec | Versioned change folder under `openspec/changes/priority-field/` | Lightweight governance and reviewable spec history | Requires learning a small file convention | `specs/openspec/changes/priority-field/` |
  | SpecKit | Phase-gated constitution, spec, plan, and tasks | Teams adopting a more formal spec-driven workflow | More ceremony than a small feature may need | `specs/speckit/` |

  ## When to consider each
  - Consider Plan Agent when you need a quick first draft, cannot install extra packages, or want to work directly in Copilot CLI or VS Code.
  - Consider OpenSpec when you want a durable Markdown change record that is easy to review in pull requests.
  - Consider SpecKit when the team wants explicit phase gates, constitution-style guardrails, and a repeatable spec-to-plan-to-tasks workflow.

  ## Suggested lab flow
  1. Read the target feature above.
  2. Choose one tool handout: `plan-agent.md`, `openspec.md`, or `speckit.md`.
  3. Produce or inspect that tool's priority-field spec.
  4. Compare your output with the two reference specs you did not author.

  ## Facilitator note
  This is a buffet station, not a sequential menu. Participants should leave knowing how to pick a planning approach, not having completed all three paths.
  ```

- [ ] **Step 2: Check the comparison table includes all three tools**

  Confirm the table contains the exact tool names `Plan Agent`, `OpenSpec`, and `SpecKit`, and that the reference paths point to `specs/plan-agent.md`, `specs/openspec/changes/priority-field/`, and `specs/speckit/`.

- [ ] **Step 3: Run the comparison README acceptance check**

  Run:

  ```bash
  grep -q "## Comparison table" labs/01-plan/README.md && \
  grep -q "| Plan Agent |" labs/01-plan/README.md && \
  grep -q "| OpenSpec |" labs/01-plan/README.md && \
  grep -q "| SpecKit |" labs/01-plan/README.md && \
  grep -q "## When to consider each" labs/01-plan/README.md
  ```

  Expected: command exits 0 with no output.

- [ ] **Step 4: Commit the comparison README**

  Run:

  ```bash
  git add labs/01-plan/README.md && git commit -m "docs: add plan station comparison guide" -m "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
  ```

### Task 4.5: Author the Plan Agent lab handout

**Files:**
- Create: `labs/01-plan/plan-agent.md`
- Modify: none
- Test: acceptance commands in Step 4

- [ ] **Step 1: Create `labs/01-plan/plan-agent.md` with the required metadata and three parts**

  Write the file with these exact opening lines and headings:

  ```markdown
  # Plan Agent Lab: Spec the Priority Field

  Tested on: 2026-06-07
  Pinned tool versions: release owner records the Copilot CLI and VS Code Plan Agent version pins from `prerequisites.md` before delivery.

  ## Description
  Plan Agent is the conversational planning capability in GitHub Copilot CLI and VS Code. For this lab, it produces a Markdown reference spec for the TODO priority feature that can be saved as `specs/plan-agent.md`.

  ## How to use it
  ```

  The `## Description`, `## How to use it`, and `## When to consider it` headings must appear exactly as shown.

- [ ] **Step 2: Add the exact Plan Agent workflow commands and prompt**

  Under `## How to use it`, include this command block and prompt:

  ````markdown
  From a terminal:

  ```bash
  cd /home/jbergfeld/vcs/sdlc-workshop
  copilot
  /plan
  ```

  Use this prompt:

  ```text
  Plan a feature for this FastAPI + React TODO workshop app: add a priority field to TODO items with values low, medium, and high; default new and existing seeded items to medium; support GET /todos?sort=priority sorted high to low; update the React UI so users can choose, see, and sort by priority. Include goal, acceptance criteria, frontend changes, backend API contract additions, data/migration note, sort behavior, and out-of-scope items.
  ```

  Save the accepted output:

  ```bash
  mkdir -p specs
  cat > specs/plan-agent.md
  ```

  Paste the accepted Markdown spec, then press Ctrl+D.

  Check the saved spec:

  ```bash
  grep -q "GET /todos?sort=priority" specs/plan-agent.md
  grep -q "migrate_priorities()" specs/plan-agent.md
  grep -q "## Out of scope" specs/plan-agent.md
  ```
  ````

- [ ] **Step 3: Add the Plan Agent decision guidance**

  Under `## When to consider it`, include these exact bullets:

  ```markdown
  - Consider Plan Agent when you need the fastest path from idea to usable Markdown spec.
  - Consider Plan Agent when your environment already has Copilot but blocks installing additional planning tools.
  - Consider Plan Agent for early drafting, small features, and workshops where conversation matters more than strict file conventions.
  - Avoid using Plan Agent alone when the team requires versioned change proposals, formal phase gates, or repeatable spec validation.
  ```

- [ ] **Step 4: Run the Plan Agent lab acceptance check**

  Run:

  ```bash
  grep -q "Tested on: 2026-06-07" labs/01-plan/plan-agent.md && \
  grep -q "Pinned tool versions:" labs/01-plan/plan-agent.md && \
  grep -q "## Description" labs/01-plan/plan-agent.md && \
  grep -q "## How to use it" labs/01-plan/plan-agent.md && \
  grep -q "## When to consider it" labs/01-plan/plan-agent.md && \
  grep -q "/plan" labs/01-plan/plan-agent.md
  ```

  Expected: command exits 0 with no output.

- [ ] **Step 5: Commit the Plan Agent lab handout**

  Run:

  ```bash
  git add labs/01-plan/plan-agent.md && git commit -m "docs: add plan agent lab handout" -m "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
  ```

### Task 4.6: Author the OpenSpec lab handout

**Files:**
- Create: `labs/01-plan/openspec.md`
- Modify: none
- Test: acceptance commands in Step 4

- [ ] **Step 1: Create `labs/01-plan/openspec.md` with the required metadata and three parts**

  Write the file with these exact opening lines and headings:

  ```markdown
  # OpenSpec Lab: Spec the Priority Field

  Tested on: 2026-06-07
  Pinned tool versions: release owner records the OpenSpec CLI version pin from `prerequisites.md` before delivery.

  ## Description
  OpenSpec is a lightweight structured spec system where a change lives in `openspec/changes/<change-id>/` with `proposal.md`, `tasks.md`, `design.md`, and spec deltas. For this lab, the change id is `priority-field`.

  ## How to use it
  ```

  The `## Description`, `## How to use it`, and `## When to consider it` headings must appear exactly as shown.

- [ ] **Step 2: Add the exact OpenSpec workflow commands and file map**

  Under `## How to use it`, include this content:

  ````markdown
  Create the change:

  ```bash
  cd /home/jbergfeld/vcs/sdlc-workshop
  mkdir -p specs/openspec
  cd specs/openspec
  openspec change add priority-field
  mkdir -p changes/priority-field/specs/todos
  ```

  Edit these files for the priority feature:

  ```text
  changes/priority-field/proposal.md
  changes/priority-field/tasks.md
  changes/priority-field/design.md
  changes/priority-field/specs/todos/spec.md
  ```

  The proposal must say that TODO priority values are `low`, `medium`, and `high`, the default is `medium`, seeded legacy items are migrated by `migrate_priorities()`, and `GET /todos?sort=priority` sorts high-to-low.

  Validate the change:

  ```bash
  openspec validate priority-field --strict
  ```

  Compare with the workshop reference:

  ```bash
  grep -R "GET /todos?sort=priority" changes/priority-field
  grep -R "migrate_priorities()" changes/priority-field
  ```
  ````

- [ ] **Step 3: Add the OpenSpec decision guidance**

  Under `## When to consider it`, include these exact bullets:

  ```markdown
  - Consider OpenSpec when you want a version-controlled proposal before implementation starts.
  - Consider OpenSpec when Markdown-as-source-of-truth fits the team and pull-request review is the main governance mechanism.
  - Consider OpenSpec when Plan Agent output feels too unstructured but SpecKit feels too heavy.
  - Avoid OpenSpec when the team cannot install the CLI or does not want to maintain spec deltas after the lab.
  ```

- [ ] **Step 4: Run the OpenSpec lab acceptance check**

  Run:

  ```bash
  grep -q "Tested on: 2026-06-07" labs/01-plan/openspec.md && \
  grep -q "Pinned tool versions:" labs/01-plan/openspec.md && \
  grep -q "openspec change add priority-field" labs/01-plan/openspec.md && \
  grep -q "openspec validate priority-field --strict" labs/01-plan/openspec.md && \
  grep -q "changes/priority-field/specs/todos/spec.md" labs/01-plan/openspec.md
  ```

  Expected: command exits 0 with no output.

- [ ] **Step 5: Commit the OpenSpec lab handout**

  Run:

  ```bash
  git add labs/01-plan/openspec.md && git commit -m "docs: add openspec lab handout" -m "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
  ```

### Task 4.7: Author the SpecKit lab handout

**Files:**
- Create: `labs/01-plan/speckit.md`
- Modify: none
- Test: acceptance commands in Step 4

- [ ] **Step 1: Create `labs/01-plan/speckit.md` with the required metadata and three parts**

  Write the file with these exact opening lines and headings:

  ```markdown
  # SpecKit Lab: Spec the Priority Field

  Tested on: 2026-06-07
  Pinned tool versions: release owner records the SpecKit CLI and slash-command version pins from `prerequisites.md` before delivery.

  ## Description
  SpecKit is an opinionated spec-driven development workflow that moves through phase-gated artifacts: constitution, spec, plan, and tasks. For this lab, those artifacts live in `specs/speckit/`.

  ## How to use it
  ```

  The `## Description`, `## How to use it`, and `## When to consider it` headings must appear exactly as shown.

- [ ] **Step 2: Add the exact SpecKit workflow commands and phase gates**

  Under `## How to use it`, include this content:

  ````markdown
  Initialize the project:

  ```bash
  cd /home/jbergfeld/vcs/sdlc-workshop
  mkdir -p specs/speckit
  cd specs/speckit
  uvx --from git+https://github.com/github/spec-kit.git specify init . --ai copilot
  ```

  Run the phase-gated workflow in Copilot:

  ```text
  /constitution
  /specify Add a priority field to TODO items with low, medium, and high values; default new and seeded legacy items to medium; support GET /todos?sort=priority high-to-low sorting; update the React UI to choose, display, and sort by priority.
  /plan
  /tasks
  ```

  Confirm the artifacts exist:

  ```bash
  ls constitution.md spec.md plan.md tasks.md
  ```

  Compare with the workshop reference in `/home/jbergfeld/vcs/sdlc-workshop/specs/speckit/`.
  ````

- [ ] **Step 3: Add the SpecKit decision guidance**

  Under `## When to consider it`, include these exact bullets:

  ```markdown
  - Consider SpecKit when a feature is large enough to benefit from explicit phase gates.
  - Consider SpecKit when the team wants constitution-style guardrails before requirements are written.
  - Consider SpecKit when repeatable spec-to-plan-to-tasks flow matters more than speed.
  - Avoid SpecKit for very small changes where the ceremony would hide the core engineering decision.
  ```

- [ ] **Step 4: Run the SpecKit lab acceptance check**

  Run:

  ```bash
  grep -q "Tested on: 2026-06-07" labs/01-plan/speckit.md && \
  grep -q "Pinned tool versions:" labs/01-plan/speckit.md && \
  grep -q "/constitution" labs/01-plan/speckit.md && \
  grep -q "/specify Add a priority field" labs/01-plan/speckit.md && \
  grep -q "constitution.md spec.md plan.md tasks.md" labs/01-plan/speckit.md
  ```

  Expected: command exits 0 with no output.

- [ ] **Step 5: Commit the SpecKit lab handout**

  Run:

  ```bash
  git add labs/01-plan/speckit.md && git commit -m "docs: add speckit lab handout" -m "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
  ```


---

## Phase 5: Squad Section Materials

> ⚠️ **SUPERSEDED (2026-06-08).** This phase was originally authored against a
> **fictional** Squad CLI surface (`squad/squad.yaml`, `squad skill run <name>`, and
> `squad doctor` "reporting roles/skills/models"). None of that exists in the real
> `squad` CLI (v0.9.1, `@bradygaster/squad-cli`). The Squad materials were refactored
> to the real CLI:
>
> - Config lives in a committed, post-`init` **`.squad/`** directory (not `squad/squad.yaml`).
> - Per-agent models are in **`.squad/config.json`** → `agentModelOverrides`
>   (`MAI-Code-1-Flash` / `gpt-5.3-codex` / `claude-opus-4.6`), mirrored in each
>   charter's `## Model` section.
> - Skills are passive knowledge files at **`.squad/skills/<name>/SKILL.md`** that
>   agents read — there is **no** `squad skill run`. Work is driven conversationally
>   by launching `squad`.
> - `squad doctor` validates only the **shape** of `.squad/`.
>
> **Do not regenerate `squad/squad.yaml` or any `squad skill run` content from the
> steps below.** The authoritative material is the committed `.squad/` directory and
> `labs/02-implement/README.md`. The original steps are retained below for historical
> context only.

**Depends on:** Phase 1, Phase 2 (app to work against)

### Task 5.1: Create the Squad role configuration

**Files:**
- Create: `squad/squad.yaml`
- Test: YAML parse plus role/model grep acceptance checks

- [ ] **Step 1: Create the Squad configuration directory**

Run:

```bash
mkdir -p squad
```

Expected: `squad/` exists.

- [ ] **Step 2: Write `squad/squad.yaml` with the complete role and model mapping**

Required sections outline:
- Top-level comment noting that `squad doctor` validates the setup
- `version`, `name`, and `description`
- `model_tiers` for cheap, medium, and high models
- `roles` containing exactly Frontend, Backend, Docs, Tests, DevOps, Reviewer, Architect, and Security
- `skills` listing the five workshop skills

Create `squad/squad.yaml` with this complete content:

```yaml
# squad doctor validates this setup during the workshop pre-flight.
version: 1
name: sdlc-workshop-squad
description: Multi-role Squad for the SDLC workshop Implement section.

model_tiers:
  cheap:
    model: MAI-Code-1-Flash
    guidance: Use for fast prose, scaffolding, summaries, and repetitive edits.
  medium:
    model: Codex
    guidance: Use for general implementation, review, and infrastructure work.
  high:
    model: Claude Opus
    guidance: Use for architecture, backend data logic, and security-sensitive work.

roles:
  - name: Frontend
    model_tier: medium
    model: Codex
    system_prompt: |
      You are the Frontend role for the SDLC workshop Squad. Keep the React,
      TypeScript, Vite, Tailwind, and React Testing Library implementation aligned
      with the FastAPI contract and the participant-facing lab narrative.
    responsibilities:
      - Implement and review React components in app/frontend/src.
      - Keep TodoList, TodoItem, AddTodoForm, PrioritySelect, and SortToggle cohesive.
      - Verify frontend behavior with Vitest and React Testing Library.
      - Explain UI trade-offs in beginner-friendly workshop language.

  - name: Backend
    model_tier: high
    model: Claude Opus
    system_prompt: |
      You are the Backend role for the SDLC workshop Squad. Protect the FastAPI
      contract, Pydantic v2 models, in-memory store behavior, and priority sorting
      semantics that connect the Plan, Implement, and Operate sections.
    responsibilities:
      - Implement and review app/backend/app models, routes, store logic, and version wiring.
      - Preserve the /health, /version, and /todos API contracts.
      - Ensure seeded legacy items receive medium priority through migrate_priorities.
      - Verify backend behavior with pytest and FastAPI TestClient.

  - name: Docs
    model_tier: cheap
    model: MAI-Code-1-Flash
    system_prompt: |
      You are the Docs role for the SDLC workshop Squad. Produce concise,
      accurate, participant-facing prose that keeps the buffet-style workshop
      navigable without over-explaining.
    responsibilities:
      - Maintain README.md, prerequisites.md, labs, and docs handouts.
      - Keep instructions copy-pasteable and aligned with the actual repo layout.
      - Flag stale commands, paths, screenshots, or product names.
      - Prefer short sections, concrete examples, and explicit validation steps.

  - name: Tests
    model_tier: cheap
    model: MAI-Code-1-Flash
    escalation_model: Codex
    system_prompt: |
      You are the Tests role for the SDLC workshop Squad. Start with the cheap
      model for straightforward coverage and escalate to Codex when cases involve
      cross-layer behavior, race-prone UI state, or tricky regressions.
    responsibilities:
      - Add focused pytest tests for backend models, routes, and store behavior.
      - Add focused Vitest and React Testing Library tests for frontend behavior.
      - Cover the priority sorting feature and the broken priority handler scenario.
      - Report which tests fail before implementation and pass after implementation.

  - name: DevOps
    model_tier: medium
    model: Codex
    system_prompt: |
      You are the DevOps role for the SDLC workshop Squad. Keep local commands,
      GitHub Actions, Docker, Bicep, and Azure deployment scripts consistent with
      the workshop's one-command deploy and teardown story.
    responsibilities:
      - Maintain Dockerfile, Makefile, scripts, GitHub Actions, and infra files.
      - Keep preflight, deploy, reset, and destroy flows repeatable.
      - Preserve BUILD_SHA wiring for /version and incident correlation.
      - Document operational checks without requiring live Azure during Implement labs.

  - name: Reviewer
    model_tier: medium
    model: Codex
    system_prompt: |
      You are the Reviewer role for the SDLC workshop Squad. Review changes for
      correctness, cohesion, workshop clarity, and contract alignment. Prioritize
      issues that would break participants or invalidate the SDLC narrative.
    responsibilities:
      - Compare changes against docs/plan.md, specs, tests, and lab expectations.
      - Flag mismatched paths, commands, API fields, and model assignments.
      - Recommend small, actionable fixes.
      - Avoid style-only comments unless they affect workshop comprehension.

  - name: Architect
    model_tier: high
    model: Claude Opus
    system_prompt: |
      You are the Architect role for the SDLC workshop Squad. Keep the workshop
      coherent across Plan, Implement, and Operate, and explain why each boundary
      exists.
    responsibilities:
      - Preserve the through-line from spec to implementation to incident response.
      - Decide when work belongs in backend, frontend, docs, infra, labs, or skills.
      - Keep scope small enough for a three-hour buffet workshop.
      - Produce onboarding tours and ADRs that make trade-offs explicit.

  - name: Security
    model_tier: high
    model: Claude Opus
    system_prompt: |
      You are the Security role for the SDLC workshop Squad. Review agent scopes,
      CI/CD permissions, public docs, and deployment guidance for least privilege
      and secret-safety while keeping security scenarios out of the core lab.
    responsibilities:
      - Check that docs do not ask participants to commit secrets or broad tokens.
      - Review GitHub Actions, Azure RBAC guidance, and SRE Agent onboarding notes.
      - Keep security recommendations practical for workshop participants.
      - Point advanced learners toward GHAS and MDASH only in recap/reference material.

skills:
  - name: squad-standup
    path: squad/skills/squad-standup/skill.md
  - name: spec-to-tasks
    path: squad/skills/spec-to-tasks/skill.md
  - name: generate-adr
    path: squad/skills/generate-adr/skill.md
  - name: doc-freshness-audit
    path: squad/skills/doc-freshness-audit/skill.md
  - name: codebase-onboarding-tour
    path: squad/skills/codebase-onboarding-tour/skill.md
```

- [ ] **Step 3: Parse the YAML**

Run:

```bash
python -c "import yaml,sys;yaml.safe_load(open('squad/squad.yaml'));print('yaml ok')"
```

Expected:

```text
yaml ok
```

- [ ] **Step 4: Confirm all eight role names and required model tiers are present**

Run:

```bash
grep -E "name: (Frontend|Backend|Docs|Tests|DevOps|Reviewer|Architect|Security)" squad/squad.yaml
grep -E "model: (MAI-Code-1-Flash|Codex|Claude Opus)" squad/squad.yaml
grep -F "squad doctor validates this setup" squad/squad.yaml
```

Expected: the first command prints eight role-name lines, the second command prints model lines for `MAI-Code-1-Flash`, `Codex`, and `Claude Opus`, and the third command prints the validation comment.

- [ ] **Step 5: Commit the Squad configuration**

Run:

```bash
git add squad/squad.yaml && git commit -m "chore: add squad role configuration"
```

Expected: commit succeeds with the conventional-commit message `chore: add squad role configuration`.

### Task 5.2: Create the squad-standup skill

**Files:**
- Create: `squad/skills/squad-standup/skill.md`
- Test: grep acceptance checks for required sections and standup output fields

- [ ] **Step 1: Create the skill folder**

Run:

```bash
mkdir -p squad/skills/squad-standup
```

Expected: `squad/skills/squad-standup/` exists.

- [ ] **Step 2: Write `squad/skills/squad-standup/skill.md` with the complete skill body**

Required sections outline:
- YAML frontmatter with `name` and `description`
- `# squad-standup`
- `## Purpose`
- `## Inputs`
- `## Instructions`
- `## Concrete steps`
- `## Output format`
- `## Done criteria`

Create `squad/skills/squad-standup/skill.md` with this complete content:

````markdown
---
name: squad-standup
description: Run a short multi-role Squad standup where each role reports last task, next task, blockers, and live memory observations.
---

# squad-standup

## Purpose

Coordinate the eight workshop roles before implementation work begins. The skill produces a concise standup that shows why Squad is different from a single-agent chat: Frontend, Backend, Docs, Tests, DevOps, Reviewer, Architect, and Security each speak from their own responsibilities.

## Inputs

- Optional focus string, such as `priority field implementation`, `bulk delete`, or `broken priority handler`.
- Current repository state.
- Live memory created during this workshop session. Do not assume pre-seeded memories exist.

## Instructions

- Stay self-contained. Use only repository files, the current conversation, and live memory available in the local Squad environment.
- Do not modify files.
- Do not contact external systems.
- If memory is empty, say `No live workshop memory yet` rather than inventing history.
- Keep each role to one short paragraph or one table row.
- End with a concrete action list that participants can use immediately.

## Concrete steps

1. Identify the focus. If no focus was provided, use `current implementation work`.
2. Inspect the current repo state at a high level: branch name, changed files, and the obvious next lab artifact.
3. Ask each role for four fields:
   - Last task: what this role most recently completed or reviewed.
   - Next task: what this role recommends doing next for the focus.
   - Blockers: missing information, failing checks, unclear ownership, or `None`.
   - Memory note: one relevant live memory, or `No live workshop memory yet`.
4. Combine the role updates into one table with the columns `Role`, `Last task`, `Next task`, `Blockers`, and `Memory note`.
5. Summarize cross-role risks in three bullets or fewer.
6. Produce a final `Next 15 minutes` checklist with three to five actions.

## Output format

Start with:

`## Squad standup: focus`

Then print:

- One sentence naming the branch and changed-file count if known.
- A markdown table with all eight roles.
- `### Cross-role risks` with up to three bullets.
- `### Next 15 minutes` with a checkbox checklist.

Example role row:

`| Backend | Reviewed priority API contract | Add failing pytest for priority sorting | None | Priority sorts high to low |`

## Done criteria

- All eight roles appear exactly once.
- Every role has Last task, Next task, Blockers, and Memory note content.
- The standup is useful when memory is empty and when memory has grown during the live walkthrough.
- The output contains no invented completed work.
````

- [ ] **Step 3: Check the skill metadata and required sections**

Run:

```bash
grep -E "^name: squad-standup$|^description:|^# squad-standup$|^## Purpose$|^## Instructions$|^## Concrete steps$|^## Output format$" squad/skills/squad-standup/skill.md
```

Expected: matching lines for the skill name, description, title, Purpose, Instructions, Concrete steps, and Output format.

- [ ] **Step 4: Check the standup-specific fields**

Run:

```bash
grep -E "Last task|Next task|Blockers|Memory note|No live workshop memory yet|Next 15 minutes" squad/skills/squad-standup/skill.md
```

Expected: matching lines for all standup fields, the empty-memory phrase, and the final action checklist heading.

- [ ] **Step 5: Commit the squad-standup skill**

Run:

```bash
git add squad/skills/squad-standup/skill.md && git commit -m "docs: add squad standup skill"
```

Expected: commit succeeds with the conventional-commit message `docs: add squad standup skill`.

### Task 5.3: Create the spec-to-tasks skill

**Files:**
- Create: `squad/skills/spec-to-tasks/skill.md`
- Test: grep acceptance checks for spec input, checklist output, and concrete task sections

- [ ] **Step 1: Create the skill folder**

Run:

```bash
mkdir -p squad/skills/spec-to-tasks
```

Expected: `squad/skills/spec-to-tasks/` exists.

- [ ] **Step 2: Write `squad/skills/spec-to-tasks/skill.md` with the complete skill body**

Required sections outline:
- YAML frontmatter with `name` and `description`
- `# spec-to-tasks`
- `## Purpose`
- `## Inputs`
- `## Instructions`
- `## Concrete steps`
- `## Checklist file format`
- `## Done criteria`

Create `squad/skills/spec-to-tasks/skill.md` with this complete content:

````markdown
---
name: spec-to-tasks
description: Read a workshop spec from specs/ and emit a concrete implementation task checklist under squad/tasks/.
---

# spec-to-tasks

## Purpose

Turn a Plan-section spec into an Implement-section checklist that a Squad can execute. The skill connects Plan to Implement by reading a markdown spec in `specs/` and writing one task checklist file under `squad/tasks/`.

## Inputs

- A spec path under `specs/`. Default to `specs/plan-agent.md` when the user does not provide a path.
- The current repository layout.
- The workshop API contract: FastAPI backend in `app/backend`, React frontend in `app/frontend`, and labs under `labs/`.

## Instructions

- Stay self-contained. Use only files in the repository.
- Do not implement the feature.
- Do not contact external systems.
- Reject spec paths outside `specs/` and explain that the workshop keeps planning artifacts under `specs/`.
- Keep tasks small enough that one role can own each task.
- Include validation commands, expected results, and a commit message for every task.

## Concrete steps

1. Read the selected spec from `specs/`.
2. Extract the feature goal, affected user flows, data-shape changes, acceptance criteria, and any explicit non-goals.
3. Identify affected areas:
   - Backend models, store, routes, and pytest tests.
   - Frontend types, API client, components, and Vitest tests.
   - Docs and labs that mention the feature.
   - Infra or CI only when the spec changes deployment behavior.
4. Write `squad/tasks/spec-checklist.md` for the default `specs/plan-agent.md` input. For a different spec file in `specs/`, use the same base name and the suffix `-checklist.md`.
5. Use this task order when the spec is the priority-field feature:
   - Backend failing tests for priority defaults and priority sorting.
   - Backend model, store, and route implementation.
   - Frontend failing tests for priority selection and sort toggling.
   - Frontend type, API, and component implementation.
   - Docs update for user-facing behavior.
   - Reviewer pass across spec, code, tests, and docs.
6. For each task, assign one primary role and one reviewer role.
7. Include exact validation commands from the workshop stack:
   - `cd app/backend && uv run pytest`
   - `cd app/frontend && npm test -- --run`
8. End the checklist with a `Definition of done` section.

## Checklist file format

The generated checklist must use this structure:

```markdown
# Implementation checklist: spec title

Source spec: specs/plan-agent.md

## Task 1: Backend tests
- Primary role: Tests
- Reviewer role: Backend
- Files:
  - app/backend/tests/test_todos.py
- Steps:
  - [ ] Add a failing test for the behavior named in the spec.
  - [ ] Run the backend test command and confirm the expected failure.
  - [ ] Commit with a conventional-commit message after the implementation passes.
- Validation:
  - Command: cd app/backend && uv run pytest
  - Expected: all backend tests pass.

## Definition of done
- Backend tests pass.
- Frontend tests pass.
- The checklist links each acceptance criterion to at least one task.
```

When generating the real checklist, replace `spec title` with the title from the selected spec and expand the tasks so every acceptance criterion is covered.

## Done criteria

- The checklist file is written under `squad/tasks/`.
- The checklist references the source spec path.
- Every acceptance criterion maps to at least one task.
- Every task has a primary role, reviewer role, files, steps, validation command, expected result, and commit message.
````

- [ ] **Step 3: Check the skill metadata and required sections**

Run:

```bash
grep -E "^name: spec-to-tasks$|^description:|^# spec-to-tasks$|^## Purpose$|^## Inputs$|^## Concrete steps$|^## Checklist file format$" squad/skills/spec-to-tasks/skill.md
```

Expected: matching lines for the skill name, description, title, Purpose, Inputs, Concrete steps, and Checklist file format.

- [ ] **Step 4: Check the spec-to-checklist behavior**

Run:

```bash
grep -E "specs/plan-agent.md|squad/tasks/spec-checklist.md|Primary role|Reviewer role|cd app/backend && uv run pytest|cd app/frontend && npm test -- --run" squad/skills/spec-to-tasks/skill.md
```

Expected: matching lines for the default spec path, checklist output path, role fields, and both validation commands.

- [ ] **Step 5: Commit the spec-to-tasks skill**

Run:

```bash
git add squad/skills/spec-to-tasks/skill.md && git commit -m "docs: add spec to tasks skill"
```

Expected: commit succeeds with the conventional-commit message `docs: add spec to tasks skill`.

### Task 5.4: Create the generate-adr skill

**Files:**
- Create: `squad/skills/generate-adr/skill.md`
- Test: grep acceptance checks for ADR path, required sections, and numbering behavior

- [ ] **Step 1: Create the skill folder**

Run:

```bash
mkdir -p squad/skills/generate-adr
```

Expected: `squad/skills/generate-adr/` exists.

- [ ] **Step 2: Write `squad/skills/generate-adr/skill.md` with the complete skill body**

Required sections outline:
- YAML frontmatter with `name` and `description`
- `# generate-adr`
- `## Purpose`
- `## Inputs`
- `## Instructions`
- `## Concrete steps`
- `## ADR file format`
- `## Done criteria`

Create `squad/skills/generate-adr/skill.md` with this complete content:

````markdown
---
name: generate-adr
description: Generate a numbered architecture decision record in docs/adrs/NNN-title.md from a decision prompt.
---

# generate-adr

## Purpose

Capture workshop architecture decisions in a durable, reviewable format. The skill writes one ADR file under `docs/adrs/` using the path pattern `docs/adrs/NNN-title.md`.

## Inputs

- Decision prompt from the user.
- Optional status: `Proposed`, `Accepted`, or `Superseded`. Default to `Proposed`.
- Current files under `docs/adrs/`, when they exist.

## Instructions

- Stay self-contained. Use only repository files and the user's decision prompt.
- Do not contact external systems.
- Create `docs/adrs/` when it does not exist.
- Number ADRs with three digits. If no ADRs exist, start with `001`.
- Slug the decision title in lowercase with hyphens.
- Keep the ADR concise enough for workshop participants to read in two minutes.
- Use concrete consequences, not generic pros and cons.

## Concrete steps

1. Read the decision prompt and identify the decision title.
2. Inspect `docs/adrs/` for existing files named with three leading digits.
3. Choose the next number by adding one to the highest existing number, or use `001` when none exist.
4. Create the filename with the next number and slugified title, such as `docs/adrs/001-use-fastapi-for-workshop-api.md`.
5. Write the ADR with the required sections in the order shown below.
6. Include at least two alternatives considered.
7. Include validation notes that explain how the decision will be checked in this repo.
8. Report the created path and one-sentence summary.

## ADR file format

Use this exact section order:

```markdown
# ADR 001: Use FastAPI for the workshop API

Date: 2026-06-07
Status: Proposed

## Context

The workshop needs a small API with typed request and response models, quick local tests, and a clear contract that connects planning, implementation, and operations.

## Decision

Use FastAPI with Pydantic v2 for the backend API.

## Consequences

- Participants can inspect typed models and generated OpenAPI output.
- Backend tests can use FastAPI TestClient without a running server.
- The workshop stays focused on agentic SDLC patterns rather than framework setup.

## Alternatives considered

- Flask: simpler surface area, but weaker typed-model story for this workshop.
- Node/Express: familiar to many frontend engineers, but less aligned with the Pydantic contract used in the spec.

## Validation

- `cd app/backend && uv run pytest` passes.
- README and lab docs describe FastAPI as the backend framework.
```

When invoked for a different decision, keep the same section order and replace the example decision details with the user's decision.

## Done criteria

- One ADR file exists under `docs/adrs/`.
- The filename uses three digits and a hyphenated title.
- The ADR includes Context, Decision, Consequences, Alternatives considered, and Validation.
- The created ADR can be reviewed without reading the original chat.
````

- [ ] **Step 3: Check the skill metadata and required sections**

Run:

```bash
grep -E "^name: generate-adr$|^description:|^# generate-adr$|^## Purpose$|^## Concrete steps$|^## ADR file format$|^## Done criteria$" squad/skills/generate-adr/skill.md
```

Expected: matching lines for the skill name, description, title, Purpose, Concrete steps, ADR file format, and Done criteria.

- [ ] **Step 4: Check ADR path, numbering, and required ADR sections**

Run:

```bash
grep -E "docs/adrs/NNN-title.md|three digits|Context|Decision|Consequences|Alternatives considered|Validation" squad/skills/generate-adr/skill.md
```

Expected: matching lines for the ADR path pattern, numbering rule, and all required ADR sections.

- [ ] **Step 5: Commit the generate-adr skill**

Run:

```bash
git add squad/skills/generate-adr/skill.md && git commit -m "docs: add adr generation skill"
```

Expected: commit succeeds with the conventional-commit message `docs: add adr generation skill`.

### Task 5.5: Create the doc-freshness-audit skill

**Files:**
- Create: `squad/skills/doc-freshness-audit/skill.md`
- Test: grep acceptance checks for doc/code inventory, report sections, and stale-reference checks

- [ ] **Step 1: Create the skill folder**

Run:

```bash
mkdir -p squad/skills/doc-freshness-audit
```

Expected: `squad/skills/doc-freshness-audit/` exists.

- [ ] **Step 2: Write `squad/skills/doc-freshness-audit/skill.md` with the complete skill body**

Required sections outline:
- YAML frontmatter with `name` and `description`
- `# doc-freshness-audit`
- `## Purpose`
- `## Inputs`
- `## Instructions`
- `## Concrete steps`
- `## Report format`
- `## Done criteria`

Create `squad/skills/doc-freshness-audit/skill.md` with this complete content:

````markdown
---
name: doc-freshness-audit
description: Cross-check README and docs against current code paths, API routes, scripts, and lab materials.
---

# doc-freshness-audit

## Purpose

Find stale or misleading workshop documentation before participants hit it. The Docs role leads the audit, with Backend, Frontend, DevOps, and Reviewer contributing code-specific checks.

## Inputs

- `README.md`
- `prerequisites.md`
- `docs/**/*.md`
- `labs/**/*.md`
- Current backend, frontend, scripts, infra, and workflow files

## Instructions

- Stay self-contained. Use only repository files.
- Do not contact external systems.
- Do not rewrite docs during the audit unless the user explicitly asks for fixes after the report.
- Treat commands, file paths, API routes, model names, and lab promises as claims that must match the code.
- Write the audit report to `docs/doc-freshness-audit.md`.

## Concrete steps

1. Inventory documentation files:
   - `README.md`
   - `prerequisites.md`
   - Markdown files under `docs/`
   - Markdown files under `labs/`
2. Inventory code facts:
   - Backend routes in `app/backend/app/main.py`: `/health`, `/version`, and `/todos`.
   - Backend models in `app/backend/app/models.py`: `Todo`, `TodoCreate`, `TodoUpdate`, and `Priority`.
   - Frontend files in `app/frontend/src`: `api.ts`, `types.ts`, `App.tsx`, and components.
   - Scripts in `scripts/`: `preflight.sh`, `deploy.sh`, `reset.sh`, and `destroy.sh`.
   - Workflows under `.github/workflows/`.
3. Extract documentation claims about:
   - Setup commands.
   - Test commands.
   - API paths and request fields.
   - Priority values: `low`, `medium`, and `high`.
   - Model tiers: `MAI-Code-1-Flash`, `Codex`, and `Claude Opus`.
   - Azure resources used by the Operate section.
4. Compare each claim to the code inventory.
5. Classify each finding as:
   - `Fresh`: docs match code.
   - `Stale`: docs contradict code.
   - `Missing`: code exists but docs omit a participant-relevant detail.
   - `Unverified`: docs mention a live product surface that cannot be checked locally.
6. Write `docs/doc-freshness-audit.md` with the report format below.
7. End with a prioritized fix list limited to five items.

## Report format

```markdown
# Documentation freshness audit

Date: 2026-06-07

## Summary

- Fresh claims:
- Stale claims:
- Missing claims:
- Unverified claims:

## Claim table

| Area | Documentation claim | Source file | Code check | Status | Recommended fix |
|---|---|---|---|---|---|
| Backend API | `/todos?sort=priority` is supported | labs/02-implement/README.md | app/backend/app/main.py | Fresh | None |

## Priority fixes

1. Fix the highest-impact stale or missing claim first.
```

When generating the real report, fill every count and row with findings from the current repo.

## Done criteria

- The report exists at `docs/doc-freshness-audit.md`.
- The report includes Summary, Claim table, and Priority fixes.
- Every stale or missing finding names both the doc source and the code source.
- The report distinguishes local facts from live product surfaces.
````

- [ ] **Step 3: Check the skill metadata and required sections**

Run:

```bash
grep -E "^name: doc-freshness-audit$|^description:|^# doc-freshness-audit$|^## Purpose$|^## Concrete steps$|^## Report format$|^## Done criteria$" squad/skills/doc-freshness-audit/skill.md
```

Expected: matching lines for the skill name, description, title, Purpose, Concrete steps, Report format, and Done criteria.

- [ ] **Step 4: Check the audit-specific claims**

Run:

```bash
grep -E "README.md|docs/\\*\\*/\\*.md|labs/\\*\\*/\\*.md|/health|/version|/todos|MAI-Code-1-Flash|Codex|Claude Opus|docs/doc-freshness-audit.md" squad/skills/doc-freshness-audit/skill.md
```

Expected: matching lines for documentation inputs, API routes, model tiers, and the audit report path.

- [ ] **Step 5: Commit the doc-freshness-audit skill**

Run:

```bash
git add squad/skills/doc-freshness-audit/skill.md && git commit -m "docs: add documentation freshness audit skill"
```

Expected: commit succeeds with the conventional-commit message `docs: add documentation freshness audit skill`.

### Task 5.6: Create the codebase-onboarding-tour skill

**Files:**
- Create: `squad/skills/codebase-onboarding-tour/skill.md`
- Test: grep acceptance checks for role sections, tour output path, and repo areas

- [ ] **Step 1: Create the skill folder**

Run:

```bash
mkdir -p squad/skills/codebase-onboarding-tour
```

Expected: `squad/skills/codebase-onboarding-tour/` exists.

- [ ] **Step 2: Write `squad/skills/codebase-onboarding-tour/skill.md` with the complete skill body**

Required sections outline:
- YAML frontmatter with `name` and `description`
- `# codebase-onboarding-tour`
- `## Purpose`
- `## Inputs`
- `## Instructions`
- `## Concrete steps`
- `## Tour format`
- `## Done criteria`

Create `squad/skills/codebase-onboarding-tour/skill.md` with this complete content:

````markdown
---
name: codebase-onboarding-tour
description: Produce a guided tour of the workshop repo with Architect, Backend, and Frontend perspectives.
---

# codebase-onboarding-tour

## Purpose

Help participants quickly understand where to work in the reference repo. The Architect explains the overall shape, Backend explains the FastAPI service, Frontend explains the React app, and DevOps points to deployment seams.

## Inputs

- Current repository tree.
- `docs/plan.md` when present.
- Backend files under `app/backend/`.
- Frontend files under `app/frontend/`.
- Squad, lab, infra, and script folders.

## Instructions

- Stay self-contained. Use only repository files.
- Do not contact external systems.
- Do not modify application code.
- Write the tour to `docs/codebase-onboarding-tour.md`.
- Keep the tour practical: name the first file to open for each common task.
- Include one short exercise at the end so participants can test their understanding.

## Concrete steps

1. Read the top-level repository layout.
2. Identify the core learning path:
   - Plan artifacts under `specs/`.
   - Implement artifacts under `squad/` and `labs/02-implement/`.
   - Operate artifacts under `infra/`, `scripts/`, and `.github/workflows/`.
3. Have the Architect summarize the through-line from Plan to Implement to Operate.
4. Have the Backend role explain:
   - `app/backend/app/main.py`
   - `app/backend/app/models.py`
   - `app/backend/app/store.py`
   - `app/backend/tests/`
5. Have the Frontend role explain:
   - `app/frontend/src/App.tsx`
   - `app/frontend/src/api.ts`
   - `app/frontend/src/types.ts`
   - `app/frontend/src/components/`
   - `app/frontend/src/__tests__/`
6. Have the DevOps role explain:
   - `app/backend/Dockerfile`
   - `infra/main.bicep`
   - `scripts/preflight.sh`
   - `scripts/deploy.sh`
   - `.github/workflows/`
7. Write a `Where to start` table for common participant goals:
   - Implement priority feature.
   - Add bulk delete.
   - Fix the broken priority handler.
   - Update docs.
   - Deploy or reset the app.
8. Add a five-question self-check quiz with answers.

## Tour format

```markdown
# Codebase onboarding tour

## 1. The workshop story

Architect: how Plan, Implement, and Operate connect in this repo.

## 2. Start here

| Goal | First file to open | Why |
|---|---|---|
| Implement priority feature | specs/plan-agent.md | Source spec for the feature |

## 3. Backend tour

Backend: routes, models, store, tests, and version endpoint.

## 4. Frontend tour

Frontend: API client, types, components, tests, and sort UI.

## 5. Squad and skills tour

How squad.yaml and squad/skills support the Implement lab.

## 6. Operate tour

DevOps: Docker, Bicep, scripts, workflows, and incident reset points.

## 7. Self-check

Questions and answers that prove the participant can navigate the repo.
```

When generating the real tour, replace each role prompt line with concrete explanations from the current files.

## Done criteria

- The tour exists at `docs/codebase-onboarding-tour.md`.
- The tour names the first file to open for at least five common goals.
- Backend, Frontend, Architect, and DevOps perspectives are all present.
- The self-check has five questions and five answers.
````

- [ ] **Step 3: Check the skill metadata and required sections**

Run:

```bash
grep -E "^name: codebase-onboarding-tour$|^description:|^# codebase-onboarding-tour$|^## Purpose$|^## Concrete steps$|^## Tour format$|^## Done criteria$" squad/skills/codebase-onboarding-tour/skill.md
```

Expected: matching lines for the skill name, description, title, Purpose, Concrete steps, Tour format, and Done criteria.

- [ ] **Step 4: Check tour coverage**

Run:

```bash
grep -E "docs/codebase-onboarding-tour.md|Architect|Backend|Frontend|DevOps|app/backend/app/main.py|app/frontend/src/App.tsx|infra/main.bicep|Self-check" squad/skills/codebase-onboarding-tour/skill.md
```

Expected: matching lines for the tour output path, role perspectives, key files, and self-check section.

- [ ] **Step 5: Commit the codebase-onboarding-tour skill**

Run:

```bash
git add squad/skills/codebase-onboarding-tour/skill.md && git commit -m "docs: add codebase onboarding tour skill"
```

Expected: commit succeeds with the conventional-commit message `docs: add codebase onboarding tour skill`.

### Task 5.7: Create the Implement lab README

**Files:**
- Create: `labs/02-implement/README.md`
- Test: grep acceptance checks for live walkthroughs, reference skills, live memory growth, task menu, and stretch prompts

- [ ] **Step 1: Create the Implement lab folder**

Run:

```bash
mkdir -p labs/02-implement
```

Expected: `labs/02-implement/` exists.

- [ ] **Step 2: Write `labs/02-implement/README.md` with the complete lab guide**

Required sections outline:
- `# Lab 02: Implement with Squad`
- `## Learning objectives`
- `## Before you start`
- `## Live walkthrough 1: squad-standup`
- `## Live walkthrough 2: spec-to-tasks`
- `## Reference skills to explore later`
- `## Memory: watch it grow`
- `## Lab task menu`
- `## Stretch`
- `## Wrap-up checkpoint`

Create `labs/02-implement/README.md` with this complete content:

````markdown
# Lab 02: Implement with Squad

In this lab you use a pre-built eight-role Squad to move from a Plan-section spec into implementation work. The goal is not to finish every task. The goal is to see how role specialization, model selection, skills, and live memory change the way you work.

## Learning objectives

By the end of this lab you can:

- Run `squad doctor` to validate the workshop Squad setup.
- Explain why Frontend, Backend, Docs, Tests, DevOps, Reviewer, Architect, and Security use different model tiers.
- Run the `squad-standup` skill to coordinate multi-role work.
- Run the `spec-to-tasks` skill to convert a spec in `specs/` into a concrete implementation checklist.
- Describe how live memory changes a second task without relying on pre-seeded memories.
- Choose one implementation task from the menu and start it with the right roles.

## Before you start

1. Confirm you are at the repository root.
2. Confirm the app from Phase 2 exists under `app/backend/` and `app/frontend/`.
3. Validate the Squad setup:

   ```bash
   squad doctor
   ```

   Expected result: Squad reports the eight roles, the five skills, and the configured models.

4. Open `squad/squad.yaml` and notice the model tiers:
   - Cheap: `MAI-Code-1-Flash` for Docs and straightforward Tests work.
   - Medium: `Codex` for Frontend, DevOps, Reviewer, and tricky Tests work.
   - High: `Claude Opus` for Backend, Architect, and Security.

## Live walkthrough 1: squad-standup

Use this walkthrough with the facilitator. It demonstrates coordination before anyone edits code.

Run:

```bash
squad skill run squad-standup --focus "priority field implementation"
```

Watch for:

- One row for each role: Frontend, Backend, Docs, Tests, DevOps, Reviewer, Architect, and Security.
- The columns `Last task`, `Next task`, `Blockers`, and `Memory note`.
- Empty memory being reported honestly as `No live workshop memory yet` when nothing has been stored in this workshop session.
- A short `Next 15 minutes` checklist that turns discussion into action.

Facilitator prompt:

> Which role gave the most useful next action, and which role surfaced a blocker the rest of the team might have missed?

## Live walkthrough 2: spec-to-tasks

Use this walkthrough to connect the Plan section to implementation.

Run:

```bash
squad skill run spec-to-tasks --spec specs/plan-agent.md
```

Expected output:

- A checklist file under `squad/tasks/`.
- Tasks grouped around backend tests, backend implementation, frontend tests, frontend implementation, docs, and review.
- Each task includes a primary role, reviewer role, files, validation command, expected result, and commit message.

Open the generated checklist and find the task that covers the target feature:

> Add a `priority` field to to-do items, sortable in the UI high to low, with default `medium` applied to existing seeded items.

Discuss:

- Why does the checklist start with tests?
- Which work belongs to Backend versus Frontend?
- Where should Reviewer and Security appear even though this is not a security feature?

## Reference skills to explore later

These skills are included so you can explore them after the live walkthroughs or during async practice.

### generate-adr

Use when the team makes an architectural decision worth preserving.

Example:

```bash
squad skill run generate-adr --decision "Use the existing DELETE /todos/{todo_id} endpoint for bulk delete by issuing one request per selected item in the frontend."
```

Expected result: a numbered ADR under `docs/adrs/`.

### doc-freshness-audit

Use when code changes may have made docs stale.

Example:

```bash
squad skill run doc-freshness-audit
```

Expected result: `docs/doc-freshness-audit.md` with a claim table that compares docs to code.

### codebase-onboarding-tour

Use when joining the repo or helping a teammate find the right starting point.

Example:

```bash
squad skill run codebase-onboarding-tour
```

Expected result: `docs/codebase-onboarding-tour.md` with Architect, Backend, Frontend, and DevOps perspectives.

## Memory: watch it grow

This workshop demonstrates memory live. Do not pre-seed memories before the lab.

1. Start by running the standup before any workshop-specific memory is created:

   ```bash
   squad skill run squad-standup --focus "first pass"
   ```

   Expected observation: the standup says `No live workshop memory yet` for roles that have no relevant memory.

2. Complete one small task or decision during the lab. Example decision:

   > For this repo, priority sorting means high first, then medium, then low; existing seeded items default to medium.

3. Store that fact using the memory feature available in your Squad environment. Keep it scoped to this workshop repo.

4. Run a second standup:

   ```bash
   squad skill run squad-standup --focus "second pass after priority decision"
   ```

5. Compare the two standups:
   - What changed in the Memory note column?
   - Did any role give a more specific next task?
   - Did the memory reduce repeated explanation?

If your personal memory store already has unrelated entries, leave them alone. The point is to create at least one new workshop-relevant fact live and watch it influence the next Squad interaction.

## Lab task menu

Pick one task. You do not need to complete all three.

### Option A: Implement the priority feature

Use the spec from the Plan section and the generated checklist.

Recommended roles:

- Tests writes the first failing backend and frontend tests.
- Backend implements `Priority`, `TodoCreate.priority`, `TodoUpdate.priority`, `migrate_priorities`, and `/todos?sort=priority`.
- Frontend implements `PrioritySelect`, priority display, and sort toggling.
- Reviewer checks the final diff against the spec.

Validation:

```bash
cd app/backend && uv run pytest
cd app/frontend && npm test -- --run
```

### Option B: Add bulk delete

Add a UI flow that lets users select multiple to-do items and delete them. Keep the first version simple by calling the existing `DELETE /todos/{todo_id}` endpoint once per selected item from the frontend.

Recommended roles:

- Architect confirms that a new backend endpoint is not needed for the workshop version.
- Frontend owns selection state, button behavior, and empty-selection messaging.
- Tests covers selected-item deletion and the disabled state when nothing is selected.
- Docs adds a short note if the user-facing behavior changes.

Validation:

```bash
cd app/frontend && npm test -- --run
```

### Option C: Fix the broken priority handler branch

Use the deliberately broken priority sorting implementation supplied for the Operate story. Reproduce the failure, write the regression test, fix the handler, and keep notes that can feed the SRE section.

Recommended roles:

- Backend reproduces the `/todos?sort=priority` failure.
- Tests writes the regression test that fails before the fix.
- Reviewer checks that the fix restores high-to-low sorting without changing unrelated routes.
- DevOps confirms whether the fix affects build-version or deployment wiring.

Validation:

```bash
cd app/backend && uv run pytest
```

## Stretch

Choose one stretch if you finish early.

### Modify the Squad

Edit `squad/squad.yaml` and try one controlled change:

- Move Reviewer from `Codex` to `Claude Opus` for a high-stakes review.
- Move Docs from `MAI-Code-1-Flash` to `Codex` and compare output quality.
- Add a temporary `Product` role that focuses on participant clarity.

Run:

```bash
squad doctor
```

Discuss whether the change improved the work enough to justify the model cost.

### Write a sixth skill

Create a small skill under `squad/skills/` for one recurring workshop chore. Good candidates:

- `test-failure-summarizer`: turns failing pytest or Vitest output into likely owners.
- `lab-checkpoint-writer`: summarizes what a participant completed and where to resume.
- `release-note-drafter`: writes a short participant-facing change summary.

Keep the skill self-contained: name, description, instructions, concrete steps, output format, and done criteria.

## Wrap-up checkpoint

Before leaving this lab, make sure you can answer:

- Which role should own backend data-shape decisions?
- Which role should own a participant-facing README update?
- Why is `MAI-Code-1-Flash` useful even when stronger models are available?
- What changed after memory was created live?
- Which task would you hand to the Squad next?
````

- [ ] **Step 3: Check the lab README required sections**

Run:

```bash
grep -E "^# Lab 02: Implement with Squad$|^## Learning objectives$|^## Before you start$|^## Live walkthrough 1: squad-standup$|^## Live walkthrough 2: spec-to-tasks$|^## Reference skills to explore later$|^## Memory: watch it grow$|^## Lab task menu$|^## Stretch$|^## Wrap-up checkpoint$" labs/02-implement/README.md
```

Expected: matching lines for every required section heading.

- [ ] **Step 4: Check the lab contains required walkthrough and menu content**

Run:

```bash
grep -E "squad doctor|squad skill run squad-standup|squad skill run spec-to-tasks|No live workshop memory yet|Do not pre-seed memories|priority feature|bulk delete|broken priority handler|Write a sixth skill" labs/02-implement/README.md
```

Expected: matching lines for Squad validation, both live skills, live memory guidance, all three lab menu options, and the sixth-skill stretch.

- [ ] **Step 5: Commit the Implement lab README**

Run:

```bash
git add labs/02-implement/README.md && git commit -m "docs: add implement lab guide"
```

Expected: commit succeeds with the conventional-commit message `docs: add implement lab guide`.


---

## Phase 6: SRE / Operate Materials
**Depends on:** Phase 1 (app + /version), Phase 3 (deploy + alert)

### Task 6.1: Create the standalone priority-handler incident patch

**Files:**
- Create: `infra/incident.patch`
- Test: `infra/incident.patch`

- [ ] **Step 1: Generate the incident patch from the real backend**

  Generate the patch from the actual Phase 1 backend so the file paths **and** hunk line numbers are correct and `git apply` anchors it without fuzz. Do **not** hand-write the hunk header with a placeholder start line such as `@@ -1,6 +1,6 @@` — an incorrect `@@` start line makes `git apply` fail even with `--recount`, because `--recount` only recomputes the line *counts*, not the start line.

  ```bash
  # 1. Break only the priority-sort lookup in the real handler
  sed -i 's/PRIORITY_RANK\[todo.priority.value\]/PRIORITY_RANK[f"{todo.priority.value}_rank"]/' app/backend/app/main.py
  # 2. Capture the change as a patch
  git diff -- app/backend/app/main.py > infra/incident.patch
  # 3. Restore the working tree (the patch is now stored in infra/incident.patch)
  git checkout -- app/backend/app/main.py
  ```

  The resulting `infra/incident.patch` changes exactly this line in `get_todos`:

  ```diff
  -        return sorted(todos, key=lambda todo: (PRIORITY_RANK[todo.priority.value], todo.created_at))
  +        return sorted(todos, key=lambda todo: (PRIORITY_RANK[f"{todo.priority.value}_rank"], todo.created_at))
  ```

  > Because the patch is generated from the real file, its `@@` hunk header carries the correct start line. The apply commands below still pass `--recount` as belt-and-suspenders for minor participant-side line drift, but they now also succeed with a plain `git apply infra/incident.patch`.

- [ ] **Step 2: Check the patch applies to the Phase 1 backend**

  Run:

  ```bash
  git apply --recount --check infra/incident.patch
  ```

  Expected: exit code `0` and no output. If this does not apply, align `app/backend/app/main.py` to the Phase 1 API contract before continuing: the handler is `def get_todos(...)`, calls `list_todos()`, and priority sorting must use `PRIORITY_RANK[todo.priority.value]` and then `todo.created_at`.

- [ ] **Step 3: Document the apply and fix commands in the lab notes**

  Add these exact commands to the later lab README in Task 6.4:

  ```bash
  git apply --recount infra/incident.patch
  git apply --recount --reverse infra/incident.patch
  ```

  Expected content point: applying the patch changes `GET /todos?sort=priority` from HTTP `200` to HTTP `500`; reversing the patch is the intended fix that the Cloud Agent PR should produce.

- [ ] **Step 4: Commit the patch file**

  Run:

  ```bash
  git add infra/incident.patch && git commit -m "docs: add priority handler incident patch"
  ```

  Expected: a commit containing only `infra/incident.patch`.

### Task 6.2: Create the `broken-priority-handler` branch

**Files:**
- Modify: `app/backend/app/main.py` on branch `broken-priority-handler`
- Test: `app/backend/app/main.py`

- [ ] **Step 1: Create the incident branch from the integration branch**

  Cut the branch from the branch that actually contains the full backend — the integration branch that becomes `main`. During initial authoring the backend lives on `feat/workshop-implementation` (it has not been merged to `main` yet), so branch from there; branching from an empty `main` would leave `app/backend/app/main.py` absent and the next step's `git apply` would fail. In the published reference repo this branch sits exactly one commit ahead of `main`.

  ```bash
  git switch feat/workshop-implementation
  git switch -c broken-priority-handler
  ```

  Expected: `git branch --show-current` prints `broken-priority-handler`, and `app/backend/app/main.py` exists on this branch (the patch in the next step needs it).

- [ ] **Step 2: Apply the standalone patch**

  Run:

  ```bash
  git apply --recount infra/incident.patch
  git diff -- app/backend/app/main.py
  ```

  Expected diff includes this changed line:

  ```diff
  -        return sorted(todos, key=lambda todo: (PRIORITY_RANK[todo.priority.value], todo.created_at))
  +        return sorted(todos, key=lambda todo: (PRIORITY_RANK[f"{todo.priority.value}_rank"], todo.created_at))
  ```

- [ ] **Step 3: Verify the broken handler returns HTTP 500**

  Run:

  ```bash
  cd app/backend && uv run python - <<'PY'
  from fastapi.testclient import TestClient
  from app.main import app

  client = TestClient(app, raise_server_exceptions=False)
  response = client.get("/todos?sort=priority")
  print(response.status_code)
  print(response.text[:80])
  PY
  ```

  Expected output:

  ```text
  500
  Internal Server Error
  ```

- [ ] **Step 4: Verify the reverse patch is the fix**

  Run:

  ```bash
  git apply --recount --reverse --check infra/incident.patch
  ```

  Expected: exit code `0` and no output. This proves the Cloud Agent's fix is to restore the original `PRIORITY_RANK[todo.priority.value]` lookup.

- [ ] **Step 5: Commit the broken branch**

  Run:

  ```bash
  git add app/backend/app/main.py && git commit -m "test: add broken priority handler"
  ```

  Expected: the `broken-priority-handler` branch has one commit that deliberately breaks only the priority-sort handler.

- [ ] **Step 6: Return to the integration branch**

  Run:

  ```bash
  git switch feat/workshop-implementation
  ```

  Expected: `git branch --show-current` prints `feat/workshop-implementation`. All remaining Phase 6 tasks (6.3–6.9) are authored here; the `broken-priority-handler` branch is left in place as a deliverable.

### Task 6.3: Create the SRE incident issue template

**Files:**
- Create: `.github/ISSUE_TEMPLATE/sre-incident.md`
- Test: `.github/ISSUE_TEMPLATE/sre-incident.md`

- [ ] **Step 1: Confirm you are on the integration branch**

  Tasks 6.3–6.9 are authored on the integration branch (`feat/workshop-implementation`) — the same branch you returned to at the end of Task 6.2, and the branch that becomes `main`. Confirm it before adding docs (do **not** switch to `main`, which does not yet contain the app):

  ```bash
  git switch feat/workshop-implementation
  ```

  Expected: `git branch --show-current` prints `feat/workshop-implementation`.

- [ ] **Step 2: Write the issue template**

  Create `.github/ISSUE_TEMPLATE/sre-incident.md` with exactly this content:

  ```markdown
  ---
  name: SRE incident diagnosis
  about: Capture an Azure SRE Agent diagnosis so Copilot Cloud Agent can produce a fix PR.
  title: "[SRE] /todos priority sort returns HTTP 500"
  labels: ["sre", "incident", "cloud-agent"]
  assignees: ""
  ---

  ## Summary
  SRE Agent: state whether this is the known priority-sort incident or another 5xx regression, and include when the alert started.

  ## Impacted endpoint
  - Endpoint: `GET /todos?sort=priority`
  - Expected healthy response: HTTP 200 with todo items sorted high, medium, low
  - Observed response: HTTP 500

  ## Evidence/logs
  SRE Agent: include the App Insights request failure row, exception type and message, and one query or portal link used for evidence. Include a short excerpt only; do not paste secrets.

  ## Suspected commit
  SRE Agent: call `GET /version` on the deployed backend and paste the `commit` value. Use that build SHA to identify the suspect deployment or merge commit.

  - `/version` commit:
  - Suspected commit or PR:
  - Reason this commit is suspect:

  ## Proposed fix
  SRE Agent: describe the smallest code or configuration change. For the priority-sort incident, restore the `PRIORITY_RANK[todo.priority.value]` lookup in `app/backend/app/main.py`.

  ## Cloud Agent handoff
  Cloud Agent: open a PR that implements the proposed fix, keeps the Phase 1 and Phase 3 `/version` plus `BUILD_SHA` wiring unchanged, and includes a backend verification note for `GET /todos?sort=priority`.
  ```

- [ ] **Step 3: Check the required headings**

  Run:

  ```bash
  grep -F "## Summary" .github/ISSUE_TEMPLATE/sre-incident.md
  grep -F "## Impacted endpoint" .github/ISSUE_TEMPLATE/sre-incident.md
  grep -F "## Evidence/logs" .github/ISSUE_TEMPLATE/sre-incident.md
  grep -F "## Suspected commit" .github/ISSUE_TEMPLATE/sre-incident.md
  grep -F "## Proposed fix" .github/ISSUE_TEMPLATE/sre-incident.md
  ```

  Expected: each command prints the matching heading once.

- [ ] **Step 4: Check the `/version` handoff text**

  Run:

  ```bash
  grep -F 'call `GET /version`' .github/ISSUE_TEMPLATE/sre-incident.md
  grep -F 'BUILD_SHA' .github/ISSUE_TEMPLATE/sre-incident.md
  ```

  Expected: both commands print one line, confirming the template references the existing build-version wiring without redefining it.

- [ ] **Step 5: Commit the issue template**

  Run:

  ```bash
  git add .github/ISSUE_TEMPLATE/sre-incident.md && git commit -m "docs: add SRE incident issue template"
  ```

  Expected: a commit containing only `.github/ISSUE_TEMPLATE/sre-incident.md`.

### Task 6.4: Create the main Operate lab README

**Files:**
- Create: `labs/03-sre/README.md`
- Test: `labs/03-sre/README.md`

- [ ] **Step 1: Write the lab overview and timing note**

  Create `labs/03-sre/README.md` with these top sections and content points:

  ```markdown
  # Lab 03: SRE / Operate

  This lab shows the operate-side handoff: Azure alert -> SRE Agent diagnosis -> GitHub Issue -> Copilot Cloud Agent PR -> human review -> redeploy -> alert clears.

  This lab consumes the Phase 1 `/version` endpoint and the Phase 3 `BUILD_SHA` deployment wiring. Do not rebuild that mechanism here; use it to correlate the deployed app with the commit that is currently running.

  ## Timing reality

  The full loop normally takes 20-45 minutes wall-clock because alert evaluation, SRE Agent investigation, issue creation, Cloud Agent pickup, PR review, container rebuild, redeploy, and alert auto-resolve all take time. The workshop intro should use the 60-90 second pre-recorded teaser described in `teaser-recording.md`; the live lab run is best-effort follow-along material.

  ## What you will produce

  - A deployed backend on Azure Container Apps and frontend on Azure Static Web Apps
  - An SRE Agent connected to the Azure alert and the GitHub repository
  - A deliberate priority-sort incident that returns HTTP 500 from `GET /todos?sort=priority`
  - A GitHub Issue using `.github/ISSUE_TEMPLATE/sre-incident.md`
  - A Copilot Cloud Agent PR that restores correct priority sorting
  ```

- [ ] **Step 2: Add Phase 1: Deploy**

  Add this section to `labs/03-sre/README.md`:

  ```markdown
  ## Phase 1: Deploy

  1. Run the deployment wrapper from the repo root:

     ```bash
     make deploy
     ```

     Expected: the script provisions or updates ACR, Azure Container Apps, Static Web Apps, Log Analytics, Application Insights, and the 5xx metric alert from Phase 3.

  2. Set `BACKEND_URL` from the deployed Container App. These names match the workshop defaults used by the deploy script:

     ```bash
     export AZURE_RESOURCE_GROUP="rg-sdlc-workshop"
     export ACA_APP_NAME="sdlcworkshop-backend"
     export BACKEND_URL="https://$(az containerapp show --resource-group "$AZURE_RESOURCE_GROUP" --name "$ACA_APP_NAME" --query properties.configuration.ingress.fqdn -o tsv)"
     ```

  3. Verify the healthy app:

     ```bash
     curl -fsS "$BACKEND_URL/health"
     curl -fsS "$BACKEND_URL/version"
     curl -i "$BACKEND_URL/todos?sort=priority"
     ```

     Expected: `/health` returns `{"status":"ok"}`, `/version` returns JSON with `version` and `commit`, and `/todos?sort=priority` returns HTTP 200 before the incident is injected.
  ```

- [ ] **Step 3: Add Phase 2: Onboard SRE Agent**

  Add this section to `labs/03-sre/README.md`:

  ```markdown
  ## Phase 2: Onboard SRE Agent

  Follow `sre-agent-onboarding.md`.

  Grant only these scopes:

  - Azure Monitor Reader on the workshop resource group
  - Reader on the Application Insights component
  - GitHub repository `contents:read` and `issues:write` through a fine-grained PAT or GitHub App

  Point the SRE Agent at the Phase 3 5xx alert and this GitHub repository. The SRE Agent opens an issue; it does not push code.
  ```

- [ ] **Step 4: Add Phase 3: Inject incident**

  Add this section to `labs/03-sre/README.md`:

  ```markdown
  ## Phase 3: Inject incident

  Use either the provided branch or the standalone patch.

  ### Option A: use the provided branch

  ```bash
  git fetch origin broken-priority-handler
  git switch broken-priority-handler
  git push -u origin broken-priority-handler
  gh pr create --base main --head broken-priority-handler --title "test: inject priority handler incident" --body "Workshop incident seed: priority sorting returns HTTP 500."
  ```

  Merge that PR to trigger the normal CD path.

  ### Option B: apply the patch in your own repo

  ```bash
  git switch main
  git pull --ff-only
  git switch -c inject-priority-incident
  git apply infra/incident.patch
  git add app/backend/app/main.py
  git commit -m "test: inject priority handler incident"
  git push -u origin inject-priority-incident
  gh pr create --base main --head inject-priority-incident --title "test: inject priority handler incident" --body "Workshop incident seed: priority sorting returns HTTP 500."
  ```

  Merge that PR to deploy the broken handler.

  The fix is the reverse of the patch:

  ```bash
  git apply --reverse infra/incident.patch
  ```
  ```

- [ ] **Step 5: Add Phase 4: Watch the loop close**

  Add this section to `labs/03-sre/README.md`:

  ```markdown
  ## Phase 4: Watch the loop close

  1. Generate failing traffic after the broken handler deploys:

     ```bash
     for i in {1..20}; do curl -s -o /dev/null -w "%{http_code}\n" "$BACKEND_URL/todos?sort=priority"; sleep 3; done
     ```

     Expected: repeated `500` responses.

  2. Watch Azure Monitor for the Phase 3 alert to fire.
  3. Watch the SRE Agent investigate App Insights request failures and exceptions.
  4. Confirm the SRE Agent calls `GET /version` and uses the returned `commit` as the suspected build SHA.
  5. Confirm the SRE Agent opens a GitHub Issue using `.github/ISSUE_TEMPLATE/sre-incident.md`.
  6. Use the Cloud Agent setup from `cloud-agent-setup.md` so Copilot Cloud Agent opens a PR that restores the correct `PRIORITY_RANK[todo.priority.value]` lookup.
  7. Review and merge the Cloud Agent PR.
  8. Wait for CD to rebuild and redeploy. If CD is not automatic, run `make deploy`.
  9. Re-run the endpoint check and wait for alert auto-resolve:

     ```bash
     curl -i "$BACKEND_URL/todos?sort=priority"
     curl -fsS "$BACKEND_URL/version"
     ```

     Expected: `/todos?sort=priority` returns HTTP 200 and `/version` reports the build SHA for the fixed deployment.
  ```

- [ ] **Step 6: Add Phase 5: Stretch second scenario**

  Add this section to `labs/03-sre/README.md`:

  ```markdown
  ## Phase 5: Stretch second scenario

  Run `config-error-stretch.md` after the priority incident has been fixed. The stretch incident changes runtime configuration so the app fails before request handling. It teaches a different diagnosis path: container startup logs and revision configuration instead of a code typo in the priority handler.

  ## Troubleshooting

  Use `troubleshooting.md` for the four expected failure modes: alert is not firing, SRE Agent is not seeing logs, Cloud Agent did not pick up the issue, and PR did not deploy.
  ```

- [ ] **Step 7: Check the numbered phases and required links**

  Run:

  ```bash
  grep -F "## Phase 1: Deploy" labs/03-sre/README.md
  grep -F "## Phase 2: Onboard SRE Agent" labs/03-sre/README.md
  grep -F "## Phase 3: Inject incident" labs/03-sre/README.md
  grep -F "## Phase 4: Watch the loop close" labs/03-sre/README.md
  grep -F "## Phase 5: Stretch second scenario" labs/03-sre/README.md
  grep -F "20-45 minutes" labs/03-sre/README.md
  grep -F "60-90 second pre-recorded teaser" labs/03-sre/README.md
  ```

  Expected: each command prints one matching line.

- [ ] **Step 8: Commit the lab README**

  Run:

  ```bash
  git add labs/03-sre/README.md && git commit -m "docs: add operate lab walkthrough"
  ```

  Expected: a commit containing only `labs/03-sre/README.md`.

### Task 6.5: Create the SRE Agent onboarding walkthrough

**Files:**
- Create: `labs/03-sre/sre-agent-onboarding.md`
- Test: `labs/03-sre/sre-agent-onboarding.md`

- [ ] **Step 1: Write the purpose, prerequisites, and screenshot policy**

  Create `labs/03-sre/sre-agent-onboarding.md` with these sections and content points:

  ```markdown
  # SRE Agent onboarding walkthrough

  UI labels change often. Follow the intent of each step if the portal text has moved, and refresh the screenshots before each workshop run.

  ## Prerequisites

  - `make deploy` completed successfully
  - The Phase 3 5xx alert exists and has auto-resolve enabled
  - You can assign Azure RBAC roles in the workshop resource group
  - You can create either a fine-grained GitHub PAT or a GitHub App installation for this repo
  - Copilot Cloud Agent setup is completed with `cloud-agent-setup.md`

  ## Screenshot markers

  Every line beginning with `📸 Capture screenshot:` is a facilitator capture point. Store screenshots with the lab materials or slide deck, not inside this repo unless the workshop owner explicitly wants image assets committed.
  ```

- [ ] **Step 2: Add Azure SRE Agent creation UI steps**

  Add this section:

  ```markdown
  ## 1. Create or open the SRE Agent

  1. Open the Azure Portal.
  2. Search for `SRE Agent` from the top search box. If the product surface has moved, search from Azure Monitor or Copilot for Azure.
  3. Select the subscription that contains the workshop resource group.
  4. Create a new SRE Agent named `sdlc-workshop-sre-agent`.
  5. Select the workshop resource group created by `make deploy`.

  📸 Capture screenshot: SRE Agent creation page showing subscription, resource group, and agent name.
  ```

- [ ] **Step 3: Add least-privilege Azure scope steps**

  Add this section:

  ```markdown
  ## 2. Grant Azure scopes

  Grant the agent identity only these Azure roles:

  | Scope | Role | Why |
  |---|---|---|
  | Workshop resource group | Monitor Reader | Read alert state, metrics, and monitor resources |
  | Application Insights component | Reader | Read request, dependency, trace, and exception telemetry |

  Steps:

  1. Open the workshop resource group.
  2. Open Access control (IAM).
  3. Add role assignment: `Monitor Reader`.
  4. Select the SRE Agent managed identity or service principal.
  5. Open the Application Insights resource created by Phase 3.
  6. Open Access control (IAM).
  7. Add role assignment: `Reader`.
  8. Select the same SRE Agent identity.

  📸 Capture screenshot: resource group IAM page showing Monitor Reader assigned to the SRE Agent.
  📸 Capture screenshot: Application Insights IAM page showing Reader assigned to the SRE Agent.
  ```

- [ ] **Step 4: Add GitHub repository connection steps**

  Add this section:

  ```markdown
  ## 3. Connect the GitHub repository

  Prefer a GitHub App installation. Use a fine-grained PAT only when the SRE Agent UI cannot install a GitHub App.

  Required repository permissions:

  | Permission | Level |
  |---|---|
  | Metadata | Read |
  | Contents | Read |
  | Issues | Read and write |

  Do not grant contents write, pull request write, administration, secrets, actions write, or organization-wide access to the SRE Agent credential.

  Steps:

  1. In the SRE Agent setup page, choose GitHub as the code host.
  2. Select repository `sdlc-workshop-todo`.
  3. Authenticate with the GitHub App installation or paste the fine-grained PAT.
  4. Confirm the connection test can read repository contents.
  5. Confirm the issue creation test can open an issue, then close the test issue.

  📸 Capture screenshot: GitHub connection page showing repo `sdlc-workshop-todo` and read contents/write issues scopes.
  ```

- [ ] **Step 5: Add alert and investigation instruction steps**

  Add this section:

  ```markdown
  ## 4. Point the SRE Agent at the alert and investigation workflow

  1. In the SRE Agent, add the Phase 3 alert rule for the todo endpoint 5xx rate.
  2. Set the target service to the backend Container App.
  3. Set the telemetry source to the Application Insights component.
  4. Add these investigation instructions:

     ```text
     When the todo endpoint 5xx alert fires:
     1. Query App Insights requests and exceptions for GET /todos?sort=priority.
     2. Call the deployed backend GET /version endpoint and record the commit value.
     3. Use the commit value as the suspected build SHA in the GitHub issue.
     4. Open a GitHub issue with .github/ISSUE_TEMPLATE/sre-incident.md.
     5. Do not push code. Copilot Cloud Agent owns the PR.
     ```

  5. Save the SRE Agent configuration.

  📸 Capture screenshot: alert selection page showing the todo 5xx alert.
  📸 Capture screenshot: saved investigation instructions.
  ```

- [ ] **Step 6: Add KQL validation queries**

  Add this section:

  ```markdown
  ## 5. Validate telemetry access

  Run these queries from Application Insights Logs while the app is healthy and again after incident injection.

  Requests:

  ```kusto
  requests
  | where timestamp > ago(2h)
  | where url has "/todos" and url has "sort=priority"
  | summarize total=count(), failures=countif(success == false) by resultCode, bin(timestamp, 5m)
  | order by timestamp desc
  ```

  Exceptions:

  ```kusto
  exceptions
  | where timestamp > ago(2h)
  | order by timestamp desc
  | project timestamp, type, outerMessage, operation_Id, cloud_RoleName
  | take 20
  ```

  📸 Capture screenshot: requests query showing 500 responses after the incident.
  📸 Capture screenshot: exceptions query showing the priority-rank KeyError after the incident.
  ```

- [ ] **Step 7: Check screenshot markers and permission text**

  Run:

  ```bash
  grep -F "📸 Capture screenshot:" labs/03-sre/sre-agent-onboarding.md
  grep -F "Monitor Reader" labs/03-sre/sre-agent-onboarding.md
  grep -F "Contents | Read" labs/03-sre/sre-agent-onboarding.md
  grep -F "Issues | Read and write" labs/03-sre/sre-agent-onboarding.md
  ```

  Expected: screenshot markers print at least seven lines, and each required permission appears.

- [ ] **Step 8: Commit the onboarding guide**

  Run:

  ```bash
  git add labs/03-sre/sre-agent-onboarding.md && git commit -m "docs: add SRE Agent onboarding guide"
  ```

  Expected: a commit containing only `labs/03-sre/sre-agent-onboarding.md`.

### Task 6.6: Create the GitHub Cloud Agent setup guide

**Files:**
- Create: `labs/03-sre/cloud-agent-setup.md`
- Test: `labs/03-sre/cloud-agent-setup.md`

- [ ] **Step 1: Write the guide header and responsibilities**

  Create `labs/03-sre/cloud-agent-setup.md` with these sections and content points:

  ```markdown
  # GitHub Cloud Agent setup guide

  ## Goal

  Enable Copilot Cloud Agent so a GitHub Issue opened by the SRE Agent can become a reviewed PR. The SRE Agent diagnoses and writes the issue. Cloud Agent reads that issue, changes code in a branch, and opens a PR. A human reviews and merges.

  ## Responsibility split

  | Actor | Allowed action |
  |---|---|
  | SRE Agent | Read Azure telemetry, read repo contents, write GitHub Issues |
  | Copilot Cloud Agent | Create branch, edit code, open PR |
  | Human reviewer | Review, merge, and redeploy |
  ```

- [ ] **Step 2: Add repository enablement steps**

  Add this section:

  ```markdown
  ## 1. Enable Copilot Cloud Agent for the repo

  1. Open GitHub repository `sdlc-workshop-todo`.
  2. Open Settings.
  3. Open Copilot or Copilot coding agent settings.
  4. Enable the coding agent for this repository.
  5. Confirm GitHub Actions are enabled for the repository.
  6. Confirm branch protection still requires human review before merge.

  Verification: create a short test issue titled `Cloud Agent smoke test`, ask Copilot Cloud Agent to propose a documentation-only PR, then close the issue and PR after confirming the agent can start.
  ```

- [ ] **Step 3: Add SRE Agent GitHub credential permissions**

  Add this section:

  ```markdown
  ## 2. Create the SRE Agent GitHub credential

  Prefer a GitHub App installation:

  - Repository access: only `sdlc-workshop-todo`
  - Metadata: read
  - Contents: read
  - Issues: read and write

  Fine-grained PAT alternative:

  - Resource owner: the account or organization that owns `sdlc-workshop-todo`
  - Repository access: only `sdlc-workshop-todo`
  - Expiration: 7-30 days for workshops
  - Contents: read-only
  - Issues: read and write
  - Metadata: read-only

  Do not grant the SRE Agent credential contents write, pull requests write, actions write, secrets access, administration, or access to all repositories.
  ```

- [ ] **Step 4: Add Cloud Agent issue handoff instructions**

  Add this section:

  ```markdown
  ## 3. Configure the issue-to-PR handoff

  Use the repository's current Cloud Agent trigger. If the UI offers multiple triggers, choose the one that starts work from a GitHub Issue and opens a PR.

  The SRE Agent issue must include:

  - `## Summary`
  - `## Impacted endpoint`
  - `## Evidence/logs`
  - `## Suspected commit`
  - `## Proposed fix`

  For the priority incident, the proposed fix should say: restore the `PRIORITY_RANK[todo.priority.value]` lookup in `app/backend/app/main.py` and keep the Phase 1 and Phase 3 `/version` plus `BUILD_SHA` wiring unchanged.
  ```

- [ ] **Step 5: Add least-privilege checklist**

  Add this section:

  ```markdown
  ## Least-privilege checklist

  - SRE Agent can write issues but cannot write repository contents.
  - SRE Agent can read App Insights logs but cannot mutate Azure resources.
  - Cloud Agent creates a PR; it does not merge directly to `main`.
  - Branch protection requires human review.
  - The PR diff changes the broken handler only; `/version`, `BUILD_SHA`, deployment credentials, and alert definitions remain unchanged.
  - Workshop PATs are deleted or expire after the event.
  ```

- [ ] **Step 6: Check required permission and setup terms**

  Run:

  ```bash
  grep -F "Enable Copilot Cloud Agent" labs/03-sre/cloud-agent-setup.md
  grep -F "Contents: read" labs/03-sre/cloud-agent-setup.md
  grep -F "Issues: read and write" labs/03-sre/cloud-agent-setup.md
  grep -F "least-privilege" labs/03-sre/cloud-agent-setup.md
  grep -F "Branch protection requires human review" labs/03-sre/cloud-agent-setup.md
  ```

  Expected: each command prints at least one matching line.

- [ ] **Step 7: Commit the Cloud Agent guide**

  Run:

  ```bash
  git add labs/03-sre/cloud-agent-setup.md && git commit -m "docs: add Cloud Agent setup guide"
  ```

  Expected: a commit containing only `labs/03-sre/cloud-agent-setup.md`.

### Task 6.7: Create the Operate troubleshooting guide

**Files:**
- Create: `labs/03-sre/troubleshooting.md`
- Test: `labs/03-sre/troubleshooting.md`

- [ ] **Step 1: Write the guide header**

  Create `labs/03-sre/troubleshooting.md` with this opening content:

  ```markdown
  # Operate lab troubleshooting

  Use this guide during the SRE loop. Check the failure mode that matches where the loop stopped.
  ```

- [ ] **Step 2: Add failure mode 1: alert is not firing**

  Add this section:

  ```markdown
  ## Alert is not firing

  Checks:

  1. Confirm the broken handler is deployed:

     ```bash
     curl -i "$BACKEND_URL/todos?sort=priority"
     ```

     Expected: HTTP 500 while the incident is active.

  2. Generate enough failed requests for the alert evaluation window:

     ```bash
     for i in {1..30}; do curl -s -o /dev/null -w "%{http_code}\n" "$BACKEND_URL/todos?sort=priority"; sleep 2; done
     ```

  3. In Azure Monitor, confirm the alert rule scope is the backend Application Insights or Container App metric resource from Phase 3.
  4. Confirm the signal filters the todo endpoint 5xx rate, not only `/health`.
  5. Confirm alert auto-resolve is enabled.
  6. Confirm the alert is enabled and not suppressed by an action-rule maintenance window.
  ```

- [ ] **Step 3: Add failure mode 2: SRE Agent is not seeing logs**

  Add this section:

  ```markdown
  ## SRE Agent is not seeing logs

  Checks:

  1. Confirm the app still emits telemetry to the Phase 3 Application Insights component.
  2. Confirm the SRE Agent identity has Monitor Reader on the resource group and Reader on Application Insights.
  3. Run the requests query from `sre-agent-onboarding.md` manually in Application Insights Logs.
  4. Run the exceptions query from `sre-agent-onboarding.md` manually in Application Insights Logs.
  5. Confirm the SRE Agent is pointed at the same Application Insights resource queried manually.
  6. If manual queries show no data, redeploy with `make deploy` and re-check the Phase 3 telemetry configuration.
  ```

- [ ] **Step 4: Add failure mode 3: Cloud Agent did not pick up the issue**

  Add this section:

  ```markdown
  ## Cloud Agent did not pick up the issue

  Checks:

  1. Confirm Copilot Cloud Agent is enabled for repository `sdlc-workshop-todo`.
  2. Confirm the SRE issue is in the same repository, not in a tracking repo.
  3. Confirm the issue includes `## Proposed fix` with an actionable change.
  4. Confirm the current Cloud Agent trigger was used for the issue.
  5. Confirm the repository allows the agent to create branches and PRs.
  6. Confirm branch protection requires review but does not block agent branch creation.
  7. If the issue was opened before Cloud Agent was enabled, add a new comment asking Cloud Agent to implement the proposed fix or open a fresh incident issue.
  ```

- [ ] **Step 5: Add failure mode 4: PR did not deploy**

  Add this section:

  ```markdown
  ## PR did not deploy

  Checks:

  1. Confirm the Cloud Agent PR was merged into `main`.
  2. Confirm GitHub Actions are enabled and the CD workflow from Phase 3 ran after the merge.
  3. Confirm the workflow built the backend image with `BUILD_SHA` set from the merge commit SHA.
  4. Confirm the image was pushed to ACR and the Container App revision updated.
  5. Confirm `/version` returns the merge commit SHA:

     ```bash
     curl -fsS "$BACKEND_URL/version"
     ```

  6. Confirm the fixed endpoint returns HTTP 200:

     ```bash
     curl -i "$BACKEND_URL/todos?sort=priority"
     ```

  7. If CD is intentionally disabled for the workshop, run `make deploy` from `main`.
  8. Wait for the alert auto-resolve window after the endpoint returns HTTP 200.
  ```

- [ ] **Step 6: Check all four required failure modes**

  Run:

  ```bash
  grep -F "## Alert is not firing" labs/03-sre/troubleshooting.md
  grep -F "## SRE Agent is not seeing logs" labs/03-sre/troubleshooting.md
  grep -F "## Cloud Agent did not pick up the issue" labs/03-sre/troubleshooting.md
  grep -F "## PR did not deploy" labs/03-sre/troubleshooting.md
  ```

  Expected: each command prints one matching heading.

- [ ] **Step 7: Commit the troubleshooting guide**

  Run:

  ```bash
  git add labs/03-sre/troubleshooting.md && git commit -m "docs: add operate troubleshooting guide"
  ```

  Expected: a commit containing only `labs/03-sre/troubleshooting.md`.

### Task 6.8: Create the config-error stretch guide

**Files:**
- Create: `labs/03-sre/config-error-stretch.md`
- Test: `labs/03-sre/config-error-stretch.md`

- [ ] **Step 1: Write the scenario and safety reset**

  Create `labs/03-sre/config-error-stretch.md` with this opening content:

  ```markdown
  # Stretch: config-error incident variant

  Run this only after the priority-handler incident has been fixed. This scenario breaks runtime configuration instead of application code, so the SRE Agent diagnosis should focus on Container App revision settings and startup logs.

  Keep a reset path ready:

  ```bash
  make deploy
  ```

  Expected reset behavior: Phase 3 infrastructure and deployment settings are reapplied from source control.
  ```

- [ ] **Step 2: Add the injection steps**

  Add this section:

  ```markdown
  ## Inject the config error

  Set these variables to the deployed resource names printed by `make deploy`:

  ```bash
  export AZURE_RESOURCE_GROUP="rg-sdlc-workshop"
  export ACA_APP_NAME="sdlcworkshop-backend"
  ```

  Override the Container App command with a typo in the module name:

  ```bash
  az containerapp update \
    --resource-group "$AZURE_RESOURCE_GROUP" \
    --name "$ACA_APP_NAME" \
    --command "uvicorn" \
    --args "app.mian:app --host 0.0.0.0 --port 8000"
  ```

  Expected: a new revision starts with the typo `app.mian:app`, the backend cannot import the FastAPI module, and requests to `/todos?sort=priority` return a 5xx response from the platform while the bad revision is active.
  ```

- [ ] **Step 3: Add diagnosis and fix guidance**

  Add this section:

  ```markdown
  ## Expected SRE Agent diagnosis

  The SRE Agent should report:

  - Impacted endpoint: `GET /todos?sort=priority`
  - Evidence: Container App revision startup failure and logs containing `Could not import module "app.mian"`
  - Build correlation: if `/version` is unavailable because the app cannot start, state that explicitly and use the active Container App revision image metadata as the deployment clue
  - Proposed fix: restore the command to `uvicorn app.main:app --host 0.0.0.0 --port 8000` or redeploy from source with `make deploy`

  ## Fix the config error

  Preferred fix:

  ```bash
  make deploy
  ```

  Direct Azure fix for facilitator recovery:

  ```bash
  az containerapp update \
    --resource-group "$AZURE_RESOURCE_GROUP" \
    --name "$ACA_APP_NAME" \
    --command "uvicorn" \
    --args "app.main:app --host 0.0.0.0 --port 8000"
  ```

  Expected: the next revision starts successfully, `/health` returns HTTP 200, `/todos?sort=priority` returns HTTP 200, and the alert auto-resolves after the evaluation window.
  ```

- [ ] **Step 4: Check required config-error content**

  Run:

  ```bash
  grep -F "config-error incident variant" labs/03-sre/config-error-stretch.md
  grep -F "app.mian:app" labs/03-sre/config-error-stretch.md
  grep -F "Could not import module" labs/03-sre/config-error-stretch.md
  grep -F "make deploy" labs/03-sre/config-error-stretch.md
  ```

  Expected: each command prints at least one matching line.

- [ ] **Step 5: Commit the stretch guide**

  Run:

  ```bash
  git add labs/03-sre/config-error-stretch.md && git commit -m "docs: add config error stretch scenario"
  ```

  Expected: a commit containing only `labs/03-sre/config-error-stretch.md`.

### Task 6.9: Create the pre-recorded teaser guide

**Files:**
- Create: `labs/03-sre/teaser-recording.md`
- Test: `labs/03-sre/teaser-recording.md`

- [ ] **Step 1: Write the purpose and timing reality**

  Create `labs/03-sre/teaser-recording.md` with this content:

  ```markdown
  # Pre-recorded SRE loop teaser

  ## Purpose

  Record a 60-90 second buffer video for the workshop intro. The live SRE loop is valuable but slow: expect 20-45 minutes wall-clock from broken deployment to alert auto-resolve. The teaser gives the audience the payoff before self-paced work begins.

  ## Recording setup

  Use the same deployed reference app and the same `broken-priority-handler` incident used in Lab 03. Record after a full successful dry run so the issue, PR, deployment, and alert resolution are all real artifacts.

  ## 60-90 second shot list

  1. 0-10s: show the failing endpoint returning HTTP 500.
  2. 10-25s: show the Azure alert fired for the todo endpoint 5xx rate.
  3. 25-40s: show the SRE Agent issue with summary, evidence/logs, suspected commit from `/version`, and proposed fix.
  4. 40-60s: show the Copilot Cloud Agent PR restoring `PRIORITY_RANK[todo.priority.value]`.
  5. 60-75s: show the merged PR and the fixed deployment's `/version` build SHA.
  6. 75-90s: show `/todos?sort=priority` returning HTTP 200 and the alert resolved.

  ## Narration script

  "The app is live, the priority sort endpoint is failing, Azure Monitor fires, SRE Agent investigates telemetry and the running build SHA from `/version`, it opens a GitHub issue, Copilot Cloud Agent turns the diagnosis into a PR, a human merges, CD redeploys, and the alert clears. The full loop takes 20-45 minutes, so this video is the compressed version."

  ## Storage note

  Store the final video with the slide deck or workshop media share. Do not commit large video files to this repo unless the facilitator explicitly chooses to version media assets here.
  ```

- [ ] **Step 2: Check teaser duration and timing text**

  Run:

  ```bash
  grep -F "60-90 second" labs/03-sre/teaser-recording.md
  grep -F "20-45 minutes" labs/03-sre/teaser-recording.md
  grep -F "PRIORITY_RANK[todo.priority.value]" labs/03-sre/teaser-recording.md
  ```

  Expected: each command prints at least one matching line.

- [ ] **Step 3: Commit the teaser guide**

  Run:

  ```bash
  git add labs/03-sre/teaser-recording.md && git commit -m "docs: add SRE teaser recording guide"
  ```

  Expected: a commit containing only `labs/03-sre/teaser-recording.md`.


---

## Phase 7: Facilitator Materials, Prerequisites & Validation

**Depends on:** all prior phases (authored last; independent to write)

### Task 7.1: Finalize the top-level workshop README

**Files:**
- Modify: `README.md`
- Test: doc acceptance checks in Step 6

- [ ] **Step 1: Replace `README.md` with the final one-page overview**

Create a concise top-level README at `README.md` with these required sections in this order:

```markdown
# SDLC Workshop: Copilot Across the SDLC

## Through-line

## Three stations

## Buffet promise

## Start here

## What you will leave with
```

Keep the file to one page of Markdown: no more than 120 lines, no troubleshooting detail, and no duplicated setup steps that belong in `prerequisites.md`.

- [ ] **Step 2: Write the Through-line section**

In `README.md`, under `## Through-line`, include this exact sentence as a standalone blockquote:

```markdown
> Copilot is shifting from autocomplete -> agent across the SDLC.
```

Follow it with one short paragraph: this repo is the reference implementation for a three-hour workshop that connects planning, implementation, and operations through one FastAPI + React to-do app.

- [ ] **Step 3: Write the Three stations section**

In `README.md`, under `## Three stations`, include exactly these three bullets:

```markdown
- **Plan** — choose Plan Agent, OpenSpec, or SpecKit to specify the same priority-field feature.
- **Implement** — use a pre-built Squad with eight roles, model-per-task choices, five skills, and a live memory walkthrough.
- **Operate** — deploy to Azure, inject a priority-handler regression, and watch the SRE Agent -> GitHub Issue -> Copilot coding agent -> PR -> redeploy loop clear the alert.
```

- [ ] **Step 4: Write the Buffet promise section**

In `README.md`, under `## Buffet promise`, include these content points:

```markdown
This workshop is a buffet, not a menu. You are not expected to finish every lab in the session. Pick the station that matches your curiosity, use the skip-ahead artifacts when you get stuck, and leave with a reference repo you can revisit async.
```

Also state that the intro teaser shows the full operate loop so participants understand the payoff even when the live alert loop takes 20-45 minutes.

- [ ] **Step 5: Write the Start here and outcome sections**

In `README.md`, under `## Start here`, include these exact links:

```markdown
1. Read the prerequisites: [`prerequisites.md`](prerequisites.md)
2. Start the Plan station: [`labs/01-plan/README.md`](labs/01-plan/README.md)
3. Start the Implement station: [`labs/02-implement/README.md`](labs/02-implement/README.md)
4. Start the Operate station: [`labs/03-sre/README.md`](labs/03-sre/README.md)
```

Under `## What you will leave with`, include these bullets:

```markdown
- A working spec for the priority-field feature.
- A working implementation path using a multi-role Squad.
- A deployable Azure reference app with observability and an incident loop.
- A mental model for choosing where agents help across Plan, Implement, and Operate.
```

- [ ] **Step 6: Run the README acceptance checks**

Run from the repo root:

```bash
grep -F "# SDLC Workshop: Copilot Across the SDLC" README.md
grep -F "## Through-line" README.md
grep -F "Copilot is shifting from autocomplete -> agent across the SDLC." README.md
grep -F "## Three stations" README.md
grep -F "## Buffet promise" README.md
grep -F "labs/01-plan/README.md" README.md
grep -F "labs/02-implement/README.md" README.md
grep -F "labs/03-sre/README.md" README.md
test "$(wc -l < README.md)" -le 120
```

Expected: each `grep` prints one matching line, and the `test` command exits 0.

- [ ] **Step 7: Commit the README**

```bash
git add README.md && git commit -m "docs: finalize workshop readme"
```

Expected: one commit created for the final top-level README.

### Task 7.2: Create exact workshop prerequisites and setup guide

**Files:**
- Create: `prerequisites.md`
- Test: doc acceptance checks in Step 7

- [ ] **Step 1: Create the prerequisites outline**

Create `prerequisites.md` with these required sections in this order:

```markdown
# Prerequisites

## Tested setup

## Accounts and licenses

## Azure subscription permissions checklist

## GitHub Copilot and coding agent

## Required tools and versions

## Per-participant cost estimate

## Day-before preflight

## Workshop-day setup

## Security and cleanup expectations
```

- [ ] **Step 2: Add the tested setup and account requirements**

Under `## Tested setup`, include this exact line:

```markdown
Tested on: 2026-06-07
```

Under `## Accounts and licenses`, include these bullets:

```markdown
- Azure subscription where the participant can create or use a dedicated resource group for the workshop.
- GitHub account with access to the workshop repository.
- GitHub Copilot license that includes Copilot Chat and Copilot coding agent for the target repository.
- Permission to run GitHub Actions in the repository.
- Permission to create GitHub issues and review/merge pull requests in the repository used for the operate lab.
```

- [ ] **Step 3: Add the Azure subscription permissions checklist**

Under `## Azure subscription permissions checklist`, include a checklist with exactly these items:

```markdown
- [ ] I can select the target subscription with `az account set`.
- [ ] I can create or use a dedicated resource group for the workshop.
- [ ] I have **Contributor** on the workshop resource group.
- [ ] I can register these resource providers in the subscription: `Microsoft.App`, `Microsoft.ContainerRegistry`, `Microsoft.Insights`, `Microsoft.OperationalInsights`, and `Microsoft.Web`.
- [ ] I can create role assignments on the workshop resource group, or an Owner/User Access Administrator will create the required assignments before the workshop.
- [ ] I can create a service principal or app registration for deployment automation, or an administrator will provide one before the workshop.
- [ ] The subscription has quota for Azure Container Apps, Azure Container Registry Basic, Static Web Apps, Log Analytics, Application Insights, and one metric alert.
```

Immediately after the checklist, add this sentence:

```markdown
If any permission is missing, fix it before the workshop; do not spend the first lab block waiting for subscription access.
```

- [ ] **Step 4: Add GitHub Copilot and coding agent setup**

Under `## GitHub Copilot and coding agent`, include these content points:

```markdown
- Confirm Copilot Chat works in the editor or CLI surface you will use for the Plan station.
- Enable Copilot coding agent for the workshop repository before the Operate station.
- Confirm repository Issues are enabled; the SRE Agent uses an issue to hand off its diagnosis.
- Confirm repository Actions are enabled; the fix PR must trigger CI/CD and redeploy the backend.
- Grant the SRE Agent least-privilege GitHub access: `contents:read`, `issues:write`, and pull-request read access for the workshop repository.
```

- [ ] **Step 5: Add required tool versions**

Under `## Required tools and versions`, include this exact table:

```markdown
| Tool | Required version | Check command |
|---|---:|---|
| Git | 2.43.0 or newer | `git --version` |
| GitHub CLI | 2.73.0 or newer | `gh --version` |
| Azure CLI | 2.72.0 or newer | `az version` |
| Azure Bicep CLI | 0.35.1 or newer | `az bicep version` |
| Docker Engine | 27.5.1 or newer | `docker --version` |
| Node.js | 22.16.0 LTS or newer 22.x | `node --version` |
| npm | 10.9.2 or newer | `npm --version` |
| Python | 3.12.x | `python3.12 --version` |
| uv | 0.7.12 or newer | `uv --version` |
| Azure Static Web Apps CLI | 2.0.5 or newer | `npx swa --version` |
| Squad CLI | version accepted by `squad doctor` on 2026-06-07 | `squad doctor` |
| Copilot CLI or VS Code Copilot Chat | Plan Agent available on 2026-06-07 | open `/plan` in the chosen surface |
```

Add this sentence after the table:

```markdown
Newer patch versions are fine when `scripts/preflight.sh` passes; if a major version changes a command or UI label, update the lab handout before teaching.
```

- [ ] **Step 6: Add cost estimate, preflight, setup, and cleanup expectations**

Under `## Per-participant cost estimate`, include this exact table:

```markdown
| Resource or service | Workshop assumption | Estimated cost per participant |
|---|---|---:|
| Azure Container Registry Basic | 1 registry for up to 24 hours | USD 0.20 |
| Azure Container Apps consumption | 1 small backend app, workshop traffic, scale-to-zero capable | USD 0.50 |
| Azure Static Web Apps | Free tier for static frontend | USD 0.00 |
| Log Analytics + Application Insights | Less than 1 GB ingestion and short retention | USD 2.75 |
| Azure Monitor metric alert | 1 alert rule for up to 24 hours | USD 0.05 |
| SRE Agent and Copilot coding agent | Covered by participant/org entitlements, not Azure metering | USD 0.00 |
| Buffer for regional price variance and delayed teardown | Destroy within 24 hours | USD 1.50 |
| **Recommended per-participant Azure budget** | Use a dedicated resource group and tear down promptly | **USD 5.00** |
```

Under `## Day-before preflight`, include this exact callout:

```markdown
Run `scripts/preflight.sh` **THE DAY BEFORE** the workshop, not during the first lab block.
```

Then include:

```bash
chmod +x scripts/preflight.sh
./scripts/preflight.sh
```

Expected result to document:

```markdown
Expected: Azure login, resource-provider registration, GitHub auth, Copilot coding agent enablement, required tools, and `squad doctor` all pass.
```

Under `## Workshop-day setup`, include:

```markdown
1. Pull the latest workshop repo.
2. Re-run `./scripts/preflight.sh` if you changed machines, subscriptions, or GitHub orgs.
3. Open `README.md` and choose a station.
```

Under `## Security and cleanup expectations`, include:

```markdown
- Use a dedicated resource group per participant or team.
- Do not commit secrets, PATs, service-principal secrets, or `.env` files.
- Run `make destroy` after the Operate lab or at the end of the workshop.
- Facilitators run the teardown guide in `facilitator/teardown.md` after the room clears.
```

- [ ] **Step 7: Run the prerequisites acceptance checks**

Run from the repo root:

```bash
grep -F "# Prerequisites" prerequisites.md
grep -F "Tested on: 2026-06-07" prerequisites.md
grep -F "## Azure subscription permissions checklist" prerequisites.md
grep -F "Microsoft.App" prerequisites.md
grep -F "role assignments" prerequisites.md
grep -F "GitHub Copilot and coding agent" prerequisites.md
grep -F "## Required tools and versions" prerequisites.md
grep -F "USD 5.00" prerequisites.md
grep -F "scripts/preflight.sh" prerequisites.md
grep -F "THE DAY BEFORE" prerequisites.md
```

Expected: each `grep` prints one or more matching lines.

- [ ] **Step 8: Commit the prerequisites guide**

```bash
git add prerequisites.md && git commit -m "docs: add workshop prerequisites"
```

Expected: one commit created for the prerequisites guide.

### Task 7.3: Create facilitator notes with run-of-show, objectives, demos, FAQs, stuck-participant handling, and recap prompts

**Files:**
- Create: `facilitator/notes.md`
- Test: doc acceptance checks in Step 7

- [ ] **Step 1: Create the facilitator notes outline**

Create `facilitator/notes.md` with these required sections in this order:

```markdown
# Facilitator Notes

## Run of show

## Learning objectives

## Live demos

## Facilitator and TA staffing

## Common questions

## Handling stuck participants

## Recap prompts

## Where to go further
```

- [ ] **Step 2: Add the run-of-show timing**

Under `## Run of show`, include this exact table:

```markdown
| Block | Time | Facilitator intent |
|---|---:|---|
| Intro: Copilot Across the SDLC | ~25 min | Establish the through-line, show the live or pre-recorded teaser, explain the buffet format, and point everyone at prerequisites/labs. |
| Execution: self-paced Plan / Implement / Operate stations | ~2 hours | Let participants choose their path; facilitators and TAs unblock, redirect, and suggest skip-ahead checkpoints. |
| Recap | ~15 min | Run group reflection, compare choices across stations, and point to follow-up paths. |
```

Add this sentence after the table:

```markdown
The schedule totals about 2h 40m; keep the remaining time as Q&A, environment recovery, and deeper exploration buffer.
```

- [ ] **Step 3: Add learning objectives copied from the spec**

Under `## Learning objectives`, add these exact subsections and text:

```markdown
### Plan

By the end you can (a) describe the three spec approaches and the trade-offs between them, (b) produce a usable spec for a small feature, and (c) pick a planning approach that fits your team's constraints.

### Implement

By the end you can (a) configure and operate a multi-role Squad, (b) apply per-task model selection against a cost/capability budget, (c) use Squad skills to automate recurring SDLC chores, and (d) see cross-session memory influence new work.

### Operate

By the end you can (a) deploy a containerized app to Azure (ACA + SWA), (b) onboard an SRE Agent with least-privilege scopes, and (c) observe a closed agent-to-agent incident loop: SRE Agent -> Issue -> Cloud Agent -> PR -> human review -> redeploy.
```

- [ ] **Step 4: Add live demo guidance**

Under `## Live demos`, include these bullets:

```markdown
- **Intro teaser (60-90 seconds):** show the alert firing, SRE Agent diagnosis, GitHub Issue, Copilot coding agent PR, merge, redeploy, and alert clearing. Use the pre-recorded version if the live loop is still waiting on alert evaluation or redeploy.
- **Plan station:** demo one short `/plan` prompt for the priority-field feature, then point to the Plan Agent, OpenSpec, and SpecKit lab handouts.
- **Implement station:** demo `squad doctor`, the model tiers in `squad/squad.yaml`, and the Squad standup skill before participants start self-paced work.
- **Operate station:** demo `make deploy`, `/version`, the Azure alert rule with auto-resolve, and the GitHub issue template the SRE Agent uses.
```

- [ ] **Step 5: Add staffing recommendation and common questions**

Under `## Facilitator and TA staffing`, include:

```markdown
Recommended staffing: 1 lead facilitator plus 1 TA for every 8 participants. Add a second TA at 16 participants and a third TA at 24 participants. Assign one TA to Azure/SRE issues and one TA to GitHub/Copilot issues when the room is large enough.
```

Under `## Common questions`, include this exact Q&A list:

```markdown
### Do I need to finish all three stations?

No. This is a buffet. Pick one station to go deep, then skim the others or use the skip-ahead artifacts.

### Can I use VS Code instead of Copilot CLI for planning?

Yes. The Plan station accepts either the Copilot CLI `/plan` flow or the Plan Agent in VS Code.

### Why is the app using an in-memory store?

The workshop focuses on agentic SDLC patterns, not data infrastructure. The priority-field "migration" is an in-code transform over seeded items.

### Why is the incident a 500 instead of a security scenario?

The operate loop is about diagnosis and handoff. Security tooling such as GHAS and MDASH is mentioned in the recap as a follow-up path, not as an in-room incident.

### What if the alert or Cloud Agent PR takes too long?

Use the pre-recorded teaser, show the prepared issue/PR artifacts, and move participants to recap or another station while the live loop finishes.

### What if a participant lacks Azure permissions?

Keep them in the Plan or Implement station, pair them with a teammate who has an Azure resource group, or use the facilitator demo environment for the Operate walkthrough.
```

- [ ] **Step 6: Add stuck-participant handling, recap prompts, and follow-up pointers**

Under `## Handling stuck participants`, include:

```markdown
Use skip-ahead checkpoints aggressively. A stuck participant should spend no more than 10 minutes blocked before a facilitator redirects them.

| Station | Skip-ahead checkpoint | Facilitator move |
|---|---|---|
| Plan | `specs/plan-agent.md`, `specs/openspec/`, or `specs/speckit/` | Tell the participant to adopt one reference spec and compare it to their draft later. |
| Implement | `checkpoint/02-priority-complete` | Move the participant to reading the final implementation, running tests, or trying a Squad skill. |
| Operate | `checkpoint/03-operate-ready` plus the facilitator demo environment | Move the participant to SRE onboarding, issue review, or the pre-recorded loop rather than debugging deployment from scratch. |
```

Under `## Recap prompts`, copy these group reflection prompts from the spec:

```markdown
- What surprised you?
- Which Plan approach clicked for your team's style?
- Which Squad skill would you add to your day-to-day first?
- What concerns or limits did you hit?
```

Under `## Where to go further`, include:

```markdown
- **Plan:** build a custom Plan skill, contribute to OpenSpec, or explore SpecKit constitution patterns.
- **Implement:** build a team skill library, experiment with role specialization, vary model assignments by cost target, and evaluate GHAS or MDASH for security workflows.
- **Operate:** extend the SRE -> Cloud loop to other Azure services, add Teams or Slack routing, review agent scopes, and pair the loop with chaos-engineering exercises.
```

- [ ] **Step 7: Run the facilitator notes acceptance checks**

Run from the repo root:

```bash
grep -F "# Facilitator Notes" facilitator/notes.md
grep -F "## Run of show" facilitator/notes.md
grep -F "~25 min" facilitator/notes.md
grep -F "~2 hours" facilitator/notes.md
grep -F "~15 min" facilitator/notes.md
grep -F "describe the three spec approaches" facilitator/notes.md
grep -F "configure and operate a multi-role Squad" facilitator/notes.md
grep -F "deploy a containerized app to Azure" facilitator/notes.md
grep -F "1 lead facilitator plus 1 TA for every 8 participants" facilitator/notes.md
grep -F "## Recap prompts" facilitator/notes.md
grep -F "What surprised you?" facilitator/notes.md
grep -F "checkpoint/02-priority-complete" facilitator/notes.md
grep -F "checkpoint/03-operate-ready" facilitator/notes.md
```

Expected: each `grep` prints one or more matching lines.

- [ ] **Step 8: Commit the facilitator notes**

```bash
git add facilitator/notes.md && git commit -m "docs: add facilitator notes"
```

Expected: one commit created for facilitator notes.

### Task 7.4: Create facilitator teardown guide

**Files:**
- Create: `facilitator/teardown.md`
- Test: doc acceptance checks in Step 5

- [ ] **Step 1: Create the teardown outline**

Create `facilitator/teardown.md` with these required sections in this order:

```markdown
# Post-Workshop Teardown

## Run make destroy

## Run the tag-based sweeper

## Verify no orphaned resources remain

## Log Analytics soft-delete and name collisions

## Completion record
```

- [ ] **Step 2: Document the primary destroy flow**

Under `## Run make destroy`, include:

````markdown
Run this once per participant or team resource group as soon as the Operate station is complete:

```bash
make destroy
```

Expected result: Container Apps, ACR, Static Web Apps, Application Insights, Log Analytics workspace, alert rules, role assignments created by the workshop, and supporting deployment resources are removed from the workshop resource group.
````

Also include this warning:

```markdown
Do not delete shared corporate resource groups. The workshop should run in dedicated resource groups tagged for this event.
```

- [ ] **Step 3: Document the tag-based sweeper**

Under `## Run the tag-based sweeper`, include:

````markdown
After `make destroy`, run the tag-based sweeper to catch resources that were created outside the main deployment or left behind by failed runs:

```bash
RESOURCE_GROUP=rg-sdlc-workshop ./scripts/destroy.sh
```

`scripts/destroy.sh` deletes the resource group and then lists and deletes any remaining resources tagged `workshop=sdlc` (the sweep is built into the script — no extra flags). Expected result: every remaining Azure resource tagged `workshop=sdlc` in the subscription is listed and deleted.
````

Add this checklist:

```markdown
- [ ] Confirm the selected subscription is the workshop subscription.
- [ ] Confirm the sweeper is filtering on the `workshop=sdlc` tag.
- [ ] Save the sweeper output with the workshop completion record.
```

- [ ] **Step 4: Document orphan verification and Azure cleanup gotchas**

Under `## Verify no orphaned resources remain`, include these commands and expectations:

````markdown
```bash
az resource list --tag workshop=sdlc --query "[].{name:name,type:type,group:resourceGroup}" -o table
```

Expected result: no rows.

```bash
az group list --tag workshop=sdlc --query "[].{name:name,location:location}" -o table
```

Expected result: no rows for workshop-only resource groups.
````

Under `## Log Analytics soft-delete and name collisions`, include:

```markdown
Log Analytics workspaces can remain soft-deleted after teardown. A later dry run may fail with a name collision even when `az resource list` shows no active workspace. When that happens, use a new unique suffix for the next workshop run or purge the deleted workspace only if your organization's Azure policy permits purge.
```

Under `## Completion record`, include this checklist:

```markdown
- [ ] `make destroy` completed for each participant or team environment.
- [ ] Tag-based sweeper completed for `workshop=sdlc`.
- [ ] `az resource list --tag workshop=sdlc` returned no rows.
- [ ] Any Log Analytics soft-delete name collision was recorded for the next facilitator.
- [ ] Final cost check completed in Azure Cost Management for the workshop subscription.
```

- [ ] **Step 5: Run the teardown acceptance checks**

Run from the repo root:

```bash
grep -F "# Post-Workshop Teardown" facilitator/teardown.md
grep -F "## Run make destroy" facilitator/teardown.md
grep -F "make destroy" facilitator/teardown.md
grep -F "## Run the tag-based sweeper" facilitator/teardown.md
grep -F "workshop=sdlc" facilitator/teardown.md
grep -F "## Verify no orphaned resources remain" facilitator/teardown.md
grep -F "az resource list --tag workshop=sdlc" facilitator/teardown.md
grep -F "Log Analytics workspaces can remain soft-deleted" facilitator/teardown.md
grep -F "name collision" facilitator/teardown.md
```

Expected: each `grep` prints one or more matching lines.

- [ ] **Step 6: Commit the teardown guide**

```bash
git add facilitator/teardown.md && git commit -m "docs: add facilitator teardown guide"
```

Expected: one commit created for the teardown guide.

### Task 7.5: Add the pre-workshop validation dry-run checklist

**Files:**
- Modify: `facilitator/notes.md`
- Test: doc acceptance checks in Step 5

- [ ] **Step 1: Add the validation section heading and stamp**

Append this section to `facilitator/notes.md` after `## Where to go further`:

```markdown
## Pre-Workshop End-to-End Dry-Run Checklist

Tested on: 2026-06-07

Purpose: before teaching, the facilitator must prove the full SRE -> Issue -> Cloud Agent -> PR -> redeploy -> alert-clears loop still works against the current Azure SRE Agent, GitHub Issues, GitHub Actions, and Copilot coding agent surfaces.
```

- [ ] **Step 2: Add the current-product-surface validation table**

Under `## Pre-Workshop End-to-End Dry-Run Checklist`, add this table:

```markdown
| Step | Dry-run check | Pass | Fail | Evidence to capture |
|---:|---|:---:|:---:|---|
| 1 | Open the current Plan Agent, Azure SRE Agent, GitHub Issues, GitHub Actions, and Copilot coding agent surfaces; confirm labels and button names still match the lab docs. | [ ] | [ ] | Screenshot of each changed surface or note "no UI drift". |
| 2 | Run `./scripts/preflight.sh` in a fresh shell for the facilitator machine and selected subscription. | [ ] | [ ] | Preflight output showing Azure, GitHub, tools, Copilot coding agent, and `squad doctor` pass. |
| 3 | Deploy the clean app with `make deploy`. | [ ] | [ ] | Backend URL, frontend URL, resource group name, and deployment commit SHA. |
| 4 | Call `/health` and `/version` on the deployed backend. | [ ] | [ ] | `/health` returns `{"status":"ok"}` and `/version` reports the deployed commit SHA. |
| 5 | Confirm the Azure metric alert exists, targets the deployed backend, monitors 5xx behavior for the todos endpoint, and has auto-resolve enabled. | [ ] | [ ] | Alert rule name and Azure portal screenshot. |
| 6 | Onboard the SRE Agent with least-privilege Azure and GitHub scopes. | [ ] | [ ] | Role assignment names plus GitHub permission summary: `contents:read`, `issues:write`, pull-request read. |
| 7 | Inject the known broken priority handler using the provided `broken-priority-handler` branch or incident patch, then redeploy. | [ ] | [ ] | Redeploy run URL and commit SHA for the broken build. |
| 8 | Verify `GET /todos?sort=priority` returns HTTP 500 while `/version` still returns the broken build SHA. | [ ] | [ ] | HTTP status output and version response. |
| 9 | Wait for the alert evaluation window and confirm the alert fires. | [ ] | [ ] | Fired alert timestamp; expected wall-clock range is 20-45 minutes. |
| 10 | Confirm the SRE Agent investigates logs and correlates the incident to the running build/version. | [ ] | [ ] | SRE Agent diagnosis with Log Analytics or Application Insights evidence and build SHA. |
| 11 | Confirm the SRE Agent opens a GitHub Issue using the workshop SRE incident template. | [ ] | [ ] | Issue URL showing diagnosis, suspected endpoint, build SHA, and remediation request. |
| 12 | Assign or hand off the issue to Copilot coding agent and confirm it opens a PR. | [ ] | [ ] | PR URL, branch name, and linked issue. |
| 13 | Confirm the PR fixes priority sorting without removing the priority feature and that CI passes. | [ ] | [ ] | Test run URL plus diff summary. |
| 14 | Human-review and merge the PR. | [ ] | [ ] | Merge commit SHA. |
| 15 | Confirm CD redeploys the fixed backend and `/version` reports the merge commit SHA. | [ ] | [ ] | CD run URL and `/version` response. |
| 16 | Confirm `GET /todos?sort=priority` returns HTTP 200 and orders high before medium before low. | [ ] | [ ] | HTTP response sample with sorted priorities. |
| 17 | Confirm the Azure alert auto-resolves after the fixed deployment. | [ ] | [ ] | Resolved alert timestamp. |
| 18 | Run `make destroy`, run the tag-based sweeper, and verify no resources tagged `workshop=sdlc` remain. | [ ] | [ ] | Teardown command output and empty `az resource list` result. |
```

- [ ] **Step 3: Add pass/fail handling rules**

Immediately after the dry-run table, add:

```markdown
Dry-run pass criteria:

- All 18 rows have Pass checked.
- Any UI drift found in row 1 has been reflected in the affected lab handout before the workshop.
- The issue, PR, redeploy, and alert-clear timestamps are recorded so the facilitator can explain loop latency accurately.

Dry-run fail criteria:

- Any row has Fail checked on workshop morning.
- The SRE Agent cannot open the issue.
- Copilot coding agent cannot open a PR.
- The fixed PR cannot redeploy.
- The alert does not auto-resolve after the fixed deployment.

If the dry run fails, teach the Operate station as a guided walkthrough using the pre-recorded teaser and the captured issue/PR artifacts, then keep participants in Plan and Implement for hands-on work.
```

- [ ] **Step 4: Add validation facilitator notes**

Add these facilitator notes at the end of the validation section:

```markdown
Run the dry run before publishing final workshop instructions and again after any product UI, permission, or model availability change. Update the `Tested on:` stamp every time the full checklist passes. Do not claim the SRE -> Cloud Agent loop is live-ready unless the dry run passed against the current product surfaces.
```

- [ ] **Step 5: Run the validation acceptance checks**

Run from the repo root:

```bash
grep -F "## Pre-Workshop End-to-End Dry-Run Checklist" facilitator/notes.md
grep -F "Tested on: 2026-06-07" facilitator/notes.md
grep -F "SRE -> Issue -> Cloud Agent -> PR -> redeploy -> alert-clears" facilitator/notes.md
grep -F "current Plan Agent, Azure SRE Agent, GitHub Issues, GitHub Actions, and Copilot coding agent surfaces" facilitator/notes.md
grep -F "GET /todos?sort=priority" facilitator/notes.md
grep -F "expected wall-clock range is 20-45 minutes" facilitator/notes.md
grep -F "All 18 rows have Pass checked" facilitator/notes.md
grep -F "Do not claim the SRE -> Cloud Agent loop is live-ready" facilitator/notes.md
```

Expected: each `grep` prints one or more matching lines.

- [ ] **Step 6: Commit the validation checklist**

```bash
git add facilitator/notes.md && git commit -m "docs: add facilitator dry-run validation checklist"
```

Expected: one commit created for the pre-workshop validation checklist.


---

