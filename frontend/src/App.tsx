import { BrowserRouter, Routes, Route } from 'react-router-dom';

import AppBar from './components/AppBar';
import Navigation from './components/Navigation';
import ApiLogin from './components/ApiLogin';
import { useApiAuth } from './hooks/useApiAuth';

import Dashboard from './pages/Dashboard';
import Accounts from './pages/Accounts';
import Transactions from './pages/Transactions';
import RecurringTransactions from './pages/RecurringTransactions';
import Budgets from './pages/Budgets';
import Analytics from './pages/Analytics';
import Forecast from './pages/Forecast';
import Categories from './pages/Categories';
import ManageCategories from './pages/ManageCategories';
import Goals from './pages/Goals';
import People from './pages/People';

function App() {
  const auth = useApiAuth();

  return (
    <BrowserRouter>
      {auth.status !== 'authenticated' ? (
        <ApiLogin
          isChecking={auth.status === 'checking'}
          onLogin={auth.login}
        />
      ) : (
        <div className="min-h-screen bg-slate-50 text-slate-900">
          <AppBar onSignOut={auth.logout} />
          <Navigation onSignOut={auth.logout} />
          <div className="min-w-0 pb-20 lg:pl-64 lg:pt-16 lg:pb-0">
            <Routes>
              <Route path="/" element={<Dashboard />} />
              <Route path="/accounts" element={<Accounts />} />
              <Route path="/transactions" element={<Transactions />} />
              <Route path="/recurring" element={<RecurringTransactions />} />
              <Route path="/budgets" element={<Budgets />} />
              <Route path="/analytics" element={<Analytics />} />
              <Route path="/forecast" element={<Forecast />} />
              <Route path="/categories" element={<Categories />} />
              <Route path="/categories/manage" element={<ManageCategories />} />
              <Route path="/goals" element={<Goals />} />
              <Route path="/people" element={<People />} />
            </Routes>
          </div>
        </div>
      )}
    </BrowserRouter>
  );
}

export default App;
