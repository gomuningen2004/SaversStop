import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import 'accounts_screen.dart';
import 'dashboard_screen.dart';
import 'more_feature_screens.dart';
import 'transactions_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.api,
    required this.onSignOut,
    required this.themeMode,
    required this.themePreferenceError,
    required this.onThemeModeChanged,
  });

  final ApiClient api;
  final Future<void> Function() onSignOut;
  final ThemeMode themeMode;
  final String? themePreferenceError;
  final Future<void> Function(ThemeMode) onThemeModeChanged;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;
  MoreFeature? _selectedMoreFeature;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final isTablet = constraints.maxWidth >= 720;
          final contentWidth =
              (constraints.maxWidth - (isTablet ? 81 : 0))
                  .clamp(0.0, 1440.0)
                  .toDouble();
          return Scaffold(
            appBar: AppBar(
              leading: _selectedIndex == 3 && _selectedMoreFeature != null
                  ? IconButton(
                      tooltip: 'Back to More',
                      onPressed: () =>
                          setState(() => _selectedMoreFeature = null),
                      icon: const Icon(Icons.arrow_back),
                    )
                  : null,
              actions: [
                IconButton(
                  tooltip: 'Sign out',
                  onPressed: widget.onSignOut,
                  icon: const Icon(Icons.logout),
                ),
              ],
            ),
            body: Row(
              children: [
                if (isTablet) ...[
                  NavigationRail(
                    selectedIndex: _selectedIndex,
                    labelType: NavigationRailLabelType.all,
                    onDestinationSelected: (index) =>
                        setState(() => _selectedIndex = index),
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.home_outlined),
                        selectedIcon: Icon(Icons.home),
                        label: Text('Home'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.account_balance_wallet_outlined),
                        selectedIcon: Icon(Icons.account_balance_wallet),
                        label: Text('Accounts'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.swap_horiz),
                        label: Text('Transactions'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.grid_view_outlined),
                        label: Text('More'),
                      ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                ],
                Expanded(
                  child: Center(
                    child: SizedBox(
                      width: contentWidth,
                      child: IndexedStack(
                        index: _selectedIndex,
                        children: [
                          DashboardScreen(api: widget.api),
                          AccountsScreen(api: widget.api),
                          TransactionsScreen(api: widget.api),
                          _selectedMoreFeature == null
                              ? _MoreScreen(
                                  onSelected: (feature) => setState(
                                    () => _selectedMoreFeature = feature,
                                  ),
                                )
                              : buildMoreFeatureScreen(
                                  _selectedMoreFeature!,
                                  widget.api,
                                  themeMode: widget.themeMode,
                                  themePreferenceError:
                                      widget.themePreferenceError,
                                  onThemeModeChanged:
                                      widget.onThemeModeChanged,
                                ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            bottomNavigationBar: isTablet
                ? null
                : NavigationBar(
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: (index) {
                      setState(() => _selectedIndex = index);
                    },
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.home_outlined),
                        selectedIcon: Icon(Icons.home),
                        label: 'Home',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.account_balance_wallet_outlined),
                        selectedIcon: Icon(Icons.account_balance_wallet),
                        label: 'Accounts',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.swap_horiz),
                        label: 'Transactions',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.grid_view_outlined),
                        label: 'More',
                      ),
                    ],
                  ),
          );
        },
      );
}

class _MoreScreen extends StatelessWidget {
  const _MoreScreen({required this.onSelected});

  final ValueChanged<MoreFeature> onSelected;

  static const _items = [
    (
      MoreFeature.recurringTransactions,
      'Recurring transactions',
      Icons.event_repeat
    ),
    (MoreFeature.budgets, 'Budgets', Icons.savings_outlined),
    (MoreFeature.analytics, 'Analytics', Icons.bar_chart),
    (MoreFeature.forecast, 'Forecast', Icons.trending_up),
    (MoreFeature.categories, 'Categories', Icons.category_outlined),
    (MoreFeature.goals, 'Goals', Icons.track_changes),
    (MoreFeature.people, 'People and debts', Icons.people_outline),
    (MoreFeature.settings, 'Settings', Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1100
            ? 3
            : constraints.maxWidth >= 680
                ? 2
                : 1;
        const spacing = 12.0;
        final itemWidth =
            (constraints.maxWidth - 40 - spacing * (columns - 1)) / columns;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Text(
              'More',
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Manage your recurring items, budgets, goals, and more.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final (feature, label, icon) in _items)
                  SizedBox(
                    width: itemWidth,
                    child: Card(
                      child: ListTile(
                        leading: Icon(icon),
                        title: Text(label),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => onSelected(feature),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}
