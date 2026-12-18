import { useState, type FormEvent, type ReactNode } from 'react';
import { X } from 'lucide-react';

import type {
  Account,
  Category,
  RecurrenceUnit,
  RecurringTransactionForm,
  RecurringTransactionSchedule,
  RecordTransactionForm,
} from '../../types';

const inputClass =
  'w-full rounded-lg border border-slate-200 bg-white px-3 py-2.5 text-sm text-slate-700 outline-none transition focus:border-slate-400 focus:ring-2 focus:ring-slate-100';
const labelClass = 'mb-2 block text-sm font-medium text-slate-700';
const units: { value: RecurrenceUnit; label: string }[] = [
  { value: 'day', label: 'day(s)' },
  { value: 'week', label: 'week(s)' },
  { value: 'month', label: 'month(s)' },
  { value: 'year', label: 'year(s)' },
];

function ModalFrame({
  title,
  description,
  onClose,
  children,
  saving,
}: {
  title: string;
  description: string;
  onClose: () => void;
  children: ReactNode;
  saving: boolean;
}) {
  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/40 px-4 py-6"
      onMouseDown={(event) => {
        if (event.target === event.currentTarget && !saving) onClose();
      }}
    >
      <div className="max-h-[90vh] w-full max-w-2xl overflow-y-auto rounded-xl bg-white shadow-xl">
        <div className="flex items-start justify-between border-b border-slate-100 px-6 py-5">
          <div>
            <h2 className="text-lg font-semibold text-slate-900">{title}</h2>
            <p className="mt-1 text-sm text-slate-500">{description}</p>
          </div>
          <button
            type="button"
            onClick={onClose}
            disabled={saving}
            aria-label="Close"
            className="rounded-lg p-2 text-slate-400 transition hover:bg-slate-100 hover:text-slate-700 disabled:opacity-50"
          >
            <X size={19} />
          </button>
        </div>
        {children}
      </div>
    </div>
  );
}

export function RecurringTransactionFormModal({
  initialValue,
  accounts,
  categories,
  onClose,
  onSave,
}: {
  initialValue: RecurringTransactionForm;
  accounts: Account[];
  categories: Category[];
  onClose: () => void;
  onSave: (form: RecurringTransactionForm) => Promise<void>;
}) {
  const [form, setForm] = useState(initialValue);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState('');
  const setField = <K extends keyof RecurringTransactionForm>(
    key: K,
    value: RecurringTransactionForm[K],
  ) => setForm((previous) => ({ ...previous, [key]: value }));

  const handleSubmit = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    setSaving(true);
    setError('');
    try {
      await onSave(form);
    } catch (err) {
      setError(
        err instanceof Error ? err.message : 'Unable to save this schedule.',
      );
      setSaving(false);
    }
  };

  return (
    <ModalFrame
      title={
        initialValue.reason
          ? 'Edit recurring transaction'
          : 'Add recurring transaction'
      }
      description="Set the transaction details and how often it is due."
      onClose={onClose}
      saving={saving}
    >
      <form
        onSubmit={handleSubmit}
        className="space-y-5 px-6 py-6"
        aria-label="Recurring transaction form"
      >
        <label className="block">
          <span className={labelClass}>Reason</span>
          <input
            className={inputClass}
            value={form.reason}
            onChange={(event) => setField('reason', event.target.value)}
            maxLength={255}
            required
            autoFocus
            placeholder="e.g. Salary or Internet"
          />
        </label>

        <div className="grid gap-4 sm:grid-cols-2">
          <label>
            <span className={labelClass}>Transaction type</span>
            <select
              className={inputClass}
              value={form.type}
              onChange={(event) =>
                setField('type', event.target.value as 'sent' | 'received')
              }
            >
              <option value="received">Received</option>
              <option value="sent">Outgoing payment</option>
            </select>
          </label>
          <label>
            <span className={labelClass}>Expected amount</span>
            <input
              className={inputClass}
              type="number"
              min="0.01"
              step="0.01"
              value={form.amount}
              onChange={(event) => setField('amount', event.target.value)}
              required
            />
          </label>
          <label>
            <span className={labelClass}>Account</span>
            <select
              className={inputClass}
              value={form.accountId}
              onChange={(event) => setField('accountId', event.target.value)}
              required
            >
              <option value="">Select account</option>
              {accounts.map((account) => (
                <option key={account.id} value={account.id}>
                  {account.name}
                </option>
              ))}
            </select>
          </label>
          <label>
            <span className={labelClass}>Category</span>
            <select
              className={inputClass}
              value={form.categoryId}
              onChange={(event) => setField('categoryId', event.target.value)}
            >
              <option value="">No category</option>
              {categories.map((category) => (
                <option key={category.id} value={category.id}>
                  {category.name}
                </option>
              ))}
            </select>
          </label>
          <label>
            <span className={labelClass}>Next due date</span>
            <input
              className={inputClass}
              type="date"
              value={form.nextDueDate}
              onChange={(event) => setField('nextDueDate', event.target.value)}
              required
            />
          </label>
          <div>
            <span className={labelClass}>Repeat every</span>
            <div className="grid grid-cols-[minmax(5rem,1fr)_2fr] gap-2">
              <input
                className={inputClass}
                type="number"
                min="1"
                max="999"
                step="1"
                value={form.intervalCount}
                onChange={(event) =>
                  setField('intervalCount', event.target.value)
                }
                required
              />
              <select
                className={inputClass}
                value={form.intervalUnit}
                onChange={(event) =>
                  setField(
                    'intervalUnit',
                    event.target.value as RecurrenceUnit,
                  )
                }
              >
                {units.map((unit) => (
                  <option key={unit.value} value={unit.value}>
                    {unit.label}
                  </option>
                ))}
              </select>
            </div>
          </div>
        </div>

        {error && (
          <p role="alert" className="text-sm text-red-600">
            {error}
          </p>
        )}

        <div className="flex justify-end gap-3 border-t border-slate-100 pt-4">
          <button
            type="button"
            onClick={onClose}
            disabled={saving}
            className="rounded-lg border border-slate-200 px-4 py-2.5 text-sm font-medium text-slate-700 hover:bg-slate-50"
          >
            Cancel
          </button>
          <button
            type="submit"
            disabled={saving || accounts.length === 0}
            className="rounded-lg bg-slate-900 px-4 py-2.5 text-sm font-medium text-white hover:bg-slate-700 disabled:opacity-50"
          >
            {saving ? 'Saving...' : 'Save schedule'}
          </button>
        </div>
      </form>
    </ModalFrame>
  );
}

