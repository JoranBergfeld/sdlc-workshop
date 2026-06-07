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
