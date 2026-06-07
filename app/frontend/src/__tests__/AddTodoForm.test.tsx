import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { describe, expect, test, vi } from 'vitest';
import { AddTodoForm } from '../components/AddTodoForm';

describe('AddTodoForm', () => {
  test('submitting calls createTodo with title and priority and clears on success', async () => {
    const createTodo = vi.fn().mockResolvedValue(true);
    render(<AddTodoForm onCreate={createTodo} />);

    const titleInput = screen.getByLabelText('Todo title') as HTMLInputElement;
    fireEvent.change(titleInput, {
      target: { value: 'Ship the workshop app' },
    });
    fireEvent.change(screen.getByLabelText('Priority'), {
      target: { value: 'high' },
    });
    fireEvent.click(screen.getByRole('button', { name: /add todo/i }));

    await waitFor(() => {
      expect(createTodo).toHaveBeenCalledWith('Ship the workshop app', 'high');
    });
    await waitFor(() => {
      expect(titleInput.value).toBe('');
    });
  });

  test('keeps the typed title when creation fails', async () => {
    const createTodo = vi.fn().mockResolvedValue(false);
    render(<AddTodoForm onCreate={createTodo} />);

    const titleInput = screen.getByLabelText('Todo title') as HTMLInputElement;
    fireEvent.change(titleInput, {
      target: { value: 'Retry me' },
    });
    fireEvent.click(screen.getByRole('button', { name: /add todo/i }));

    await waitFor(() => {
      expect(createTodo).toHaveBeenCalledWith('Retry me', 'medium');
    });
    expect(titleInput.value).toBe('Retry me');
  });
});
