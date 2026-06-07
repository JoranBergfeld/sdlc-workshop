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