export function RecordRecurringTransactionModal({
  recurringTransaction,
  onClose,
  onRecord,
}: {
  recurringTransaction: RecurringTransactionSchedule;
  onClose: () => void;
  onRecord: (form: RecordTransactionForm) => Promise<void>;
}) {
  const [form, setForm] = useState<RecordTransactionForm>({
    transactionDate: recurringTransaction.nextDueDate,
    amount: recurringTransaction.amount.toString(),
  });
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState('');
  const actionLabel =
    recurringTransaction.type === 'received' ? 'Received' : 'Paid';

  const handleSubmit = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    setSaving(true);
    setError('');
    try {
      await onRecord(form);
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : 'Unable to record this transaction.',
      );
      setSaving(false);
    }
  };

  return (
    <ModalFrame
      title={`Record ${actionLabel.toLowerCase()}`}
      description={`Confirm the date and actual amount for ${recurringTransaction.reason}. This creates a normal transaction and advances its schedule.`}
      onClose={onClose}
      saving={saving}
    >
      <form onSubmit={handleSubmit} className="space-y-5 px-6 py-6">
        <label className="block">
          <span className={labelClass}>Transaction date</span>
          <input
            className={inputClass}
            type="date"
            value={form.transactionDate}
            onChange={(event) =>
              setForm((previous) => ({
                ...previous,
                transactionDate: event.target.value,
              }))
            }
            required
          />
        </label>
        <label className="block">
          <span className={labelClass}>Actual amount</span>
          <input
            className={inputClass}
            type="number"
            min="0.01"
            step="0.01"
            value={form.amount}
            onChange={(event) =>
              setForm((previous) => ({
                ...previous,
                amount: event.target.value,
              }))
            }
            required
          />
        </label>
        {error && (
          <p role="alert" className="text-sm text-red-600">
            {error}
          </p>
        )}
        <div className="flex justify-end gap-3 border-t border-slate-100 pt-4">
          <button
            type="button"
            onClick={onClose}
            disabled={saving}
            className="rounded-lg border border-slate-200 px-4 py-2.5 text-sm font-medium text-slate-700 hover:bg-slate-50"
          >
            Cancel
          </button>
          <button
            type="submit"
            disabled={saving}
            className="rounded-lg bg-slate-900 px-4 py-2.5 text-sm font-medium text-white hover:bg-slate-700 disabled:opacity-50"
          >
            {saving ? 'Saving...' : `Confirm ${actionLabel}`}
          </button>
        </div>
      </form>
    </ModalFrame>
  );
}
