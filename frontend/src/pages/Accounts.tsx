import { Plus } from 'lucide-react';

import AccountModal from '../components/accounts/AccountModal';
import AccountSection from '../components/accounts/AccountSection';
import NetWorthSummary from '../components/accounts/NetWorthSummary';
import PageHeader, { PageHeaderAction } from '../components/PageHeader';

import { useAccountsPage } from '../hooks/useAccountsPage';

function Accounts() {
  const {
    accountTypes,
    loading,
    error,
    deactivateAccount,
    isAccountModalOpen,
    accountToEdit,
    openAddAccountModal,
    openEditAccountModal,
    closeAccountModal,
    handleAccountSaveSuccess,
    activeAccounts,
    assetAccounts,
    liabilityAccounts,
    totalAssets,
    totalLiabilities,
    netWorth,
  } = useAccountsPage();
  const pageClass =
    'mx-auto w-full max-w-7xl px-4 py-5 pb-24 sm:px-6 lg:py-8 lg:pb-8';

  /*
   * ---------------------------------------------------------
   * LOADING
   * ---------------------------------------------------------
   */

  if (loading) {
    return (
      <main className={pageClass}>
        <p className="text-sm text-slate-500">Loading accounts...</p>
      </main>
    );
  }

  /*
   * ---------------------------------------------------------
   * PAGE
   * ---------------------------------------------------------
   */

  return (
    <main className={pageClass}>
      <div>
        <PageHeader
          eyebrow="Account management"
          title="Accounts"
          description="Manage where your money is and what you owe."
          actions={
            <PageHeaderAction
              icon={<Plus size={18} />}
              onClick={openAddAccountModal}
            >
              Add Account
            </PageHeaderAction>
          }
        />

        {/* ERROR */}

        {error && (
          <div className="mb-6 rounded-lg border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">
            {error}
          </div>
        )}

        {/* NET WORTH */}

        <NetWorthSummary
          netWorth={netWorth}
          totalAssets={totalAssets}
          totalLiabilities={totalLiabilities}
          accountCount={activeAccounts.length}
        />

        <AccountSection
          title="Assets"
          description="Money and things you own."
          total={totalAssets}
          totalColor="green"
          accounts={assetAccounts}
          accountTypes={accountTypes}
          emptyMessage="No asset accounts."
          onEdit={openEditAccountModal}
          onDeactivate={deactivateAccount}
        />

        <AccountSection
          title="Liabilities"
          description="Money you owe."
          total={totalLiabilities}
          totalColor="red"
          accounts={liabilityAccounts}
          accountTypes={accountTypes}
          emptyMessage="No liabilities."
          onEdit={openEditAccountModal}
          onDeactivate={deactivateAccount}
        />
      </div>

      {/* ADD ACCOUNT MODAL */}

      <AccountModal
        isOpen={isAccountModalOpen}
        account={accountToEdit}
        onClose={closeAccountModal}
        onSuccess={handleAccountSaveSuccess}
      />
    </main>
  );
}

export default Accounts;
