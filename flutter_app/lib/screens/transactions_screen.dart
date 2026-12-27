import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../api/api_client.dart';
import '../models/account.dart';
import '../models/category.dart';
import '../models/transaction.dart';

final _transactionCurrency = NumberFormat.currency(
  locale: 'en_IN',
  name: 'INR',
  symbol: '₹',
  decimalDigits: 2,
);
final _transactionDateFormat = DateFormat('d MMM yyyy');
const _pageSize = 10;

T? _firstOrNull<T>(Iterable<T> values) => values.isEmpty ? null : values.first;

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  List<Transaction> _transactions = [];
  List<Account> _accounts = [];
  List<Category> _categories = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _dateRange = 'This year';
  String _selectedAccount = 'all';
  String _selectedCategory = 'all';
  String _customStartDate = '';
  String _customEndDate = '';
  int _transactionPage = 1;
  int _transferPage = 1;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final responses = await Future.wait([
        widget.api.getJson('/api/transactions'),
        widget.api.getJson('/api/accounts'),
        widget.api.getJson('/api/categories'),
      ]);
      final transactions = (responses[0]['transactions'] as List<dynamic>)
          .map((item) => Transaction.fromJson(item as Map<String, dynamic>))
          .toList()
        ..sort(_compareTransactions);
      final accounts = (responses[1]['accounts'] as List<dynamic>)
          .map((item) => Account.fromJson(item as Map<String, dynamic>))
          .where((account) => account.active)
          .toList();
      final categories = (responses[2]['categories'] as List<dynamic>)
          .map((item) => Category.fromJson(item as Map<String, dynamic>))
          .where((category) => category.active)
          .toList();

      if (!mounted) return;
      setState(() {
        _resetPages();
        _transactions = transactions;
        _accounts = accounts;
        _categories = categories;
        if (_selectedAccount != 'all' &&
            !accounts.any((account) => account.id == _selectedAccount)) {
          _selectedAccount = 'all';
        }
        if (_selectedCategory != 'all' &&
            !categories.any((category) => category.id == _selectedCategory)) {
          _selectedCategory = 'all';
        }
      });
    } on Exception catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  int _compareTransactions(Transaction first, Transaction second) {
    final dateResult = _dateKey(second.transactionDate)
        .compareTo(_dateKey(first.transactionDate));
    if (dateResult != 0) return dateResult;
    return (second.createdAt ?? second.transactionDate)
        .compareTo(first.createdAt ?? first.transactionDate);
  }

  String _dateKey(DateTime value) {
    final date = value.toLocal();
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  List<Transaction> get _dateFilteredTransactions {
    final now = DateTime.now();
    final today = _dateKey(now);
    String? start;
    String? end;

    switch (_dateRange) {
      case 'This month':
        start = _dateKey(DateTime(now.year, now.month));
        end = today;
      case 'This year':
        start = '${now.year.toString().padLeft(4, '0')}-01-01';
        end = today;
      case 'Previous year':
        final previousYear = now.year - 1;
        start = '${previousYear.toString().padLeft(4, '0')}-01-01';
        end = '${previousYear.toString().padLeft(4, '0')}-12-31';
      case 'Custom range':
        start = _customStartDate;
        end = _customEndDate;
      case 'All time':
        return _transactions;
    }

    final startDate = start;
    final endDate = end;
    if (startDate == null ||
        endDate == null ||
        startDate.isEmpty ||
        endDate.isEmpty ||
        startDate.compareTo(endDate) > 0) {
      return [];
    }
    return _transactions.where((item) {
      final date = _dateKey(item.transactionDate);
      return date.compareTo(startDate) >= 0 && date.compareTo(endDate) <= 0;
    }).toList();
  }

  void _resetPages() {
    _transactionPage = 1;
    _transferPage = 1;
  }

  List<T> _pageItems<T>(List<T> items, int page) =>
      items.skip((page - 1) * _pageSize).take(_pageSize).toList();

  int _totalPages(int count) =>
      count == 0 ? 1 : (count + _pageSize - 1) ~/ _pageSize;

  Future<void> _pickCustomDate({required bool isStart}) async {
    final current = isStart ? _customStartDate : _customEndDate;
    final parsed = DateTime.tryParse(current);
    final selected = await showDatePicker(
      context: context,
      initialDate: parsed ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (selected == null) return;
    setState(() {
      final dateKey = _dateKey(selected);
      if (isStart) {
        _customStartDate = dateKey;
      } else {
        _customEndDate = dateKey;
      }
      _resetPages();
    });
  }

  List<Transaction> get _regularTransactions => _dateFilteredTransactions
      .where(
        (item) =>
            item.transferId == null &&
            (_selectedAccount == 'all' || item.accountId == _selectedAccount) &&
            (_selectedCategory == 'all' ||
                item.categoryId == _selectedCategory),
      )
      .toList();

  List<_TransferEntry> get _transfers {
    if (_selectedCategory != 'all') return [];
    final groups = <String, List<Transaction>>{};
    for (final transaction in _dateFilteredTransactions) {
      final id = transaction.transferId;
      if (id != null) {
        groups.putIfAbsent(id, () => []).add(transaction);
      }
    }

    final transfers = <_TransferEntry>[];
    for (final group in groups.values) {
      final sent = _firstOrNull(group.where((item) => item.type == 'sent'));
      final received =
          _firstOrNull(group.where((item) => item.type == 'received'));
      if (sent == null || received == null) continue;
      if (_selectedAccount != 'all' &&
          sent.accountId != _selectedAccount &&
          received.accountId != _selectedAccount) {
        continue;
      }
      transfers.add(_TransferEntry(sent: sent, received: received));
    }
    transfers.sort(
      (first, second) => _compareTransactions(first.sent, second.sent),
    );
    return transfers;
  }

  String _accountName(String id) =>
      _firstOrNull(_accounts.where((account) => account.id == id))?.name ??
      'Unknown account';

  String _categoryName(String? id) =>
      _firstOrNull(_categories.where((category) => category.id == id))?.name ??
      'Uncategorized';

  Future<void> _openAddSheet() async {
    if (_accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add an active account first.')),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.94,
        child: _AddTransactionSheet(
          api: widget.api,
          accounts: _accounts,
          categories: _categories,
          onSaved: _loadTransactions,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return _TransactionsError(
        message: _errorMessage!,
        onRetry: _loadTransactions,
      );
    }

    final regularTransactions = _regularTransactions;
    final transfers = _transfers;
    final visibleTransactions = _pageItems(
      regularTransactions,
      _transactionPage,
    );
    final visibleTransfers = _pageItems(transfers, _transferPage);
    Widget transactionsSection() => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionTitle(
              title: 'Transactions',
              count: regularTransactions.length,
            ),
            const SizedBox(height: 8),
            if (regularTransactions.isEmpty)
              const _EmptyTransactions(
                message: 'No transactions match these filters.',
              )
            else
              ..._groupByDate<Transaction>(
                visibleTransactions,
                (transaction) => transaction.transactionDate,
                _buildTransactionCard,
              ),
            if (regularTransactions.isNotEmpty)
              _Pagination(
                key: const ValueKey('transactions-pagination'),
                page: _transactionPage,
                totalPages: _totalPages(regularTransactions.length),
                onPageChanged: (page) =>
                    setState(() => _transactionPage = page),
              ),
          ],
        );
    Widget transfersSection() => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionTitle(title: 'Self transfers', count: transfers.length),
            const SizedBox(height: 8),
            ..._groupByDate<_TransferEntry>(
              visibleTransfers,
              (transfer) => transfer.sent.transactionDate,
              _buildTransferCard,
            ),
            _Pagination(
              key: const ValueKey('transfers-pagination'),
              page: _transferPage,
              totalPages: _totalPages(transfers.length),
              onPageChanged: (page) => setState(() => _transferPage = page),
            ),
          ],
        );
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddSheet,
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadTransactions,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 1000 &&
                transfers.isNotEmpty;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
              children: [
                Text(
                  'Transactions',
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'View your income, expenses and transfers.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 18),
                _buildFilters(context),
                const SizedBox(height: 24),
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: transactionsSection()),
                      const SizedBox(width: 24),
                      Expanded(child: transfersSection()),
                    ],
                  )
                else ...[
                  transactionsSection(),
                  if (transfers.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    transfersSection(),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _groupByDate<T>(
    List<T> entries,
    DateTime Function(T entry) dateOf,
    Widget Function(T entry) buildCard,
  ) {
    final children = <Widget>[];
    String? lastDate;
    for (final entry in entries) {
      final date = dateOf(entry);
      final key = _dateKey(date);
      if (key != lastDate) {
        children.add(_TransactionDateHeader(date: date));
        lastDate = key;
      }
      children.add(buildCard(entry));
    }
    return children;
  }

  Widget _buildFilters(BuildContext context) {
    Widget dateRangeFilter() => DropdownButtonFormField<String>(
          initialValue: _dateRange,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Date range',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(value: 'This month', child: Text('This month')),
            DropdownMenuItem(value: 'This year', child: Text('This year')),
            DropdownMenuItem(
              value: 'Previous year',
              child: Text('Previous year'),
            ),
            DropdownMenuItem(value: 'All time', child: Text('All time')),
            DropdownMenuItem(value: 'Custom range', child: Text('Custom range')),
          ],
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              _dateRange = value;
              _resetPages();
            });
          },
        );

    Widget accountFilter() => DropdownButtonFormField<String>(
          initialValue: _selectedAccount,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Account',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: [
            const DropdownMenuItem(value: 'all', child: Text('All accounts')),
            ..._accounts.map(
              (account) => DropdownMenuItem(
                value: account.id,
                child: Text(account.name, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              _selectedAccount = value;
              _resetPages();
            });
          },
        );

    Widget categoryFilter() => DropdownButtonFormField<String>(
          initialValue: _selectedCategory,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Category',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: [
            const DropdownMenuItem(
              value: 'all',
              child: Text('All categories'),
            ),
            ..._categories.map(
              (category) => DropdownMenuItem(
                value: category.id,
                child: Text(category.name, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              _selectedCategory = value;
              _resetPages();
            });
          },
        );

    final hasFilters = _dateRange != 'This year' ||
        _selectedAccount != 'all' ||
        _selectedCategory != 'all' ||
        _customStartDate.isNotEmpty ||
        _customEndDate.isNotEmpty;
    void resetFilters() {
      setState(() {
        _dateRange = 'This year';
        _selectedAccount = 'all';
        _selectedCategory = 'all';
        _customStartDate = '';
        _customEndDate = '';
        _resetPages();
      });
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                if (isWide)
                  Row(
                    children: [
                      Expanded(child: dateRangeFilter()),
                      const SizedBox(width: 12),
                      Expanded(child: accountFilter()),
                      const SizedBox(width: 12),
                      Expanded(child: categoryFilter()),
                      if (hasFilters)
                        IconButton(
                          tooltip: 'Reset filters',
                          onPressed: resetFilters,
                          icon: const Icon(Icons.restart_alt),
                        ),
                    ],
                  )
                else ...[
                  Row(
                    children: [
                      Expanded(child: dateRangeFilter()),
                      if (hasFilters)
                        IconButton(
                          tooltip: 'Reset filters',
                          onPressed: resetFilters,
                          icon: const Icon(Icons.restart_alt),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  accountFilter(),
                  const SizedBox(height: 10),
                  categoryFilter(),
                ],
                if (_dateRange == 'Custom range') ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _pickCustomDate(isStart: true),
                          child: Text(
                            _customStartDate.isEmpty
                                ? 'From date'
                                : 'From ${_transactionDateFormat.format(DateTime.parse(_customStartDate))}',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _pickCustomDate(isStart: false),
                          child: Text(
                            _customEndDate.isEmpty
                                ? 'To date'
                                : 'To ${_transactionDateFormat.format(DateTime.parse(_customEndDate))}',
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_customStartDate.isNotEmpty &&
                      _customEndDate.isNotEmpty &&
                      _customStartDate.compareTo(_customEndDate) > 0)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'The start date cannot be after the end date.',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTransactionCard(Transaction transaction) {
    final received = transaction.type == 'received';
    final color = received ? Colors.green : Colors.red;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.1),
          child: Icon(
            received ? Icons.south_west : Icons.north_east,
            color: color,
          ),
        ),
        title: Text(
          transaction.reason?.isNotEmpty == true
              ? transaction.reason!
              : 'Transaction',
        ),
        subtitle: Text(
          '${_categoryName(transaction.categoryId)} · ${_accountName(transaction.accountId)}',
        ),
        trailing: Text(
          '${received ? '+' : '-'}${_transactionCurrency.format(transaction.amount)}',
          style: TextStyle(color: color, fontWeight: FontWeight.w700),
          textAlign: TextAlign.end,
        ),
      ),
    );
  }

  Widget _buildTransferCard(_TransferEntry transfer) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: const CircleAvatar(
            child: Icon(Icons.swap_horiz),
          ),
          title: Text(
            '${_accountName(transfer.sent.accountId)} → '
            '${_accountName(transfer.received.accountId)}',
          ),
          subtitle: const Text('Self transfer'),
          trailing: Text(
            _transactionCurrency.format(transfer.sent.amount),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      );
}

