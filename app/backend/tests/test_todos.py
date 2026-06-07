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
