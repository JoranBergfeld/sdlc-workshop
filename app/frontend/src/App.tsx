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
