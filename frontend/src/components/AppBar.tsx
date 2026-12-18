import { LogOut } from 'lucide-react';

type AppBarProps = {
  onSignOut: () => void;
};

function AppBar({ onSignOut }: AppBarProps) {
  return (
    <header className="fixed inset-x-0 top-0 z-50 hidden h-16 border-b border-slate-200 bg-white lg:block">
      <div className="flex h-full items-center justify-between px-6">
        <h1 className="text-xl font-semibold text-slate-900">SaversStop</h1>
        <button
          type="button"
          onClick={onSignOut}
          className="inline-flex items-center gap-2 rounded-lg border border-slate-200 bg-white px-3 py-2 text-sm font-medium text-slate-700 transition hover:bg-slate-50 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-slate-500"
        >
          <LogOut size={16} aria-hidden="true" />
          Sign out
        </button>
      </div>
    </header>
  );
}

export default AppBar;