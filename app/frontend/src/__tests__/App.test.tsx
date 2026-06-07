import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, test, vi } from 'vitest';
import { App } from '../App';
import { createTodo, deleteTodo, getTodos, getVersion, updateTodo } from '../api';

vi.mock('../api', () => ({
  getTodos: vi.fn(),
  getVersion: vi.fn(),
  createTodo: vi.fn(),
  updateTodo: vi.fn(),
  deleteTodo: vi.fn(),
}));

const mockedGetTodos = vi.mocked(getTodos);
const mockedGetVersion = vi.mocked(getVersion);
const mockedCreateTodo = vi.mocked(createTodo);
const mockedUpdateTodo = vi.mocked(updateTodo);
const mockedDeleteTodo = vi.mocked(deleteTodo);

const rejections: unknown[] = [];
function trackRejection(event: PromiseRejectionEvent) {
  rejections.push(event.reason);
}

beforeEach(() => {
  rejections.length = 0;
  window.addEventListener('unhandledrejection', trackRejection);
  mockedGetTodos.mockResolvedValue([]);
  mockedGetVersion.mockResolvedValue({ version: 'dev', commit: 'dev' });
  mockedUpdateTodo.mockResolvedValue({
    id: 'x',
    title: 'x',
    completed: true,
    priority: 'medium',
    created_at: '2026-06-07T09:00:00.000Z',
  });
  mockedDeleteTodo.mockResolvedValue(undefined);
});

afterEach(() => {
  window.removeEventListener('unhandledrejection', trackRejection);
  vi.clearAllMocks();
});

describe('App', () => {
  test('surfaces an error and keeps input when creating a todo fails', async () => {
    mockedCreateTodo.mockRejectedValue(new Error('backend down'));
    render(<App />);

    await waitFor(() => {
      expect(screen.getByText('No todos yet.')).toBeTruthy();
    });

    const titleInput = screen.getByLabelText('Todo title') as HTMLInputElement;
    fireEvent.change(titleInput, { target: { value: 'Retry me' } });
    fireEvent.click(screen.getByRole('button', { name: /add todo/i }));

    await waitFor(() => {
      expect(
        screen.getByText('Could not create the todo. Try again after the backend is available.'),
      ).toBeTruthy();
    });

    expect(titleInput.value).toBe('Retry me');

    await new Promise((resolve) => setTimeout(resolve, 0));
    expect(rejections).toEqual([]);
  });
});
