import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { describe, expect, test, vi } from 'vitest';
import { AddTodoForm } from '../components/AddTodoForm';

describe('AddTodoForm', () => {
  test('submitting calls createTodo with title and priority', async () => {
    const createTodo = vi.fn().mockResolvedValue(undefined);
    render(<AddTodoForm onCreate={createTodo} />);

    fireEvent.change(screen.getByLabelText('Todo title'), {
      target: { value: 'Ship the workshop app' },
    });
    fireEvent.change(screen.getByLabelText('Priority'), {
      target: { value: 'high' },
    });
    fireEvent.click(screen.getByRole('button', { name: /add todo/i }));

    await waitFor(() => {
      expect(createTodo).toHaveBeenCalledWith('Ship the workshop app', 'high');
    });
  });
});
