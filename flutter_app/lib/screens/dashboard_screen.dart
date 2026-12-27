import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../api/api_client.dart';
import '../models/account.dart';
import '../models/transaction.dart';

final _currencyFormat = NumberFormat.currency(
  locale: 'en_IN',
  name: 'INR',
  symbol: '₹',
  decimalDigits: 2,
);
final _dateFormat = DateFormat('d MMM yyyy');

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.api,
  });

  final ApiClient api;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Account> _accounts = [];
  List<_RecentTransaction> _transactions = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        widget.api.getJson('/api/accounts'),
        widget.api.getJson('/api/transactions'),
      ]);
      final accounts = (results[0]['accounts'] as List<dynamic>)
          .map((item) => Account.fromJson(item as Map<String, dynamic>))
          .where((account) => account.active)
          .toList()
        ..sort((first, second) => first.name.compareTo(second.name));
      final transactions = (results[1]['transactions'] as List<dynamic>)
          .map((item) => Transaction.fromJson(item as Map<String, dynamic>))
          .toList();
      final recentTransactions = _buildRecentTransactions(transactions)
        ..sort(_compareRecentTransactions);

      if (!mounted) return;
      setState(() {
        _accounts = accounts;
        _transactions = recentTransactions.take(8).toList();
      });
    } on Exception catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  double get _netBalance =>
      _accounts.fold(0, (total, account) => total + account.currentBalance);

  List<_RecentTransaction> _buildRecentTransactions(
    List<Transaction> transactions,
  ) {
    final entries = <_RecentTransaction>[];
    final transfers = <String, List<Transaction>>{};

    for (final transaction in transactions) {
      final transferId = transaction.transferId;
      if (transferId == null) {
        entries.add(_RecentTransaction(transaction));
      } else {
        transfers.putIfAbsent(transferId, () => []).add(transaction);
      }
    }

    for (final group in transfers.values) {
      final sent = _firstOrNull(group.where((item) => item.type == 'sent'));
      final received =
          _firstOrNull(group.where((item) => item.type == 'received'));
      if (sent != null && received != null) {
        entries.add(_RecentTransaction(sent, transferIn: received));
      }
    }
    return entries;
  }

  int _compareRecentTransactions(
    _RecentTransaction first,
    _RecentTransaction second,
  ) {
    final dateResult = _dateKey(second.transaction.transactionDate)
        .compareTo(_dateKey(first.transaction.transactionDate));
    if (dateResult != 0) return dateResult;
    return (second.transaction.createdAt ?? second.transaction.transactionDate)
        .compareTo(
      first.transaction.createdAt ?? first.transaction.transactionDate,
    );
  }

  String _dateKey(DateTime value) {
    final date = value.toLocal();
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  String _accountName(String id) =>
      _firstOrNull(_accounts.where((account) => account.id == id))?.name ??
      'Unknown account';

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : _errorMessage != null
            ? _DashboardError(
                message: _errorMessage!,
                onRetry: _loadDashboard,
              )
            : RefreshIndicator(
                onRefresh: _loadDashboard,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 800;
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                      children: [
                        Text(
                          'Your money',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Balances across your active accounts.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 20),
                        _BalanceCard(
                          balance: _netBalance,
                          accountCount: _accounts.length,
                        ),
                        const SizedBox(height: 28),
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _accountsSection(context)),
                              const SizedBox(width: 24),
                              Expanded(
                                child: _recentTransactionsSection(context),
                              ),
                            ],
                          )
                        else ...[
                          _accountsSection(context),
                          const SizedBox(height: 24),
                          _recentTransactionsSection(context),
                        ],
                      ],
                    );
                  },
                ),
              );
  }

  Widget _accountsSection(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeading(
            title: 'Accounts',
            trailing: '${_accounts.length}',
          ),
          const SizedBox(height: 10),
          if (_accounts.isEmpty)
            const _EmptySection(message: 'No active accounts yet.')
          else
            ..._accounts.map(
              (account) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.account_balance_wallet),
                  ),
                  title: Text(account.name),
                  subtitle: account.classification == null
                      ? null
                      : Text(account.classification!),
                  trailing: Text(
                    _currencyFormat.format(account.currentBalance),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
        ],
      );

  Widget _recentTransactionsSection(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionHeading(title: 'Recent transactions'),
          const SizedBox(height: 10),
          if (_transactions.isEmpty)
            const _EmptySection(
              message: 'No transactions have been recorded yet.',
            )
          else
            ..._transactions.map(
              (entry) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  leading: _RecentTransactionIcon(
                    transaction: entry.transaction,
                    isTransfer: entry.isTransfer,
                  ),
                  title: Text(
                    entry.isTransfer
                        ? '${_accountName(entry.transaction.accountId)} '
                            '→ ${_accountName(entry.transferIn!.accountId)}'
                        : entry.transaction.reason?.isNotEmpty == true
                            ? entry.transaction.reason!
                            : 'Transaction',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  subtitle: Text(
                    '${entry.isTransfer ? 'Self transfer · ' : ''}'
                    '${_dateFormat.format(entry.transaction.transactionDate.toLocal())}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  trailing: Text(
                    '${entry.isTransfer ? '' : entry.transaction.type == 'received' ? '+' : '-'}'
                    '${_currencyFormat.format(entry.transaction.amount)}',
                    style: TextStyle(
                      color: entry.isTransfer
                          ? Theme.of(context).colorScheme.onSurface
                          : entry.transaction.type == 'received'
                              ? Colors.green.shade700
                              : Colors.orange.shade800,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
}

class _RecentTransaction {
  const _RecentTransaction(this.transaction, {this.transferIn});

  final Transaction transaction;
  final Transaction? transferIn;

  bool get isTransfer => transferIn != null;
}

T? _firstOrNull<T>(Iterable<T> values) => values.isEmpty ? null : values.first;

class _RecentTransactionIcon extends StatelessWidget {
  const _RecentTransactionIcon({
    required this.transaction,
    required this.isTransfer,
  });

  final Transaction transaction;
  final bool isTransfer;

  @override
  Widget build(BuildContext context) {
    final received = transaction.type == 'received';
    final color = isTransfer
        ? Theme.of(context).colorScheme.primary
        : received
            ? Colors.green.shade700
            : Colors.orange.shade800;
    return CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.1),
      child: Icon(
        isTransfer
            ? Icons.swap_horiz
            : received
                ? Icons.south_west
                : Icons.north_east,
        color: color,
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.balance,
    required this.accountCount,
  });

  final double balance;
  final int accountCount;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Net balance',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              _currencyFormat.format(balance),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Across $accountCount active ${accountCount == 1 ? 'account' : 'accounts'}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
        ),
        if (trailing != null)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(trailing!, style: Theme.of(context).textTheme.bodyMedium),
              ),
      ],
    );
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Text(message),
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
