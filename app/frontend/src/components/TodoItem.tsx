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
