import { useMemo, useState } from 'react';
import {
  ArrowDownLeft,
  ArrowUpRight,
  CalendarClock,
  Pencil,
  Plus,
  Trash2,
} from 'lucide-react';

import PageHeader, { PageHeaderAction } from '../components/PageHeader';
import {
  RecordRecurringTransactionModal,
  RecurringTransactionFormModal,
} from '../components/recurring/RecurringTransactionModals';
import { useRecurringTransactionsPage } from '../hooks/useRecurringTransactionsPage';
import type {
  RecurringTransactionSchedule,
  RecurringTransactionForm,
  RecordTransactionForm,
} from '../types';
import { formatCurrency } from '../utils/transactions';

const pageClass =
  'min-h-[calc(100vh-64px)] w-full px-4 py-5 pb-24 sm:px-6 lg:py-8 lg:pb-8';

const todayString = () => new Date().toLocaleDateString('en-CA');

const emptyForm = (): RecurringTransactionForm => ({
  reason: '',
  type: 'received',
  categoryId: '',
  accountId: '',
  amount: '',
  nextDueDate: todayString(),
  intervalCount: '1',
  intervalUnit: 'month',
});

function formatDueDate(date: string) {
  return new Date(`${date}T00:00:00`).toLocaleDateString('en-IN', {
    day: 'numeric',
    month: 'short',
    year: 'numeric',
  });
}

function formatInterval(
  count: number,
  unit: RecurringTransactionSchedule['intervalUnit'],
) {
  const unitLabel = {
    day: 'day',
    week: 'week',
    month: 'month',
    year: 'year',
  }[unit];
  return count === 1 ? `Every ${unitLabel}` : `Every ${count} ${unitLabel}s`;
}

