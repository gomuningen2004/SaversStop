import { useCallback, useEffect, useState } from 'react';

import { API_URL } from '../api';
import type {
  Account,
  Category,
  RecurrenceUnit,
  RecurringTransactionForm,
  RecurringTransactionSchedule,
  RecordTransactionForm,
} from '../types';

type ApiRecurringTransaction = {
  id: string;
  reason: string;
  type: 'sent' | 'received';
  category_id: string | null;
  account_id: string;
  amount: number | string;
  next_due_date: string;
  interval_count: number;
  interval_unit: RecurrenceUnit;
};

type ApiAccount = {
  id: string;
  name: string;
  account_type_id: string;
  current_balance: number | string;
  active: boolean;
};

async function getApiError(response: Response, fallback: string) {
  try {
    const data = await response.json();
    if (typeof data.detail === 'string') return data.detail;
    if (Array.isArray(data.detail)) {
      return data.detail
        .map((item: { msg?: string }) => item.msg)
        .filter(Boolean)
        .join(', ');
    }
  } catch {
    // Use the provided fallback for responses without JSON details.
  }
  return fallback;
}

async function requestJson<T>(path: string, init?: RequestInit): Promise<T> {
  const response = await fetch(`${API_URL}${path}`, init);
  if (!response.ok) {
    throw new Error(await getApiError(response, `Request failed: ${path}`));
  }
  return response.json() as Promise<T>;
}

export function useRecurringTransactionsPage() {
  const [recurringTransactions, setRecurringTransactions] = useState<
    RecurringTransactionSchedule[]
  >([]);
  const [accounts, setAccounts] = useState<Account[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  const load = useCallback(async () => {
    try {
      const [recurringData, accountData, categoryData] = await Promise.all([
        requestJson<{ recurring_transactions: ApiRecurringTransaction[] }>(
          '/api/recurring-transactions',
        ),
        requestJson<{ accounts: ApiAccount[] }>('/api/accounts'),
        requestJson<{ categories: Category[] }>('/api/categories'),
      ]);

      setRecurringTransactions(
        recurringData.recurring_transactions.map((item) => ({
          id: item.id,
          reason: item.reason,
          type: item.type,
          categoryId: item.category_id,
          accountId: item.account_id,
          amount: Number(item.amount),
          nextDueDate: item.next_due_date,
          intervalCount: item.interval_count,
          intervalUnit: item.interval_unit,
        })),
      );
      setAccounts(
        accountData.accounts
          .filter((account) => account.active)
          .map((account) => ({
            id: account.id,
            name: account.name,
            accountTypeId: account.account_type_id,
            currentBalance: Number(account.current_balance),
            active: account.active,
          })),
      );
      setCategories(
        categoryData.categories.filter((category) => category.active),
      );
      setError('');
    } catch (err) {
      console.error(err);
      setError(
        err instanceof Error
          ? err.message
          : 'Unable to load recurring transactions.',
      );
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    // The effect starts a network request; load updates state when that request settles.
    // eslint-disable-next-line react-hooks/set-state-in-effect
    void load();
  }, [load]);

  const saveRecurringTransaction = async (
    form: RecurringTransactionForm,
    id?: string,
  ) => {
    const payload = {
      reason: form.reason.trim(),
      type: form.type,
      category_id: form.categoryId || null,
      account_id: form.accountId,
      amount: Number(form.amount),
      next_due_date: form.nextDueDate,
      interval_count: Number(form.intervalCount),
      interval_unit: form.intervalUnit,
    };
    await requestJson(
      id ? `/api/recurring-transactions/${id}` : '/api/recurring-transactions',
      {
        method: id ? 'PATCH' : 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      },
    );
    await load();
  };

  const deleteRecurringTransaction = async (id: string) => {
    await requestJson(`/api/recurring-transactions/${id}`, {
      method: 'DELETE',
    });
    await load();
  };

  const recordRecurringTransaction = async (
    id: string,
    expectedDueDate: string,
    form: RecordTransactionForm,
  ) => {
    await requestJson(`/api/recurring-transactions/${id}/record`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        transaction_date: form.transactionDate,
        amount: Number(form.amount),
        expected_due_date: expectedDueDate,
      }),
    });
    await load();
  };

  return {
    recurringTransactions,
    accounts,
    categories,
    loading,
    error,
    saveRecurringTransaction,
    deleteRecurringTransaction,
    recordRecurringTransaction,
  };
}