class _TransactionDateHeader extends StatelessWidget {
  const _TransactionDateHeader({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
        child: Text(
          _transactionDateFormat.format(date.toLocal()),
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
      );
}

class _TransferEntry {
  const _TransferEntry({required this.sent, required this.received});

  final Transaction sent;
  final Transaction received;
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text('$count', style: Theme.of(context).textTheme.bodyMedium),
        ],
      );
}

class _Pagination extends StatelessWidget {
  const _Pagination({
    super.key,
    required this.page,
    required this.totalPages,
    required this.onPageChanged,
  });

  final int page;
  final int totalPages;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Previous page',
              onPressed: page > 1 ? () => onPageChanged(page - 1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Text('Page $page of $totalPages'),
            IconButton(
              tooltip: 'Next page',
              onPressed:
                  page < totalPages ? () => onPageChanged(page + 1) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      );
}

class _EmptyTransactions extends StatelessWidget {
  const _EmptyTransactions({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Text(message),
        ),
      );
}

class _TransactionsError extends StatelessWidget {
  const _TransactionsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 14),
              FilledButton.tonal(
                onPressed: onRetry,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
}

class _AddTransactionSheet extends StatefulWidget {
  const _AddTransactionSheet({
    required this.api,
    required this.accounts,
    required this.categories,
    required this.onSaved,
  });

