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
