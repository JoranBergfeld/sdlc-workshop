import { render, screen, within } from '@testing-library/react';
import { describe, expect, test, vi } from 'vitest';
import { TodoList } from '../components/TodoList';
import type { Todo } from '../types';

const todos: Todo[] = [
  {
    id: 'low-1',
    title: 'Polish lab guide',
    completed: false,
    priority: 'low',
    created_at: '2026-06-07T09:00:00.000Z',
  },
  {
    id: 'high-1',
    title: 'Fix production incident',
    completed: false,
    priority: 'high',
    created_at: '2026-06-07T10:00:00.000Z',
  },
  {
    id: 'medium-1',
    title: 'Review squad config',
    completed: true,
    priority: 'medium',
    created_at: '2026-06-07T11:00:00.000Z',
  },
];

function renderTodoList(sortMode: 'created' | 'priority' = 'created') {
  render(
    <TodoList
      todos={todos}
      sortMode={sortMode}
      onToggleComplete={vi.fn()}
      onDelete={vi.fn()}
    />,
  );
}

describe('TodoList', () => {
  test('renders todo titles and priority badges', () => {
    renderTodoList();

    expect(screen.getByText('Polish lab guide')).toBeTruthy();
    expect(screen.getByText('Fix production incident')).toBeTruthy();
    expect(screen.getByText('Review squad config')).toBeTruthy();
    expect(screen.getByText('low')).toBeTruthy();
    expect(screen.getByText('high')).toBeTruthy();
    expect(screen.getByText('medium')).toBeTruthy();
  });

  test('shows high-priority items first when sorted by priority', () => {
    renderTodoList('priority');

    const items = screen.getAllByRole('listitem');

    expect(within(items[0]).getByText('Fix production incident')).toBeTruthy();
    expect(within(items[1]).getByText('Review squad config')).toBeTruthy();
    expect(within(items[2]).getByText('Polish lab guide')).toBeTruthy();
  });
});
