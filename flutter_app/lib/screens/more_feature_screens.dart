import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';

import '../api/api_client.dart';
import '../models/account.dart';
import '../models/category.dart';
import '../models/transaction.dart';

enum MoreFeature {
  recurringTransactions,
  budgets,
  analytics,
  forecast,
  categories,
  goals,
  people,
  settings,
}

String moreFeatureTitle(MoreFeature feature) => switch (feature) {
      MoreFeature.recurringTransactions => 'Recurring transactions',
      MoreFeature.budgets => 'Budgets',
      MoreFeature.analytics => 'Analytics',
      MoreFeature.forecast => 'Forecast',
      MoreFeature.categories => 'Categories',
      MoreFeature.goals => 'Goals',
      MoreFeature.people => 'People and debts',
      MoreFeature.settings => 'Settings',
    };

Widget buildMoreFeatureScreen(
  MoreFeature feature,
  ApiClient api, {
  required ThemeMode themeMode,
  required String? themePreferenceError,
  required Future<void> Function(ThemeMode) onThemeModeChanged,
}) =>
    switch (feature) {
      MoreFeature.analytics => AnalyticsScreen(api: api),
      MoreFeature.forecast => ForecastScreen(api: api),
      MoreFeature.categories => CategoriesScreen(api: api),
      MoreFeature.recurringTransactions =>
        RecurringTransactionsScreen(api: api),
      MoreFeature.goals => GoalsScreen(api: api),
      MoreFeature.people => PeopleScreen(api: api),
      MoreFeature.budgets => BudgetsScreen(api: api),
      MoreFeature.settings => SettingsScreen(
          themeMode: themeMode,
          preferenceError: themePreferenceError,
          onThemeModeChanged: onThemeModeChanged,
        ),
    };

final _currencyFormat = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
);

String _money(num value) => _currencyFormat.format(value);

int _compareDebtInteractions(
  Map<String, dynamic> first,
  Map<String, dynamic> second,
) {
  int compareDateDescending(Object? firstValue, Object? secondValue) {
    final firstDate = DateTime.tryParse(firstValue?.toString() ?? '');
    final secondDate = DateTime.tryParse(secondValue?.toString() ?? '');
    if (firstDate == null) return secondDate == null ? 0 : 1;
    if (secondDate == null) return -1;
    return secondDate.compareTo(firstDate);
  }

  final interactionDateComparison = compareDateDescending(
    first['interaction_date'],
    second['interaction_date'],
  );
  if (interactionDateComparison != 0) return interactionDateComparison;
  return compareDateDescending(first['created_at'], second['created_at']);
}

double _number(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

Widget _loadingView() => const Center(child: CircularProgressIndicator());

Widget _errorView(String message, VoidCallback retry) => Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: retry, child: const Text('Retry')),
          ],
        ),
      ),
    );

int _featureGridColumns(double width) =>
    width >= 1100 ? 3 : width >= 680 ? 2 : 1;

