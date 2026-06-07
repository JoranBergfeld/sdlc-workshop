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