  final ApiClient api;
  final List<Account> accounts;
  final List<Category> categories;
  final Future<void> Function() onSaved;

  @override
  State<_AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<_AddTransactionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  final _amountController = TextEditingController();

  late String _accountId;
  late String _fromAccountId;
  late String _toAccountId;
  String? _categoryId;
  String _type = 'sent';
  String _mode = 'Transaction';
  DateTime _date = DateTime.now();
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _accountId = widget.accounts.first.id;
    _fromAccountId = widget.accounts.first.id;
    _toAccountId = widget.accounts.length > 1 ? widget.accounts[1].id : '';
    _categoryId = widget.categories.isEmpty ? null : widget.categories.first.id;
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (date != null) setState(() => _date = date);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSubmitting) return;

    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      setState(() => _errorMessage = 'Enter an amount greater than zero.');
      return;
    }
    if (_mode == 'Self transfer' &&
        (_toAccountId.isEmpty || _fromAccountId == _toAccountId)) {
      setState(() => _errorMessage = 'Choose two different accounts.');
      return;
    }
    if (_mode == 'Transaction' && _categoryId == null) {
      setState(() =>
          _errorMessage = 'Add a category before creating a transaction.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final timestamp =
        DateTime(_date.year, _date.month, _date.day).toIso8601String();
    try {
      if (_mode == 'Transaction') {
        await widget.api.postJson('/api/transactions', {
          'transaction_date': timestamp,
          'reason': _reasonController.text.trim(),
          'category_id': _categoryId,
          'account_id': _accountId,
          'amount': amount,
          'type': _type,
        });
      } else {
        await widget.api.postJson('/api/transfers', {
          'transfer_date': timestamp,
          'source_account_id': _fromAccountId,
          'destination_account_id': _toAccountId,
          'amount': amount,
          'reason': null,
        });
      }
      await widget.onSaved();
      if (mounted) Navigator.of(context).pop();
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = error.toString();
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTransfer = _mode == 'Self transfer';
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: ListView(
          children: [
            Text(
              'Add transaction',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _mode,
              decoration: const InputDecoration(
                labelText: 'Type',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Transaction',
                  child: Text('Income or expense'),
                ),
                DropdownMenuItem(
                  value: 'Self transfer',
                  child: Text('Move between accounts'),
                ),
              ],
              onChanged: _isSubmitting
                  ? null
                  : (value) => setState(() => _mode = value ?? 'Transaction'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _isSubmitting ? null : _pickDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(_transactionDateFormat.format(_date)),
            ),
            const SizedBox(height: 12),
            if (isTransfer) ...[
              DropdownButtonFormField<String>(
                initialValue: _fromAccountId,
                decoration: const InputDecoration(
                  labelText: 'From account',
                  border: OutlineInputBorder(),
                ),
                items: widget.accounts
                    .map(
                      (account) => DropdownMenuItem(
                        value: account.id,
                        child: Text(account.name),
                      ),
                    )
                    .toList(),
                onChanged: _isSubmitting
                    ? null
                    : (value) => setState(() => _fromAccountId = value ?? ''),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _toAccountId.isEmpty ? null : _toAccountId,
                decoration: const InputDecoration(
                  labelText: 'To account',
                  border: OutlineInputBorder(),
                ),
                items: widget.accounts
                    .map(
                      (account) => DropdownMenuItem(
                        value: account.id,
                        child: Text(account.name),
                      ),
                    )
                    .toList(),
                validator: (value) =>
                    value == null ? 'Select a destination account.' : null,
                onChanged: _isSubmitting
                    ? null
                    : (value) => setState(() => _toAccountId = value ?? ''),
              ),
            ] else ...[
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: 'Direction',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'sent', child: Text('Expense')),
                  DropdownMenuItem(value: 'received', child: Text('Income')),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (value) => setState(() => _type = value ?? 'sent'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _reasonController,
                decoration: const InputDecoration(
                  labelText: 'Reason',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.sentences,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a reason.'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _categoryId,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: widget.categories
                    .map(
                      (category) => DropdownMenuItem(
                        value: category.id,
                        child: Text(category.name),
                      ),
                    )
                    .toList(),
                onChanged: _isSubmitting
                    ? null
                    : (value) => setState(() => _categoryId = value),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _accountId,
                decoration: const InputDecoration(
                  labelText: 'Account',
                  border: OutlineInputBorder(),
                ),
                items: widget.accounts
                    .map(
                      (account) => DropdownMenuItem(
                        value: account.id,
                        child: Text(account.name),
                      ),
                    )
                    .toList(),
                onChanged: _isSubmitting
                    ? null
                    : (value) => setState(() => _accountId = value ?? ''),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _amountController,
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixText: '₹ ',
                border: OutlineInputBorder(),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (value) {
                final amount = double.tryParse(value?.trim() ?? '');
                return amount == null || amount <= 0
                    ? 'Enter an amount greater than zero.'
                    : null;
              },
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _isSubmitting ? null : _submit,
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(isTransfer ? 'Add transfer' : 'Add transaction'),
            ),
          ],
        ),
      ),
    );
  }
}