Widget _responsiveFeatureList({
  required double width,
  required int itemCount,
  required double itemExtent,
  required String emptyMessage,
  required IndexedWidgetBuilder itemBuilder,
}) {
  if (itemCount == 0) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 100),
        Center(child: Text(emptyMessage)),
      ],
    );
  }

  return GridView.builder(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(12),
    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: _featureGridColumns(width),
      mainAxisExtent: itemExtent,
      crossAxisSpacing: 12,
      mainAxisSpacing: 8,
    ),
    itemCount: itemCount,
    itemBuilder: itemBuilder,
  );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.themeMode,
    required this.preferenceError,
    required this.onThemeModeChanged,
  });

  final ThemeMode themeMode;
  final String? preferenceError;
  final Future<void> Function(ThemeMode) onThemeModeChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _saving = false;

  Future<void> _changeTheme(ThemeMode? mode) async {
    if (mode == null) return;
    setState(() => _saving = true);
    try {
      await widget.onThemeModeChanged(mode);
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save theme setting: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Appearance',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ThemeMode>(
                    initialValue: widget.themeMode,
                        isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Theme',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: ThemeMode.system,
                        child: Text('Use device setting'),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.light,
                        child: Text('Light'),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.dark,
                        child: Text('Dark'),
                      ),
                    ],
                    onChanged: _saving ? null : _changeTheme,
                  ),
                  if (_saving)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: LinearProgressIndicator(),
                    ),
                  if (widget.preferenceError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        widget.preferenceError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
            ],
          ),
        ),
      );
}

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  bool _loading = true;
  String? _error;
  List<Transaction> _transactions = [];
  List<Category> _categories = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final responses = await Future.wait([
        widget.api.getJson('/api/transactions'),
        widget.api.getJson('/api/categories'),
      ]);
      final transactionData = responses[0]['transactions'] as List<dynamic>;
      final categoryData = responses[1]['categories'] as List<dynamic>;
      final transactions = transactionData
          .map((item) => Transaction.fromJson(item as Map<String, dynamic>))
          .toList();
      final categories = categoryData
          .map((item) => Category.fromJson(item as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      setState(() {
        _transactions = transactions;
        _categories = categories;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return _loadingView();
    if (_error != null) return _errorView(_error!, _load);

    final now = DateTime.now();
    final currentYear = _transactions.where(
      (item) =>
          item.transactionDate.year == now.year && item.transferId == null,
    );
    final income = currentYear
        .where((item) => item.type == 'received')
        .fold<double>(0, (total, item) => total + item.amount);
    final expenses = currentYear
        .where((item) => item.type == 'sent')
        .fold<double>(0, (total, item) => total + item.amount);
    final categorySpending = <String, double>{};
    for (final item in currentYear.where((item) => item.type == 'sent')) {
      final categoryId = item.categoryId;
      if (categoryId == null) continue;
      categorySpending.update(
        categoryId,
        (value) => value + item.amount,
        ifAbsent: () => item.amount,
      );
    }
    final rankedCategories = categorySpending.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return RefreshIndicator(
      onRefresh: _load,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const spacing = 12.0;
          final width = constraints.maxWidth - 32;
          final columns = _featureGridColumns(width);
          final cardWidth = (width - spacing * (columns - 1)) / columns;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('${now.year} overview',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  SizedBox(
                    width: cardWidth,
                    child: _SummaryCard(
                      label: 'Income',
                      amount: income,
                      color: Colors.green,
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: _SummaryCard(
                      label: 'Expenses',
                      amount: expenses,
                      color: Colors.red,
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: _SummaryCard(
                      label: 'Net savings',
                      amount: income - expenses,
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Spending by category',
                  style: Theme.of(context).textTheme.titleMedium),
              if (rankedCategories.isEmpty)
                const Card(
                  child: ListTile(
                    title: Text('No categorized expenses this year.'),
                  ),
                )
              else
                Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    for (final entry in rankedCategories)
                      SizedBox(
                        width: cardWidth,
                        child: Card(
                          child: ListTile(
                            title: Text(
                              _categories
                                      .where(
                                          (category) => category.id == entry.key)
                                      .map((category) => category.name)
                                      .firstOrNull ??
                                  'Uncategorized',
                            ),
                            trailing: Text(_money(entry.value)),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class ForecastScreen extends StatefulWidget {
  const ForecastScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<ForecastScreen> createState() => _ForecastScreenState();
}

class _ForecastScreenState extends State<ForecastScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _forecast;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final forecast = await widget.api.getJson(
        '/api/forecast?months=3&history_months=6',
      );
      if (!mounted) return;
      setState(() {
        _forecast = forecast;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return _loadingView();
    if (_error != null) return _errorView(_error!, _load);
    final data = _forecast!;
    final months = (data['forecast_months'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();

    return RefreshIndicator(
      onRefresh: _load,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const spacing = 12.0;
          final width = constraints.maxWidth - 32;
          final columns = _featureGridColumns(width);
          final cardWidth = (width - spacing * (columns - 1)) / columns;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  SizedBox(
                    width: cardWidth,
                    child: _SummaryCard(
                      label: 'Current balance',
                      amount: _number(data['current_balance']),
                      color: Colors.blue,
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: _SummaryCard(
                      label: 'End-of-month estimate',
                      amount: _number(data['end_of_month_forecast']),
                      color: Colors.green,
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: _SummaryCard(
                      label: 'Average monthly income',
                      amount: _number(data['historical_monthly_income']),
                      color: Colors.teal,
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: _SummaryCard(
                      label: 'Average monthly spending',
                      amount: _number(data['historical_monthly_spending']),
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Next 3 months',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final month in months)
                    SizedBox(
                      width: cardWidth,
                      child: Card(
                        child: ListTile(
                          title: Text(
                            month['label']?.toString() ?? 'Forecast month',
                          ),
                          subtitle: Text(
                            'Income ${_money(_number(month['expected_income']))}  •  '
                            'Expenses ${_money(_number(month['expected_expenses']))}',
                          ),
                          trailing: Text(
                            _money(_number(month['ending_balance'])),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if ((data['methodology'] as String?)?.isNotEmpty ?? false)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(data['methodology'] as String),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CategoryAccountFlow {
  _CategoryAccountFlow({
    required this.accountId,
    required this.accountName,
  });

  final String accountId;
  final String accountName;
  double moneyIn = 0;
  double moneyOut = 0;

  double get total => moneyIn + moneyOut;
}

class _CategoryFlow {
  const _CategoryFlow({
    required this.category,
    required this.moneyIn,
    required this.moneyOut,
    required this.accounts,
  });

  final Category category;
  final double moneyIn;
  final double moneyOut;
  final List<_CategoryAccountFlow> accounts;
}

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  bool _loading = true;
  String? _error;
  List<Category> _categories = [];
  List<Account> _accounts = [];
  List<Transaction> _transactions = [];
  Set<String> _usedCategories = {};
  String _search = '';
  String _period = 'this-month';
  String _selectedAccount = 'all';
  String _selectedCategory = 'all';
  DateTimeRange? _customRange;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final responses = await Future.wait([
        widget.api.getJson('/api/categories'),
        widget.api.getJson('/api/transactions'),
        widget.api.getJson('/api/accounts'),
      ]);
      final categories = (responses[0]['categories'] as List<dynamic>)
          .map((item) => Category.fromJson(item as Map<String, dynamic>))
          .toList();
      final transactions = (responses[1]['transactions'] as List<dynamic>)
          .map((item) => Transaction.fromJson(item as Map<String, dynamic>))
          .toList();
      final accounts = (responses[2]['accounts'] as List<dynamic>)
          .map((item) => Account.fromJson(item as Map<String, dynamic>))
          .where((account) => account.active)
          .toList();
      final used = transactions
          .map((transaction) => transaction.categoryId)
          .whereType<String>()
          .toSet();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _accounts = accounts;
        _transactions = transactions;
        _usedCategories = used;
        if (_selectedAccount != 'all' &&
            !accounts.any((account) => account.id == _selectedAccount)) {
          _selectedAccount = 'all';
        }
        if (_selectedCategory != 'all' &&
            !categories.any(
              (category) =>
                  category.active && category.id == _selectedCategory,
            )) {
          _selectedCategory = 'all';
        }
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  DateTimeRange? _dateRange() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_period) {
      case 'today':
        return DateTimeRange(start: today, end: today);
      case 'this-week':
        final start = today.subtract(Duration(days: today.weekday - 1));
        return DateTimeRange(start: start, end: today);
      case 'this-month':
        return DateTimeRange(
          start: DateTime(now.year, now.month),
          end: today,
        );
      case 'last-month':
        return DateTimeRange(
          start: DateTime(now.year, now.month - 1),
          end: DateTime(now.year, now.month, 0),
        );
      case 'this-year':
        return DateTimeRange(start: DateTime(now.year), end: today);
      case 'last-year':
        return DateTimeRange(
          start: DateTime(now.year - 1),
          end: DateTime(now.year - 1, 12, 31),
        );
      case 'custom':
        return _customRange;
      case 'all-time':
        return null;
      default:
        return null;
    }
  }

  List<_CategoryFlow> _categoryFlows() {
    final dateRange = _dateRange();
    final accountNames = {
      for (final account in _accounts) account.id: account.name,
    };
    final totals = <String, Map<String, _CategoryAccountFlow>>{};
    for (final transaction in _transactions) {
      final categoryId = transaction.categoryId;
      if (transaction.transferId != null ||
          categoryId == null ||
          (_selectedAccount != 'all' &&
              transaction.accountId != _selectedAccount) ||
          (_selectedCategory != 'all' &&
              categoryId != _selectedCategory) ||
          (transaction.type != 'received' && transaction.type != 'sent')) {
        continue;
      }
      if (dateRange != null) {
        final value = transaction.transactionDate.toLocal();
        final day = DateTime(value.year, value.month, value.day);
        if (day.isBefore(dateRange.start) || day.isAfter(dateRange.end)) {
          continue;
        }
      }

      final accountFlows = totals.putIfAbsent(categoryId, () => {});
      final accountFlow = accountFlows.putIfAbsent(
        transaction.accountId,
        () => _CategoryAccountFlow(
          accountId: transaction.accountId,
          accountName: accountNames[transaction.accountId] ?? 'Unknown account',
        ),
      );
      if (transaction.type == 'received') {
        accountFlow.moneyIn += transaction.amount;
      } else {
        accountFlow.moneyOut += transaction.amount;
      }
    }

    return _categories
        .map((category) {
          final accountFlows =
              (totals[category.id]?.values.toList() ?? [])
                ..sort((first, second) => second.total.compareTo(first.total));
          return _CategoryFlow(
            category: category,
            moneyIn: accountFlows.fold<double>(
              0,
              (total, account) => total + account.moneyIn,
            ),
            moneyOut: accountFlows.fold<double>(
              0,
              (total, account) => total + account.moneyOut,
            ),
            accounts: accountFlows,
          );
        })
        .where((flow) => flow.moneyIn > 0 || flow.moneyOut > 0)
        .toList()
      ..sort(
        (first, second) =>
            (second.moneyIn + second.moneyOut)
                .compareTo(first.moneyIn + first.moneyOut),
      );
  }

  Future<void> _pickCustomRange() async {
    final selected = await showDateRangePicker(
      context: context,
      initialDateRange: _customRange,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (selected != null) {
      setState(() {
        _period = 'custom';
        _customRange = selected;
      });
    }
  }

  Widget _flowCard(_CategoryFlow flow) => Card(
        key: ValueKey('category-flow-${flow.category.id}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      flow.category.name,
                      style: Theme.of(context).textTheme.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  _CategoryFlowValue(
                    label: 'IN',
                    value: flow.moneyIn,
                    color: Colors.green,
                  ),
                  const SizedBox(width: 12),
                  _CategoryFlowValue(
                    label: 'OUT',
                    value: flow.moneyOut,
                    color: Colors.red,
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'ACCOUNT',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                  SizedBox(
                    width: 92,
                    child: Text(
                      'IN',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 92,
                    child: Text(
                      'OUT',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.red.shade700,
                      ),
                    ),
                  ),
                ],
              ),
              for (final account in flow.accounts)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          account.accountName,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(
                        width: 92,
                        child: Text(
                          _money(account.moneyIn),
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 92,
                        child: Text(
                          _money(account.moneyOut),
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (_loading) return _loadingView();
    if (_error != null) return _errorView(_error!, _load);
    final categories = _categories
        .where((category) => category.active)
        .where(
          (category) =>
              category.name.toLowerCase().contains(_search.toLowerCase()),
        )
        .toList();
    final flows = _categoryFlows();
    final totalMoneyIn = flows.fold<double>(
      0,
      (total, flow) => total + flow.moneyIn,
    );
    final totalMoneyOut = flows.fold<double>(
      0,
      (total, flow) => total + flow.moneyOut,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = constraints.maxWidth - 40;
        final columns = contentWidth >= 1100
            ? 3
            : contentWidth >= 680
                ? 2
                : 1;
        const spacing = 12.0;
        final cardWidth =
            (contentWidth - spacing * (columns - 1)) / columns;
        final isTablet = contentWidth >= 680;
        final filtersWide = contentWidth >= 760;

        return RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Categories',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'See income and expenses by category and account.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Add category',
                    onPressed: () => _editCategory(),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Filters',
                          style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 12),
                      if (filtersWide)
                        Row(
                          children: [
                            Expanded(child: _periodFilter()),
                            const SizedBox(width: 12),
                            Expanded(child: _accountFilter()),
                            const SizedBox(width: 12),
                            Expanded(child: _categoryFilter()),
                          ],
                        )
                      else ...[
                        _periodFilter(),
                        const SizedBox(height: 12),
                        _accountFilter(),
                        const SizedBox(height: 12),
                        _categoryFilter(),
                      ],
                      if (_period == 'custom') ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _pickCustomRange,
                          icon: const Icon(Icons.date_range),
                          label: Text(
                            _customRange == null
                                ? 'Choose date range'
                                : '${DateFormat.yMMMd().format(_customRange!.start)} – '
                                    '${DateFormat.yMMMd().format(_customRange!.end)}',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (isTablet)
                Row(
                  children: [
                    Expanded(
                      child: _CategoryTotalCard(
                        label: 'Money in',
                        amount: totalMoneyIn,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _CategoryTotalCard(
                        label: 'Money out',
                        amount: totalMoneyOut,
                        color: Colors.red,
                      ),
                    ),
                  ],
                )
              else ...[
                _CategoryTotalCard(
                  label: 'Money in',
                  amount: totalMoneyIn,
                  color: Colors.green,
                ),
                _CategoryTotalCard(
                  label: 'Money out',
                  amount: totalMoneyOut,
                  color: Colors.red,
                ),
              ],
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'In and out by category',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        const Text('Each category is split by account.'),
                      ],
                    ),
                  ),
                  Text('${flows.length} categories'),
                ],
              ),
              const SizedBox(height: 12),
              if (flows.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No categorized income or expenses found. Try changing your filters.',
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    for (final flow in flows)
                      SizedBox(
                        width: cardWidth,
                        child: _flowCard(flow),
                      ),
                  ],
                ),
              const SizedBox(height: 28),
              Text(
                'Manage categories',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Search categories',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (value) =>
                          setState(() => _search = value.trim()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: () => _editCategory(),
                    icon: const Icon(Icons.add),
                    label: const Text('Add'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (categories.isEmpty)
                const Card(
                  child: ListTile(title: Text('No categories found.')),
                )
              else
                Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    for (final category in categories)
                      SizedBox(
                        width: cardWidth,
                        child: Card(
                          child: ListTile(
                            leading: const Icon(Icons.category_outlined),
                            title: Text(category.name),
                            subtitle: Text(
                              _usedCategories.contains(category.id)
                                  ? 'Used in transactions'
                                  : 'Not used yet',
                            ),
                            trailing: PopupMenuButton<String>(
                              onSelected: (action) {
                                if (action == 'edit') {
                                  _editCategory(category);
                                } else {
                                  _deleteCategory(category);
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _periodFilter() => DropdownButtonFormField<String>(
        initialValue: _period,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Period',
          border: OutlineInputBorder(),
          isDense: true,
        ),
        items: const [
          DropdownMenuItem(value: 'today', child: Text('Today')),
          DropdownMenuItem(value: 'this-week', child: Text('This week')),
          DropdownMenuItem(value: 'this-month', child: Text('This month')),
          DropdownMenuItem(value: 'last-month', child: Text('Last month')),
          DropdownMenuItem(value: 'this-year', child: Text('This year')),
          DropdownMenuItem(value: 'last-year', child: Text('Last year')),
          DropdownMenuItem(value: 'all-time', child: Text('All time')),
          DropdownMenuItem(value: 'custom', child: Text('Custom range')),
        ],
        onChanged: (value) {
          if (value != null) setState(() => _period = value);
        },
      );

  Widget _accountFilter() => DropdownButtonFormField<String>(
        initialValue: _selectedAccount,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Account',
          border: OutlineInputBorder(),
          isDense: true,
        ),
        items: [
          const DropdownMenuItem(value: 'all', child: Text('All accounts')),
          for (final account in _accounts)
            DropdownMenuItem(
              value: account.id,
              child: Text(account.name, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (value) {
          if (value != null) setState(() => _selectedAccount = value);
        },
      );

  Widget _categoryFilter() => DropdownButtonFormField<String>(
        initialValue: _selectedCategory,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Category',
          border: OutlineInputBorder(),
          isDense: true,
        ),
        items: [
          const DropdownMenuItem(
            value: 'all',
            child: Text('All categories'),
          ),
          for (final category in _categories.where((item) => item.active))
            DropdownMenuItem(
              value: category.id,
              child: Text(category.name, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (value) {
          if (value != null) setState(() => _selectedCategory = value);
        },
      );
}

class _CategoryTotalCard extends StatelessWidget {
  const _CategoryTotalCard({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final double amount;
  final Color color;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label),
              const SizedBox(height: 8),
              Text(
                _money(amount),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
      );
}

class _CategoryFlowValue extends StatelessWidget {
  const _CategoryFlowValue({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(label, style: const TextStyle(fontSize: 10)),
          Text(
            _money(value),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      );
}

class RecurringTransactionsScreen extends StatefulWidget {
  const RecurringTransactionsScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<RecurringTransactionsScreen> createState() =>
      _RecurringTransactionsScreenState();
}

class _RecurringTransactionsScreenState
    extends State<RecurringTransactionsScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _schedules = [];
  List<Map<String, dynamic>> _accounts = [];
  List<Map<String, dynamic>> _categories = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final responses = await Future.wait([
        widget.api.getJson('/api/recurring-transactions'),
        widget.api.getJson('/api/accounts'),
        widget.api.getJson('/api/categories'),
      ]);
      if (!mounted) return;
      setState(() {
        _schedules = (responses[0]['recurring_transactions'] as List<dynamic>)
            .cast<Map<String, dynamic>>();
        _accounts = (responses[1]['accounts'] as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .where((account) => account['active'] != false)
            .toList();
        _categories = (responses[2]['categories'] as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .where((category) => category['active'] != false)
            .toList();
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _editSchedule([Map<String, dynamic>? schedule]) async {
    if (_accounts.isEmpty) {
      _showError(
          'Add an active account before creating a recurring transaction.');
      return;
    }
    var reason = schedule?['reason'] as String? ?? '';
    var amountInput = schedule?['amount']?.toString() ?? '';
    var intervalCountInput = schedule?['interval_count']?.toString() ?? '1';
    var type = schedule?['type'] as String? ?? 'sent';
    var accountId =
        schedule?['account_id'] as String? ?? _accounts.first['id'] as String;
    if (!_accounts.any((account) => account['id'] == accountId)) {
      accountId = _accounts.first['id'] as String;
    }
    String? categoryId = schedule?['category_id'] as String?;
    if (!_categories.any((category) => category['id'] == categoryId)) {
      categoryId = null;
    }
    var intervalUnit = schedule?['interval_unit'] as String? ?? 'month';
    final today = DateTime.now();
    var dueDate = DateTime.tryParse(
          schedule?['next_due_date'] as String? ?? '',
        ) ??
        DateTime(today.year, today.month, today.day);
    final formKey = GlobalKey<FormState>();
    final payload = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: Text(
            schedule == null
                ? 'New recurring transaction'
                : 'Edit recurring transaction',
          ),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      initialValue: reason,
                      decoration: const InputDecoration(labelText: 'Reason'),
                      onChanged: (value) => reason = value,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Enter a reason.'
                              : null,
                    ),
                    TextFormField(
                      initialValue: amountInput,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Amount'),
                      onChanged: (value) => amountInput = value,
                      validator: (value) =>
                          (double.tryParse(value ?? '') ?? 0) <= 0
                              ? 'Enter a positive amount.'
                              : null,
                    ),
                    TextFormField(
                      initialValue: intervalCountInput,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Interval count'),
                      onChanged: (value) => intervalCountInput = value,
                      validator: (value) => (int.tryParse(value ?? '') ?? 0) < 1
                          ? 'Enter a positive whole number.'
                          : null,
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: type,
                      decoration: const InputDecoration(labelText: 'Type'),
                      items: const [
                        DropdownMenuItem(value: 'sent', child: Text('Expense')),
                        DropdownMenuItem(
                          value: 'received',
                          child: Text('Income'),
                        ),
                      ],
                      onChanged: (value) =>
                          updateDialog(() => type = value ?? type),
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: accountId,
                      decoration: const InputDecoration(labelText: 'Account'),
                      items: [
                        for (final account in _accounts)
                          DropdownMenuItem(
                            value: account['id'] as String,
                            child: Text(account['name'] as String),
                          ),
                      ],
                      onChanged: (value) =>
                          updateDialog(() => accountId = value ?? accountId),
                    ),
                    DropdownButtonFormField<String?>(
                      initialValue: categoryId,
                      decoration: const InputDecoration(
                        labelText: 'Category (optional)',
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('None'),
                        ),
                        for (final category in _categories)
                          DropdownMenuItem<String?>(
                            value: category['id'] as String,
                            child: Text(category['name'] as String),
                          ),
                      ],
                      onChanged: (value) =>
                          updateDialog(() => categoryId = value),
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: intervalUnit,
                      decoration:
                          const InputDecoration(labelText: 'Repeat every'),
                      items: const [
                        DropdownMenuItem(value: 'day', child: Text('Day')),
                        DropdownMenuItem(value: 'week', child: Text('Week')),
                        DropdownMenuItem(value: 'month', child: Text('Month')),
                        DropdownMenuItem(value: 'year', child: Text('Year')),
                      ],
                      onChanged: (value) => updateDialog(
                        () => intervalUnit = value ?? intervalUnit,
                      ),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Next due date'),
                      subtitle: Text(DateFormat.yMMMd().format(dueDate)),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () async {
                        final selected = await showDatePicker(
                          context: context,
                          initialDate: dueDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (selected != null) {
                          updateDialog(() => dueDate = selected);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(context, {
                  'reason': reason.trim(),
                  'amount': double.parse(amountInput),
                  'type': type,
                  'account_id': accountId,
                  'category_id': categoryId,
                  'next_due_date': DateFormat('yyyy-MM-dd').format(dueDate),
                  'interval_count': int.parse(intervalCountInput),
                  'interval_unit': intervalUnit,
                });
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (payload == null) return;
    try {
      if (schedule == null) {
        await widget.api.postJson('/api/recurring-transactions', payload);
      } else {
        await widget.api.patchJson(
          '/api/recurring-transactions/${schedule['id']}',
          payload,
        );
      }
      await _load();
    } on Object catch (error) {
      if (mounted) _showError(error.toString());
    }
  }

  Future<void> _record(Map<String, dynamic> schedule) async {
    try {
      await widget.api.postJson(
        '/api/recurring-transactions/${schedule['id']}/record',
        {
          'expected_due_date': schedule['next_due_date'],
          'transaction_date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
          'amount': _number(schedule['amount']),
        },
      );
      await _load();
    } on Object catch (error) {
      if (mounted) _showError(error.toString());
    }
  }

  Future<void> _delete(Map<String, dynamic> schedule) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete recurring transaction?'),
        content: Text('Delete "${schedule['reason']}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.deleteJson(
        '/api/recurring-transactions/${schedule['id']}',
      );
      await _load();
    } on Object catch (error) {
      if (mounted) _showError(error.toString());
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return _loadingView();
    if (_error != null) return _errorView(_error!, _load);
    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.icon(
              onPressed: () => _editSchedule(),
              icon: const Icon(Icons.add),
              label: const Text('Add schedule'),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: LayoutBuilder(
              builder: (context, constraints) => _responsiveFeatureList(
                width: constraints.maxWidth,
                itemCount: _schedules.length,
                itemExtent: 140,
                emptyMessage: 'No recurring transactions yet.',
                itemBuilder: (context, index) {
                  final schedule = _schedules[index];
                  final account = _accounts
                      .where((item) => item['id'] == schedule['account_id'])
                      .map((item) => item['name'])
                      .firstOrNull;
                  return Card(
                    child: ListTile(
                      title: Text(schedule['reason'] as String? ?? ''),
                      subtitle: Text(
                        '${schedule['type']} • ${schedule['interval_count']} '
                        '${schedule['interval_unit']} • Due '
                        '${schedule['next_due_date']}'
                        '${account == null ? '' : ' • $account'}',
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (action) {
                          if (action == 'record') {
                            _record(schedule);
                          } else if (action == 'edit') {
                            _editSchedule(schedule);
                          } else {
                            _delete(schedule);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'record',
                            child: Text('Record now'),
                          ),
                          PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit'),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete'),
                          ),
                        ],
                      ),
                      leading: Text(_money(_number(schedule['amount']))),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _goals = [];
  List<Map<String, dynamic>> _accounts = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final responses = await Future.wait([
        widget.api.getJson('/api/goals'),
        widget.api.getJson('/api/accounts'),
      ]);
      if (!mounted) return;
      setState(() {
        _goals = (responses[0]['goals'] as List<dynamic>)
            .cast<Map<String, dynamic>>();
        _accounts = (responses[1]['accounts'] as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .where((account) => account['active'] != false)
            .toList();
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _addGoal() async {
    if (_accounts.isEmpty) {
      _showError('Add an active account before creating a goal.');
      return;
    }
    var nameInput = '';
    var targetInput = '';
    var monthlyInput = '';
    var accountId = _accounts.first['id'] as String;
    var targetDate = DateTime.now().add(const Duration(days: 90));
    final key = GlobalKey<FormState>();
    final payload = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add savings goal'),
          content: Form(
            key: key,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: nameInput,
                    decoration: const InputDecoration(labelText: 'Goal name'),
                    onChanged: (value) => nameInput = value,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a name.'
                        : null,
                  ),
                  TextFormField(
                    initialValue: targetInput,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'Target amount'),
                    onChanged: (value) => targetInput = value,
                    validator: (value) =>
                        (double.tryParse(value ?? '') ?? 0) <= 0
                            ? 'Enter a positive amount.'
                            : null,
                  ),
                  TextFormField(
                    initialValue: monthlyInput,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Monthly contribution',
                    ),
                    onChanged: (value) => monthlyInput = value,
                    validator: (value) =>
                        (double.tryParse(value ?? '') ?? 0) <= 0
                            ? 'Enter a positive amount.'
                            : null,
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: accountId,
                    decoration: const InputDecoration(labelText: 'Account'),
                    items: [
                      for (final account in _accounts)
                        DropdownMenuItem(
                          value: account['id'] as String,
                          child: Text(account['name'] as String),
                        ),
                    ],
                    onChanged: (value) => setDialogState(
                      () => accountId = value ?? accountId,
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Target date'),
                    subtitle: Text(DateFormat.yMMMd().format(targetDate)),
                    trailing: const Icon(Icons.calendar_today),
                    onTap: () async {
                      final selected = await showDatePicker(
                        context: context,
                        initialDate: targetDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2100),
                      );
                      if (selected != null) {
                        setDialogState(() => targetDate = selected);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!key.currentState!.validate()) return;
                Navigator.pop(context, {
                  'name': nameInput.trim(),
                  'account_id': accountId,
                  'target_amount': double.parse(targetInput),
                  'saved_amount': 0,
                  'monthly_contribution': double.parse(monthlyInput),
                  'target_date': DateFormat('yyyy-MM-dd').format(targetDate),
                  'status': 'active',
                });
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (payload == null) return;
    if (_number(payload['monthly_contribution']) >
        _number(payload['target_amount'])) {
      _showError('Monthly contribution cannot exceed the target amount.');
      return;
    }
    try {
      await widget.api.postJson('/api/goals', payload);
      await _load();
    } on Object catch (error) {
      if (mounted) _showError(error.toString());
    }
  }

  Future<void> _contribute(Map<String, dynamic> goal) async {
    var amountInput = _number(goal['monthly_contribution']).toString();
    final amount = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Contribute to ${goal['name']}'),
        content: TextField(
          onChanged: (value) => amountInput = value,
          decoration: const InputDecoration(labelText: 'Amount'),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              double.tryParse(amountInput),
            ),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (amount == null || amount <= 0) return;
    try {
      await widget.api.postJson(
        '/api/goals/${goal['id']}/contribute',
        {'amount': amount},
      );
      await _load();
    } on Object catch (error) {
      if (mounted) _showError(error.toString());
    }
  }

  Future<void> _delete(Map<String, dynamic> goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete goal?'),
        content: Text('Delete "${goal['name']}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.deleteJson('/api/goals/${goal['id']}');
      await _load();
    } on Object catch (error) {
      if (mounted) _showError(error.toString());
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return _loadingView();
    if (_error != null) return _errorView(_error!, _load);
    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.icon(
              onPressed: _addGoal,
              icon: const Icon(Icons.add),
              label: const Text('Add goal'),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: LayoutBuilder(
              builder: (context, constraints) => _responsiveFeatureList(
                width: constraints.maxWidth,
                itemCount: _goals.length,
                itemExtent: 180,
                emptyMessage: 'No savings goals yet.',
                itemBuilder: (context, index) {
                  final goal = _goals[index];
                  final saved = _number(goal['saved_amount']);
                  final target = _number(goal['target_amount']);
                  final progress = target <= 0
                      ? 0.0
                      : (saved / target).clamp(0, 1).toDouble();
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(goal['name'] as String? ?? ''),
                            subtitle: Text(
                              '${_money(saved)} of ${_money(target)} • '
                              'Target ${goal['target_date']}',
                            ),
                            trailing: PopupMenuButton<String>(
                              onSelected: (action) {
                                if (action == 'contribute') {
                                  _contribute(goal);
                                } else {
                                  _delete(goal);
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'contribute',
                                  child: Text('Add contribution'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete goal'),
                                ),
                              ],
                            ),
                          ),
                          LinearProgressIndicator(value: progress),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

extension _CategoriesScreenActions on _CategoriesScreenState {
  Future<void> _editCategory([Category? category]) async {
    var categoryName = category?.name ?? '';
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(category == null ? 'Add category' : 'Edit category'),
        content: TextField(
          onChanged: (value) => categoryName = value,
          autofocus: true,
          maxLength: 100,
          decoration: const InputDecoration(labelText: 'Category name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, categoryName.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    try {
      if (category == null) {
        await widget.api.postJson(
          '/api/categories',
          {'name': name, 'active': true},
        );
      } else {
        await widget.api.patchJson(
          '/api/categories/${category.id}',
          {'name': name},
        );
      }
      await _load();
    } on Object catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _deleteCategory(Category category) async {
    if (_usedCategories.contains(category.id)) {
      _showError(
        Exception(
            'This category is used by existing transactions and cannot be deleted.'),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete category?'),
        content: Text('Delete "${category.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.deleteJson('/api/categories/${category.id}');
      await _load();
    } on Object catch (error) {
      if (mounted) _showError(error);
    }
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error.toString())),
    );
  }
}

class PeopleScreen extends StatefulWidget {
  const PeopleScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _people = [];
  List<Map<String, dynamic>> _interactions = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final responses = await Future.wait([
        widget.api.getJson('/api/people'),
        widget.api.getJson('/api/debt-interactions'),
      ]);
      if (!mounted) return;
      setState(() {
        _people = (responses[0]['people'] as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .where((person) => person['active'] != false)
            .toList();
        _interactions = (responses[1]['interactions'] as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .toList();
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  int _balanceCentsFor(String personId) {
    var balanceCents = 0;
    for (final item in _interactions.where(
      (interaction) => interaction['person_id'] == personId,
    )) {
      final amountCents = (_number(item['amount']) * 100).round();
      switch (item['type']) {
        case 'owed_to_me':
        case 'payment_sent':
          balanceCents += amountCents;
        case 'payment_received':
        case 'i_owe':
          balanceCents -= amountCents;
      }
    }
    return balanceCents;
  }

  double _balanceFor(String personId) => _balanceCentsFor(personId) / 100;

  Future<void> _addPerson() async {
    var enteredName = '';
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add person'),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Name'),
          onChanged: (value) => enteredName = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, enteredName.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    try {
      final created = await widget.api.postJson(
        '/api/people',
        {'name': name, 'active': true},
      );
      final person = created['id'] != null
          ? created
          : created['person'] as Map<String, dynamic>;
      if (!mounted) return;
      setState(() => _people = [..._people, person]);
    } on Object catch (error) {
      if (mounted) _showError(error.toString());
    }
  }

  Future<void> _addInteraction(
    Map<String, dynamic> person, {
    required bool payment,
    required int balanceCents,
  }) async {
    var amountInput = '';
    var reasonInput = '';
    var interactionDate = DateTime.now();
    var type = balanceCents < 0 ? 'payment_sent' : 'payment_received';
    if (!payment) type = 'owed_to_me';
    final fields = await showDialog<(double, String, String, DateTime)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: Text(payment ? 'Record payment' : 'Add IOU'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Amount'),
                onChanged: (value) => amountInput = value,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Interaction date'),
                subtitle: Text(DateFormat.yMMMd().format(interactionDate)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final selected = await showDatePicker(
                    context: context,
                    initialDate: interactionDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (selected != null) {
                    updateDialog(() => interactionDate = selected);
                  }
                },
              ),
              if (!payment)
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Who owes?'),
                  items: const [
                    DropdownMenuItem(
                      value: 'owed_to_me',
                      child: Text('They owe me'),
                    ),
                    DropdownMenuItem(
                      value: 'i_owe',
                      child: Text('I owe them'),
                    ),
                  ],
                  onChanged: (value) =>
                      updateDialog(() => type = value ?? type),
                ),
              TextField(
                decoration: InputDecoration(
                  labelText: payment ? 'Note (optional)' : 'Reason',
                ),
                onChanged: (value) => reasonInput = value,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final amount = double.tryParse(amountInput) ?? 0;
                final amountCents = (amount * 100).round();
                if (!amount.isFinite || amount <= 0 || amountCents <= 0) {
                  _showError('Enter an amount greater than zero.');
                  return;
                }
                if (!payment && reasonInput.trim().isEmpty) {
                  _showError('Enter a reason for this IOU.');
                  return;
                }
                if (payment &&
                    (balanceCents == 0 || amountCents > balanceCents.abs())) {
                  _showError(
                    balanceCents == 0
                        ? 'There is no outstanding balance to pay.'
                        : 'Payment cannot exceed the outstanding balance.',
                  );
                  return;
                }
                Navigator.pop(
                  context,
                  (amount, type, reasonInput.trim(), interactionDate),
                );
              },
              child: Text(payment ? 'Record' : 'Save'),
            ),
          ],
        ),
      ),
    );
    if (fields == null) return;
    try {
      await widget.api.postJson(
        '/api/debt-interactions',
        {
          'person_id': person['id'],
          'interaction_date':
              '${DateFormat('yyyy-MM-dd').format(fields.$4)}T00:00:00',
          'amount': fields.$1,
          'type': fields.$2,
          'reason': fields.$3.isEmpty
              ? (fields.$2 == 'payment_received'
                  ? 'Payment received'
                  : 'Payment sent')
              : fields.$3,
        },
      );
      await _load();
    } on Object catch (error) {
      if (mounted) _showError(error.toString());
    }
  }

  ListTile _historyTile(Map<String, dynamic> entry) {
    final type = entry['type'] as String;
    final interactionDate = entry['interaction_date']?.toString() ?? '';
    final parsedDate = DateTime.tryParse(interactionDate);
    final dateLabel = parsedDate == null
        ? interactionDate.split('T').first
        : DateFormat.yMMMd().format(parsedDate);
    final reason = entry['reason'] as String?;
    final title = reason == null || reason.trim().isEmpty
        ? switch (type) {
            'owed_to_me' => 'They owe me',
            'i_owe' => 'I owe them',
            'payment_received' => 'Payment received',
            'payment_sent' => 'Payment sent',
            _ => 'Interaction',
          }
        : reason;

    return ListTile(
      leading: switch (type) {
        'payment_received' || 'payment_sent' =>
          const Icon(Icons.payments_outlined),
        'i_owe' => const Icon(Icons.call_made, color: Colors.red),
        'owed_to_me' => const Icon(Icons.call_received, color: Colors.green),
        _ => null,
      },
      title: Text(title),
      subtitle: Text(dateLabel),
      trailing: Text(_money(_number(entry['amount']))),
    );
  }

  void _showHistory(Map<String, dynamic> person) {
    final history = _interactions
        .where((item) => item['person_id'] == person['id'])
        .toList()
      ..sort(_compareDebtInteractions);
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              '${person['name']} history',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (history.isEmpty)
              const ListTile(title: Text('No interactions yet.')),
            for (final entry in history)
              _historyTile(entry),
          ],
        ),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return _loadingView();
    if (_error != null) return _errorView(_error!, _load);
    final net = _people.fold<double>(
        0, (sum, p) => sum + _balanceFor(p['id'] as String));
    final receivable = _people.fold<double>(
      0,
      (sum, p) =>
          sum + _balanceFor(p['id'] as String).clamp(0, double.infinity),
    );
    final payable = _people.fold<double>(
      0,
      (sum, p) =>
          sum + (-_balanceFor(p['id'] as String)).clamp(0, double.infinity),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final summaryLines = [
          _PeopleSummaryLine(
            label: 'Net position',
            amount: net,
            color: Colors.blue,
          ),
          _PeopleSummaryLine(
            label: 'Receivable',
            amount: receivable,
            color: Colors.green,
          ),
          _PeopleSummaryLine(
            label: 'Payable',
            amount: payable,
            color: Colors.red,
          ),
        ];
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Card(
                child: constraints.maxWidth >= 680
                    ? Row(
                        children: [
                          for (final line in summaryLines)
                            Expanded(child: line),
                        ],
                      )
                    : Column(children: summaryLines),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: FilledButton.icon(
                  onPressed: _addPerson,
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('Add person'),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                child: LayoutBuilder(
                  builder: (context, constraints) => _responsiveFeatureList(
                    width: constraints.maxWidth,
                    itemCount: _people.length,
                    itemExtent: 100,
                    emptyMessage: 'No people added yet.',
                    itemBuilder: (context, index) {
                      final person = _people[index];
                      final balanceCents =
                          _balanceCentsFor(person['id'] as String);
                      final balance = balanceCents / 100;
                      return Card(
                        child: ListTile(
                          onTap: () => _showHistory(person),
                          title: Text(person['name'] as String? ?? ''),
                          subtitle: Text(
                            balance >= 0
                                ? 'They owe you ${_money(balance)}'
                                : 'You owe them ${_money(-balance)}',
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (action) => _addInteraction(
                              person,
                              payment: action == 'payment',
                              balanceCents: balanceCents,
                            ),
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: 'debt',
                                child: Text('Add IOU'),
                              ),
                              PopupMenuItem(
                                value: 'payment',
                                child: Text('Record payment'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class BudgetsScreen extends StatefulWidget {
  const BudgetsScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  static const _storage = FlutterSecureStorage();
  static const _storageKey = 'saversstop_budgets';
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _budgets = [];
  List<Category> _categories = [];
  List<Transaction> _transactions = [];

  String get _month => DateFormat('yyyy-MM').format(DateTime.now());

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final stored = await _storage.read(key: _storageKey);
      final responses = await Future.wait([
        widget.api.getJson('/api/categories'),
        widget.api.getJson('/api/transactions'),
      ]);
      final categories = (responses[0]['categories'] as List<dynamic>)
          .map((item) => Category.fromJson(item as Map<String, dynamic>))
          .where((category) => category.active)
          .toList();
      final transactions = (responses[1]['transactions'] as List<dynamic>)
          .map((item) => Transaction.fromJson(item as Map<String, dynamic>))
          .toList();
      final budgets = stored == null
          ? <Map<String, dynamic>>[]
          : (jsonDecode(stored) as List<dynamic>).cast<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _transactions = transactions;
        _budgets = budgets;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _persist(List<Map<String, dynamic>> budgets) => _storage.write(
        key: _storageKey,
        value: jsonEncode(budgets),
      );

  Future<void> _addBudget() async {
    if (_categories.isEmpty) {
      _showError('Create an active category before adding a budget.');
      return;
    }
    var amountInput = '';
    var categoryId = _categories.first.id;
    final key = GlobalKey<FormState>();
    final budget = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add monthly budget'),
          content: Form(
            key: key,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: categoryId,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    for (final category in _categories)
                      DropdownMenuItem(
                        value: category.id,
                        child: Text(category.name),
                      ),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => categoryId = value ?? categoryId),
                ),
                TextFormField(
                  initialValue: amountInput,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Monthly limit'),
                  onChanged: (value) => amountInput = value,
                  validator: (value) => (double.tryParse(value ?? '') ?? 0) <= 0
                      ? 'Enter a positive amount.'
                      : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!key.currentState!.validate()) return;
                Navigator.pop(context, {
                  'category_id': categoryId,
                  'amount': double.parse(amountInput),
                });
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (budget == null) return;
    final updatedBudgets = _budgets
        .where(
          (item) =>
              item['month'] != _month || item['category_id'] != categoryId,
        )
        .toList()
      ..add({...budget, 'month': _month});
    try {
      await _persist(updatedBudgets);
      if (mounted) setState(() => _budgets = updatedBudgets);
    } on Object catch (error) {
      if (mounted) _showError('Could not save budget: $error');
    }
  }

  Future<void> _deleteBudget(Map<String, dynamic> budget) async {
    final updatedBudgets = _budgets.where((item) => item != budget).toList();
    try {
      await _persist(updatedBudgets);
      if (mounted) setState(() => _budgets = updatedBudgets);
    } on Object catch (error) {
      if (mounted) _showError('Could not save budget changes: $error');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return _loadingView();
    if (_error != null) return _errorView(_error!, _load);
    final budgets = _budgets.where((item) => item['month'] == _month).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${DateFormat.yMMMM().format(DateTime.now())} budgets',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              FilledButton.icon(
                onPressed: _addBudget,
                icon: const Icon(Icons.add),
                label: const Text('Add'),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Budgets are saved securely on this device. They do not sync across devices.',
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: LayoutBuilder(
              builder: (context, constraints) => _responsiveFeatureList(
                width: constraints.maxWidth,
                itemCount: budgets.length,
                itemExtent: 165,
                emptyMessage: 'No budgets for this month.',
                itemBuilder: (context, index) {
                  final budget = budgets[index];
                  final category = _categories
                      .where((item) => item.id == budget['category_id'])
                      .firstOrNull;
                  final spent = _transactions
                      .where((item) =>
                          item.type == 'sent' &&
                          item.transferId == null &&
                          item.categoryId == budget['category_id'] &&
                          DateFormat('yyyy-MM').format(item.transactionDate) ==
                              _month)
                      .fold<double>(
                        0,
                        (total, item) => total + item.amount,
                      );
                  final limit = _number(budget['amount']);
                  final progress = limit <= 0
                      ? 0.0
                      : (spent / limit).clamp(0, 1).toDouble();
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(category?.name ?? 'Category'),
                            subtitle: Text(
                              '${_money(spent)} spent of ${_money(limit)}',
                            ),
                            trailing: IconButton(
                              tooltip: 'Delete budget',
                              onPressed: () => _deleteBudget(budget),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ),
                          LinearProgressIndicator(
                            value: progress,
                            color: spent > limit ? Colors.red : null,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final double amount;
  final Color color;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          title: Text(label),
          trailing: Text(
            _money(amount),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
}

class _PeopleSummaryLine extends StatelessWidget {
  const _PeopleSummaryLine({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final double amount;
  final Color color;

  @override
  Widget build(BuildContext context) => ListTile(
        dense: true,
        title: Text(label),
        trailing: Text(
          _money(amount),
          style: TextStyle(color: color, fontWeight: FontWeight.w700),
        ),
      );
}
