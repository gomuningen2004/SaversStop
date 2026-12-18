import { useEffect, useState } from 'react';

import { API_URL, apiFetch } from '../api';
import type {
  Account,
  Category,
  DebtInteraction,
  Person,
  Transaction,
} from '../types';
import {
  calculatePeopleBalances,
  calculatePeopleSummary,
  type PersonBalance,
} from '../utils/people';

type ApiAccount = {
  id: string;
  name: string;
  account_type_id: string;
  current_balance: number | string;
  active: boolean;
};

type AccountsResponse = {
  accounts: ApiAccount[];
};

type ApiTransaction = {
  id: string;
  transaction_date: string;
  reason: string | null;
  category_id: string | null;
  account_id: string;
  amount: number | string;
  type: 'sent' | 'received';
  transfer_id: string | null;
};

type ApiPerson = {
  id: string;
  name: string;
  active: boolean;
  created_at: string;
};

type ApiDebtInteraction = {
  id: string;
  person_id: string;
  interaction_date: string;
  amount: number | string;
  type: DebtInteraction['type'];
  reason: string | null;
};

export function useDashboardData() {
  const [accounts, setAccounts] = useState<Account[]>([]);
  const [transactions, setTransactions] = useState<Transaction[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [peopleBalances, setPeopleBalances] = useState<PersonBalance[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  useEffect(() => {
    const loadDashboardData = async () => {
      try {
        const paths = [
          '/api/accounts',
          '/api/transactions',
          '/api/categories',
          '/api/people',
          '/api/debt-interactions',
        ];
        const responses = await Promise.all(
          paths.map((path) => apiFetch(`${API_URL}${path}`)),
        );
        const failedResponse = responses.find((response) => !response.ok);
        if (failedResponse) {
          throw new Error(`Dashboard request failed (${failedResponse.status})`);
        }

        const [
          accountData,
          transactionData,
          categoryData,
          peopleData,
          interactionData,
        ] = await Promise.all([
          responses[0].json() as Promise<AccountsResponse>,
          responses[1].json() as Promise<{ transactions: ApiTransaction[] }>,
          responses[2].json() as Promise<{ categories: Category[] }>,
          responses[3].json() as Promise<{ people: ApiPerson[] }>,
          responses[4].json() as Promise<{
            interactions: ApiDebtInteraction[];
          }>,
        ]);

        const normalizedAccounts = accountData.accounts.map((account) => ({
          id: account.id,
          name: account.name,
          accountTypeId: account.account_type_id,
          currentBalance: Number(account.current_balance),
          active: account.active,
        }));
        const normalizedTransactions = transactionData.transactions.map(
          (transaction): Transaction => ({
            id: transaction.id,
            transactionDate: transaction.transaction_date,
            reason: transaction.reason,
            categoryId: transaction.category_id ?? '',
            accountId: transaction.account_id,
            amount: Number(transaction.amount),
            type: transaction.type,
            transferId: transaction.transfer_id,
          }),
        );
        const activePeople: Person[] = peopleData.people
          .filter((person) => person.active)
          .map((person) => ({
            id: person.id,
            name: person.name,
            active: person.active,
            createdAt: person.created_at,
          }));
        const interactions: DebtInteraction[] =
          interactionData.interactions.map((interaction) => ({
            id: interaction.id,
            personId: interaction.person_id,
            interactionDate: interaction.interaction_date,
            amount: Number(interaction.amount),
            type: interaction.type,
            reason: interaction.reason ?? '',
          }));

        setAccounts(normalizedAccounts.filter((account) => account.active));
        setTransactions(normalizedTransactions);
        setCategories(categoryData.categories);
        setPeopleBalances(calculatePeopleBalances(activePeople, interactions));
      } catch (err) {
        console.error(err);
        setError('Unable to load dashboard data.');
      } finally {
        setLoading(false);
      }
    };

    void loadDashboardData();
  }, []);

  const totalFunds = accounts.reduce(
    (total, account) => total + account.currentBalance,
    0,
  );
  const sortedAccounts = [...accounts].sort(
    (a, b) => b.currentBalance - a.currentBalance,
  );
  const recentTransactions = transactions
    .filter((transaction) => !transaction.transferId)
    .sort((a, b) => b.transactionDate.localeCompare(a.transactionDate))
    .slice(0, 5);
  const sortedPeopleBalances = [...peopleBalances]
    .filter(({ balance }) => balance !== 0)
    .sort((a, b) => Math.abs(b.balance) - Math.abs(a.balance))
    .slice(0, 4);
  const peopleSummary = calculatePeopleSummary(peopleBalances);

  return {
    sortedAccounts,
    totalFunds,
    recentTransactions,
    categories,
    sortedPeopleBalances,
    peopleSummary,
    loading,
    error,
  };
}
