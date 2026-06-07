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
