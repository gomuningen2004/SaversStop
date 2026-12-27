import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../api/api_client.dart';
import '../models/account.dart';

final _accountCurrency = NumberFormat.currency(
  locale: 'en_IN',
  name: 'INR',
  symbol: '₹',
  decimalDigits: 2,
);

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  List<Account> _accounts = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await widget.api.getJson('/api/accounts');
      final accounts = (response['accounts'] as List<dynamic>)
          .map((item) => Account.fromJson(item as Map<String, dynamic>))
          .where((account) => account.active)
          .toList()
        ..sort((first, second) => first.name.compareTo(second.name));

      if (!mounted) return;
      setState(() => _accounts = accounts);
    } on Exception catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Account> _byClassification(String classification) => _accounts
      .where((account) => account.classification == classification)
      .toList();

  double _total(List<Account> accounts, {bool absolute = false}) =>
      accounts.fold<double>(
        0,
        (total, account) =>
            total +
            (absolute ? account.currentBalance.abs() : account.currentBalance),
      );

  @override
  Widget build(BuildContext context) {
    final assets = _byClassification('asset');
    final liabilities = _byClassification('liability');
    final totalAssets = _total(assets);
    final totalLiabilities = _total(liabilities, absolute: true);

    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : _errorMessage != null
            ? _ScreenError(message: _errorMessage!, onRetry: _loadAccounts)
            : RefreshIndicator(
                onRefresh: _loadAccounts,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 800;
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                      children: [
                        Text(
                          'Accounts',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Manage where your money is and what you owe.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 18),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Net worth',
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _accountCurrency.format(
                                    totalAssets - totalLiabilities,
                                  ),
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Assets ${_accountCurrency.format(totalAssets)}  ·  Liabilities ${_accountCurrency.format(totalLiabilities)}',
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _AccountSection(
                                  title: 'Assets',
                                  subtitle: 'Money and things you own.',
                                  accounts: assets,
                                  emptyMessage: 'No asset accounts.',
                                ),
                              ),
                              const SizedBox(width: 24),
                              Expanded(
                                child: _AccountSection(
                                  title: 'Liabilities',
                                  subtitle: 'Money you owe.',
                                  accounts: liabilities,
                                  emptyMessage: 'No liabilities.',
                                ),
                              ),
                            ],
                          )
                        else ...[
                          _AccountSection(
                            title: 'Assets',
                            subtitle: 'Money and things you own.',
                            accounts: assets,
                            emptyMessage: 'No asset accounts.',
                          ),
                          const SizedBox(height: 18),
                          _AccountSection(
                            title: 'Liabilities',
                            subtitle: 'Money you owe.',
                            accounts: liabilities,
                            emptyMessage: 'No liabilities.',
                          ),
                        ],
                      ],
                    );
                  },
                ),
              );
  }
}

class _AccountSection extends StatelessWidget {
  const _AccountSection({
    required this.title,
    required this.subtitle,
    required this.accounts,
    required this.emptyMessage,
  });

  final String title;
  final String subtitle;
  final List<Account> accounts;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 10),
        if (accounts.isEmpty)
          Card(
            child: ListTile(
              title: Text(emptyMessage),
              textColor: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        else
          ...accounts.map(
            (account) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.account_balance_wallet_outlined),
                ),
                title: Text(account.name),
                subtitle: Text(account.classification ?? 'Account'),
                trailing: Text(
                  _accountCurrency.format(account.currentBalance),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ScreenError extends StatelessWidget {
  const _ScreenError({required this.message, required this.onRetry});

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
