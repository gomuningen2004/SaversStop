import { Settings2 } from 'lucide-react';

import CategoryFilters from '../components/categories/CategoryFilters';
import CategorySpendingBreakdown from '../components/categories/CategorySpendingBreakdown';
import PageHeader, { PageHeaderAction } from '../components/PageHeader';
import { useCategoriesPage } from '../hooks/useCategoriesPage';

const pageClass =
  'mx-auto w-full max-w-7xl px-4 py-5 pb-24 sm:px-6 lg:py-8 lg:pb-8';

function Categories() {
  const {
    accounts,
    categories,
    categoryFlows,
    customFrom,
    customTo,
    error,
    formatCategoryName,
    formatCurrency,
    loading,
    period,
    selectedAccount,
    selectedCategory,
    setCustomFrom,
    setCustomTo,
    setPeriod,
    setSelectedAccount,
    setSelectedCategory,
    totalMoneyIn,
    totalMoneyOut,
  } = useCategoriesPage();

  if (loading) {
    return (
      <main className={pageClass}>
        <p className="text-sm text-slate-500">Loading categories...</p>
      </main>
    );
  }

  if (error) {
    return (
      <main className={pageClass}>
        <p className="text-sm text-red-500">{error}</p>
      </main>
    );
  }

  return (
    <main className={pageClass}>
      <PageHeader
        eyebrow="Money flows"
        title="Categories"
        description="See income and expenses by category and account."
        actions={
          <PageHeaderAction
            to="/categories/manage"
            variant="secondary"
            icon={<Settings2 size={16} aria-hidden="true" />}
          >
            Manage Categories
          </PageHeaderAction>
        }
      />

      <CategoryFilters
        period={period}
        selectedAccount={selectedAccount}
        selectedCategory={selectedCategory}
        customFrom={customFrom}
        customTo={customTo}
        accounts={accounts}
        categories={categories}
        onPeriodChange={setPeriod}
        onAccountChange={setSelectedAccount}
        onCategoryChange={setSelectedCategory}
        onCustomFromChange={setCustomFrom}
        onCustomToChange={setCustomTo}
        formatCategoryName={formatCategoryName}
      />

      <CategorySpendingBreakdown
        categories={categoryFlows}
        totalMoneyIn={totalMoneyIn}
        totalMoneyOut={totalMoneyOut}
        formatCurrency={formatCurrency}
        formatCategoryName={formatCategoryName}
      />
    </main>
  );
}

export default Categories;
