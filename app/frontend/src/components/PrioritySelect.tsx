import type { Priority } from '../types';

const priorities: Priority[] = ['low', 'medium', 'high'];

interface PrioritySelectProps {
  value: Priority;
  onChange: (priority: Priority) => void;
  id?: string;
  label?: string;
  disabled?: boolean;
}

export function PrioritySelect({
  value,
  onChange,
  id = 'priority',
  label = 'Priority',
  disabled = false,
}: PrioritySelectProps) {
  return (
    <label htmlFor={id} className="flex flex-col gap-1 text-sm font-medium text-slate-700">
      {label}
      <select
        id={id}
        value={value}
        disabled={disabled}
        onChange={(event) => onChange(event.target.value as Priority)}
        className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-slate-900 shadow-sm disabled:cursor-not-allowed disabled:bg-slate-100"
      >
        {priorities.map((priority) => (
          <option key={priority} value={priority}>
            {priority}
          </option>
        ))}
      </select>
    </label>
  );
}
