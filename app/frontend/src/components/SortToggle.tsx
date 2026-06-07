import type { SortMode } from './TodoList';

interface SortToggleProps {
  value: SortMode;
  onChange: (sortMode: SortMode) => void;
}

export function SortToggle({ value, onChange }: SortToggleProps) {
  const buttonClass = (sortMode: SortMode) =>
    sortMode === value
      ? 'rounded-lg bg-blue-700 px-3 py-2 text-sm font-semibold text-white shadow-sm'
      : 'rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm font-semibold text-slate-700 hover:bg-slate-50';

  return (
    <div className="flex items-center gap-2" aria-label="Todo sort order">
      <span className="text-sm font-medium text-slate-700">Sort</span>
      <button type="button" className={buttonClass('created')} onClick={() => onChange('created')}>
        Created
      </button>
      <button type="button" className={buttonClass('priority')} onClick={() => onChange('priority')}>
        Priority
      </button>
    </div>
  );
}
