import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/finance_transaction.dart';
import '../../providers/finance_provider.dart';
import '../../providers/view_status.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/feedback.dart';
import '../../widgets/state_views.dart';
import 'transaction_form_screen.dart';

class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  Future<void> _openForm(BuildContext context, {FinanceTransaction? txn}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TransactionFormScreen(transaction: txn),
      ),
    );
  }

  Future<void> _delete(BuildContext context, FinanceTransaction txn) async {
    final bool ok = await confirmDialog(
      context,
      title: 'Delete entry?',
      message: 'This will remove the ${txn.type.label.toLowerCase()} and '
          'recalculate your balance.',
    );
    if (!ok || !context.mounted) return;
    try {
      await context.read<FinanceProvider>().deleteTransaction(txn.id);
      if (context.mounted) showSnack(context, 'Entry deleted');
    } on DataException catch (e) {
      if (context.mounted) showSnack(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final FinanceProvider finance = context.watch<FinanceProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Money')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Add entry'),
      ),
      body: RefreshIndicator(
        onRefresh: () => finance.load(),
        child: _body(context, finance),
      ),
    );
  }

  Widget _body(BuildContext context, FinanceProvider finance) {
    switch (finance.status) {
      case ViewStatus.loading:
      case ViewStatus.initial:
        return const LoadingView();
      case ViewStatus.error:
        return ListView(
          children: <Widget>[
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.7,
              child: ErrorView(
                message: finance.errorMessage ?? 'Could not load your money.',
                onRetry: () => finance.load(),
              ),
            ),
          ],
        );
      case ViewStatus.ready:
        final List<FinanceTransaction> txns = finance.recent(limit: 500);
        if (txns.isEmpty) {
          return ListView(
            children: <Widget>[
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.7,
                child: EmptyView(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'No transactions yet',
                  message: 'Add expenses, withdrawals or adjustments to track '
                      'your balance. Salary is credited from the dashboard.',
                  actionLabel: 'Add entry',
                  onAction: () => _openForm(context),
                ),
              ),
            ],
          );
        }
        final String currency = finance.settings.baseCurrency;
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.md, AppSpacing.md, 96),
          itemCount: txns.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (BuildContext context, int i) => _TransactionTile(
            txn: txns[i],
            currency: currency,
            onEdit: txns[i].type == TransactionType.incomeCredit
                ? null
                : () => _openForm(context, txn: txns[i]),
            onDelete: () => _delete(context, txns[i]),
          ),
        );
    }
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.txn,
    required this.currency,
    required this.onEdit,
    required this.onDelete,
  });

  final FinanceTransaction txn;
  final String currency;
  final VoidCallback? onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isCredit = txn.signedAmount >= 0;
    final Color amountColor =
        isCredit ? const Color(0xFF22C55E) : theme.colorScheme.error;
    final String sign = isCredit ? '+' : '−';

    return Card(
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: <Widget>[
              CircleAvatar(
                backgroundColor: amountColor.withValues(alpha: 0.15),
                child: Icon(_iconFor(txn.type), color: amountColor, size: 20),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      txn.category,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${txn.type.label} · ${Formatters.date(txn.date)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '$sign${Formatters.display(txn.amount.abs(), currency)}',
                style: theme.textTheme.titleSmall
                    ?.copyWith(color: amountColor, fontWeight: FontWeight.w700),
              ),
              PopupMenuButton<String>(
                onSelected: (String v) => v == 'edit' ? onEdit?.call() : onDelete(),
                itemBuilder: (_) => <PopupMenuEntry<String>>[
                  if (onEdit != null)
                    const PopupMenuItem<String>(
                        value: 'edit', child: Text('Edit')),
                  const PopupMenuItem<String>(
                      value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconFor(TransactionType type) => switch (type) {
        TransactionType.incomeCredit => Icons.savings_outlined,
        TransactionType.expense => Icons.shopping_bag_outlined,
        TransactionType.withdrawal => Icons.account_balance_outlined,
        TransactionType.adjustment => Icons.tune_outlined,
      };
}
