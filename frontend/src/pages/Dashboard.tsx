import AccountBalances from '../components/dashboard/AccountBalances';
import DashboardHighlights from '../components/dashboard/DashboardHighlights';
import { useDashboardData } from '../hooks/useDashboardData';

function Dashboard() {
  const {
    sortedAccounts,
    totalFunds,
    recentTransactions,
    categories,
    sortedPeopleBalances,
    peopleSummary,
    loading,
    error,
  } = useDashboardData();

  if (loading) {
    return (
      <div className="flex min-h-screen items-center justify-center bg-slate-50">
        <p className="text-slate-500">Loading...</p>
      </div>
    );
  }

  if (error) {
    return (
      <div className="flex min-h-screen items-center justify-center bg-slate-50">
        <p className="text-red-500">{error}</p>
      </div>
    );
  }

  return (
    <main className="mx-auto max-w-7xl px-4 py-5 pb-24 sm:px-6 lg:py-8 lg:pb-8">
      <div className="space-y-8">
        <AccountBalances accounts={sortedAccounts} totalFunds={totalFunds} />
        <DashboardHighlights
          transactions={recentTransactions}
          categories={categories}
          accountNames={
            new Map(sortedAccounts.map((account) => [account.id, account.name]))
          }
          peopleBalances={sortedPeopleBalances}
          peopleSummary={peopleSummary}
        />
      </div>
    </main>
  );
}

export default Dashboard;
