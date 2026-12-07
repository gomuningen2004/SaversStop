import AnalyticsSummary from '../components/analytics/AnalyticsSummary';
import CategorySpendingChart from '../components/analytics/CategorySpendingChart';
import MonthlyIncomeExpenses from '../components/analytics/MonthlyIncomeExpenses';
import PageHeader from '../components/PageHeader';
import { useAnalyticsData } from '../hooks/useAnalyticsData';

function Analytics() {
  const {
    loading,
    totalIncome,
    totalExpenses,
    netSavings,
    savingsRate,
    categorySpending,
    donutData,
    monthlyData,
  } = useAnalyticsData();

  if (loading) {
    return (
      <main className="px-6 py-8">
        <p className="text-sm text-slate-500">Loading analytics...</p>
      </main>
    );
  }

  return (
    <main className="px-6 py-8 pb-24">
      <div className="mx-auto max-w-6xl">
        <PageHeader
          title="Analytics"
          description="Understand where your money is going."
        />

        {/* SUMMARY */}

        <AnalyticsSummary
          totalIncome={totalIncome}
          totalExpenses={totalExpenses}
          netSavings={netSavings}
          savingsRate={savingsRate}
        />

        {/* SPENDING BY CATEGORY */}

        <CategorySpendingChart
          categorySpending={categorySpending}
          donutData={donutData}
        />

        {/* INCOME VS EXPENSES */}

        <MonthlyIncomeExpenses monthlyData={monthlyData} />
      </div>
    </main>
  );
}

export default Analytics;
