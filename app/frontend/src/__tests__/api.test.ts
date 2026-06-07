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
