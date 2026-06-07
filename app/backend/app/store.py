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