function RecurringTransactions() {
  const {
    recurringTransactions,
    accounts,
    categories,
    loading,
    error,
    saveRecurringTransaction,
    deleteRecurringTransaction,
    recordRecurringTransaction,
  } = useRecurringTransactionsPage();
  const [editing, setEditing] = useState<{
    id?: string;
    form: RecurringTransactionForm;
  } | null>(null);
  const [recording, setRecording] =
    useState<RecurringTransactionSchedule | null>(null);
  const [pageActionError, setPageActionError] = useState('');

  const accountNames = useMemo(
    () => new Map(accounts.map((account) => [account.id, account.name])),
    [accounts],
  );
  const categoryNames = useMemo(
    () => new Map(categories.map((category) => [category.id, category.name])),
    [categories],
  );
  const today = todayString();

  const openNewSchedule = () => {
    setPageActionError('');
    setEditing({ form: emptyForm() });
  };

  const openEditSchedule = (item: RecurringTransactionSchedule) => {
    setPageActionError('');
    setEditing({
      id: item.id,
      form: {
        reason: item.reason,
        type: item.type,
        categoryId: item.categoryId ?? '',
        accountId: item.accountId,
        amount: item.amount.toString(),
        nextDueDate: item.nextDueDate,
        intervalCount: item.intervalCount.toString(),
        intervalUnit: item.intervalUnit,
      },
    });
  };

  const saveSchedule = async (form: RecurringTransactionForm) => {
    const parsedAmount = Number(form.amount);
    const parsedInterval = Number(form.intervalCount);
    if (!Number.isFinite(parsedAmount) || parsedAmount <= 0) {
      throw new Error('Enter an amount greater than zero.');
    }
    if (!Number.isInteger(parsedInterval) || parsedInterval < 1) {
      throw new Error(
        'The recurrence interval must be a positive whole number.',
      );
    }

    await saveRecurringTransaction(form, editing?.id);
    setEditing(null);
  };

  const removeSchedule = async (item: RecurringTransactionSchedule) => {
    if (!window.confirm(`Delete the recurring schedule for "${item.reason}"?`)) {
      return;
    }

    setPageActionError('');
    try {
      await deleteRecurringTransaction(item.id);
    } catch (err) {
      console.error(err);
      setPageActionError(
        err instanceof Error ? err.message : 'Unable to delete the schedule.',
      );
    }
  };

  const recordOccurrence = async (form: RecordTransactionForm) => {
    if (!recording) return;
    const parsedAmount = Number(form.amount);
    if (!Number.isFinite(parsedAmount) || parsedAmount <= 0) {
      throw new Error('Enter an amount greater than zero.');
    }

    await recordRecurringTransaction(
      recording.id,
      recording.nextDueDate,
      form,
    );
    setRecording(null);
  };

  if (loading) {
    return (
      <main className={pageClass}>
        <div className="mx-auto max-w-7xl">
          <p className="text-sm text-slate-500">
            Loading recurring transactions...
          </p>
        </div>
      </main>
    );
  }

  return (
    <main className={pageClass}>
      <div className="mx-auto max-w-7xl">
        <PageHeader
          eyebrow="Scheduled transactions"
          title="Recurring"
          description="Keep track of regular income and expenses, and record each occurrence when it happens."
          actions={
            <PageHeaderAction
              icon={<Plus size={17} />}
              onClick={openNewSchedule}
              disabled={accounts.length === 0}
            >
              Add recurring item
            </PageHeaderAction>
          }
        />

        {(error || pageActionError) && (
          <div
            role="alert"
            className="mb-5 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700"
          >
            {pageActionError || error}
          </div>
        )}

        {!error && accounts.length === 0 && (
          <div className="mb-5 rounded-xl border border-amber-200 bg-amber-50 px-4 py-3 text-sm text-amber-800">
            Add an active account before creating a recurring transaction.
          </div>
        )}

        {recurringTransactions.length === 0 ? (
          <div className="rounded-2xl border border-dashed border-slate-300 bg-white px-6 py-14 text-center">
            <CalendarClock
              size={32}
              className="mx-auto mb-3 text-slate-400"
              aria-hidden="true"
            />
            <h2 className="text-base font-semibold text-slate-900">
              No recurring transactions yet
            </h2>
            <p className="mx-auto mt-1 max-w-md text-sm text-slate-500">
              Add regular income or bills such as salary, rent, or internet.
              You can confirm the date and actual amount each time they occur.
            </p>
            <button
              type="button"
              onClick={openNewSchedule}
              disabled={accounts.length === 0}
              className="mt-5 rounded-lg bg-slate-900 px-4 py-2.5 text-sm font-medium text-white hover:bg-slate-700 disabled:opacity-50"
            >
              Add recurring item
            </button>
          </div>
        ) : (
          <section aria-label="Recurring transaction schedules">
            <div className="mb-4 flex items-center justify-between">
              <h2 className="text-lg font-semibold text-slate-900">
                Your schedules
              </h2>
              <span className="rounded-md bg-slate-100 px-2 py-1 text-xs font-medium text-slate-600">
                {recurringTransactions.length}{' '}
                {recurringTransactions.length === 1 ? 'item' : 'items'}
              </span>
            </div>

            <div className="grid gap-3 lg:grid-cols-2">
              {recurringTransactions.map((item) => {
                const isReceived = item.type === 'received';
                const isDue = item.nextDueDate <= today;
                const isOverdue = item.nextDueDate < today;
                const TypeIcon = isReceived ? ArrowDownLeft : ArrowUpRight;

                return (
                  <article
                    key={item.id}
                    className="rounded-xl border border-slate-200 bg-white p-4 shadow-sm sm:p-5"
                  >
                    <div className="flex items-start gap-3">
                      <div
                        className={`flex h-10 w-10 shrink-0 items-center justify-center rounded-full ${
                          isReceived ? 'bg-green-50' : 'bg-red-50'
                        }`}
                      >
                        <TypeIcon
                          size={20}
                          className={
                            isReceived ? 'text-green-600' : 'text-red-600'
                          }
                        />
                      </div>
                      <div className="min-w-0 flex-1">
                        <div className="flex flex-wrap items-start justify-between gap-2">
                          <div>
                            <h3 className="break-words font-semibold text-slate-900">
                              {item.reason}
                            </h3>
                            <p className="mt-1 text-xs text-slate-500">
                              {accountNames.get(item.accountId) ??
                                'Unknown account'}
                              {item.categoryId
                                ? ` · ${categoryNames.get(item.categoryId) ?? 'Unknown category'}`
                                : ''}
                            </p>
                          </div>
                          <p
                            className={`shrink-0 text-right text-base font-semibold ${
                              isReceived ? 'text-green-600' : 'text-slate-900'
                            }`}
                          >
                            {formatCurrency(item.amount)}
                          </p>
                        </div>

                        <div className="mt-4 flex flex-wrap items-center gap-x-4 gap-y-2 text-sm">
                          <span
                            className={`font-medium ${
                              isOverdue ? 'text-amber-700' : 'text-slate-700'
                            }`}
                          >
                            Due {formatDueDate(item.nextDueDate)}
                            {isOverdue ? ' · overdue' : ''}
                          </span>
                          <span className="text-slate-500">
                            {formatInterval(item.intervalCount, item.intervalUnit)}
                          </span>
                        </div>

                        <div className="mt-4 flex flex-wrap items-center justify-between gap-2 border-t border-slate-100 pt-3">
                          <button
                            type="button"
                            disabled={!isDue}
                            title={
                              isDue
                                ? undefined
                                : `Available on ${formatDueDate(item.nextDueDate)}`
                            }
                            onClick={() => {
                              setPageActionError('');
                              setRecording(item);
                            }}
                            className="rounded-lg bg-slate-900 px-3.5 py-2 text-sm font-medium text-white hover:bg-slate-700 disabled:cursor-not-allowed disabled:opacity-50 disabled:hover:bg-slate-900"
                          >
                            {isReceived ? 'Received' : 'Paid'}
                          </button>
                          <div className="flex gap-2">
                            <button
                              type="button"
                              onClick={() => openEditSchedule(item)}
                              aria-label={`Edit ${item.reason}`}
                              className="rounded-lg border border-slate-200 p-2 text-slate-600 hover:bg-slate-50"
                            >
                              <Pencil size={16} />
                            </button>
                            <button
                              type="button"
                              onClick={() => void removeSchedule(item)}
                              aria-label={`Delete ${item.reason}`}
                              className="rounded-lg border border-slate-200 p-2 text-slate-600 hover:border-red-200 hover:bg-red-50 hover:text-red-600"
                            >
                              <Trash2 size={16} />
                            </button>
                          </div>
                        </div>
                      </div>
                    </div>
                  </article>
                );
              })}
            </div>
          </section>
        )}
      </div>

      {editing && (
        <RecurringTransactionFormModal
          key={editing.id ?? 'new'}
          initialValue={editing.form}
          accounts={accounts}
          categories={categories}
          onClose={() => setEditing(null)}
          onSave={saveSchedule}
        />
      )}

      {recording && (
        <RecordRecurringTransactionModal
          key={recording.id}
          recurringTransaction={recording}
          onClose={() => setRecording(null)}
          onRecord={recordOccurrence}
        />
      )}
    </main>
  );
}

export default RecurringTransactions;
