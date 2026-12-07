import { ArrowDownLeft, ArrowUpRight, ArrowRight } from 'lucide-react';
import { Link } from 'react-router-dom';

import type { Category, Transaction } from '../../types';
import type { PersonBalance, PeopleSummary } from '../../utils/people';
import { formatCurrency } from '../../utils/transactions';

type DashboardHighlightsProps = {
  transactions: Transaction[];
  categories: Category[];
  accountNames: Map<string, string>;
  peopleBalances: PersonBalance[];
  peopleSummary: PeopleSummary;
};

function formatShortDate(date: string) {
  return new Date(`${date.slice(0, 10)}T00:00:00`).toLocaleDateString('en-IN', {
    day: 'numeric',
    month: 'short',
  });
}

function DashboardHighlights({
  transactions,
  categories,
  accountNames,
  peopleBalances,
  peopleSummary,
}: DashboardHighlightsProps) {
  const categoryNames = new Map(
    categories.map((category) => [category.id, category.name]),
  );

  return (
    <section className="grid min-w-0 gap-6 lg:grid-cols-2">
      <article className="min-w-0 rounded-xl border border-slate-200 bg-white p-5 shadow-sm sm:p-6">
        <header className="mb-4 flex items-center justify-between gap-3">
          <div>
            <h2 className="text-lg font-semibold text-slate-900">
              Recent transactions
            </h2>
            <p className="mt-1 text-sm text-slate-500">Your latest income and spending.</p>
          </div>
          <Link
            to="/transactions"
            className="inline-flex shrink-0 items-center gap-1 text-sm font-medium text-slate-600 hover:text-slate-900"
          >
            View all <ArrowRight size={15} aria-hidden="true" />
          </Link>
        </header>

        {transactions.length === 0 ? (
          <p className="py-8 text-center text-sm text-slate-500">
            No transactions yet.
          </p>
        ) : (
          <ul className="divide-y divide-slate-100">
            {transactions.map((transaction) => {
              const isIncome = transaction.type === 'received';
              const categoryName =
                categoryNames.get(transaction.categoryId) ?? 'Uncategorized';

              return (
                <li
                  key={transaction.id}
                  className="flex min-w-0 items-center gap-3 py-3 first:pt-1 last:pb-1"
                >
                  <span
                    className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-full ${
                      isIncome
                        ? 'bg-emerald-50 text-emerald-700'
                        : 'bg-rose-50 text-rose-700'
                    }`}
                  >
                    {isIncome ? (
                      <ArrowDownLeft size={17} aria-hidden="true" />
                    ) : (
                      <ArrowUpRight size={17} aria-hidden="true" />
                    )}
                  </span>
                  <div className="min-w-0 flex-1">
                    <p className="break-words text-sm font-medium text-slate-900 [overflow-wrap:anywhere]">
                      {transaction.reason || 'Transaction'}
                    </p>
                    <p className="mt-0.5 truncate text-xs text-slate-500">
                      {categoryName} ·{' '}
                      {accountNames.get(transaction.accountId) ?? 'Unknown account'}
                      {' · '}
                      {formatShortDate(transaction.transactionDate)}
                    </p>
                  </div>
                  <p
                    className={`shrink-0 text-right text-sm font-semibold tabular-nums ${
                      isIncome ? 'text-emerald-700' : 'text-slate-900'
                    }`}
                  >
                    {isIncome ? '+' : '-'}
                    {formatCurrency(transaction.amount)}
                  </p>
                </li>
              );
            })}
          </ul>
        )}
      </article>

      <article className="min-w-0 rounded-xl border border-slate-200 bg-white p-5 shadow-sm sm:p-6">
        <header className="mb-4 flex items-center justify-between gap-3">
          <div>
            <h2 className="text-lg font-semibold text-slate-900">
              People balances
            </h2>
            <p className="mt-1 text-sm text-slate-500">Outstanding IOUs at a glance.</p>
          </div>
          <Link
            to="/people"
            className="inline-flex shrink-0 items-center gap-1 text-sm font-medium text-slate-600 hover:text-slate-900"
          >
            View all <ArrowRight size={15} aria-hidden="true" />
          </Link>
        </header>

        <div className="mb-4 grid grid-cols-2 gap-3">
          <div className="rounded-lg bg-emerald-50/70 p-3">
            <p className="text-xs font-medium text-slate-600">Owed to you</p>
            <p className="mt-1 break-words text-lg font-semibold tabular-nums text-emerald-700">
              {formatCurrency(peopleSummary.totalReceivable)}
            </p>
          </div>
          <div className="rounded-lg bg-rose-50/70 p-3">
            <p className="text-xs font-medium text-slate-600">You owe</p>
            <p className="mt-1 break-words text-lg font-semibold tabular-nums text-rose-700">
              {formatCurrency(peopleSummary.totalPayable)}
            </p>
          </div>
        </div>

        {peopleBalances.length === 0 ? (
          <p className="py-5 text-center text-sm text-slate-500">
            No outstanding balances.
          </p>
        ) : (
          <ul className="divide-y divide-slate-100">
            {peopleBalances.map(({ person, balance }) => (
              <li
                key={person.id}
                className="flex min-w-0 items-center justify-between gap-3 py-3 first:pt-1 last:pb-1"
              >
                <span className="min-w-0 truncate text-sm font-medium text-slate-800">
                  {person.name}
                </span>
                <span
                  className={`shrink-0 text-right text-sm font-semibold tabular-nums ${
                    balance > 0 ? 'text-emerald-700' : 'text-rose-700'
                  }`}
                >
                  {balance > 0 ? '+' : '-'}
                  {formatCurrency(Math.abs(balance))}
                  <span className="ml-1 hidden font-normal sm:inline">
                    {balance > 0 ? 'owed' : 'you owe'}
                  </span>
                </span>
              </li>
            ))}
          </ul>
        )}
      </article>
    </section>
  );
}

export default DashboardHighlights;
