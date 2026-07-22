import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/status_badge.dart';
import '../../settings/providers/settings_provider.dart';
import '../providers/transactions_provider.dart';
import 'transaction_form_screen.dart';

class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(transactionsProvider);
    final filters = ref.watch(transactionFiltersProvider);
    final settingsState = ref.watch(settingsProvider);
    final sym = settingsState.whenOrNull(data: (s) => s.currencySymbol) ?? '\$';

    return Scaffold(
      body: Column(
        children: [
          _FilterBar(filters: filters, ref: ref),
          Expanded(
            child: state.when(
              loading: () => const LoadingWidget(message: 'Loading transactions...'),
              error: (error, _) => AppErrorWidget(
                message: error.toString(),
                onRetry: () => ref.read(transactionsProvider.notifier).refresh(),
              ),
              data: (txns) {
                if (txns.isEmpty) {
                  return const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No transactions',
                    subtitle: 'Add your first transaction to start tracking.',
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => ref.read(transactionsProvider.notifier).refresh(),
                  color: AppColors.primary,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                    itemCount: txns.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final t = txns[index];
                      return _TransactionTile(
                        transaction: t,
                        symbol: sym,
                        onEdit: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => TransactionFormScreen(transaction: t),
                            ),
                          );
                        },
                        onDelete: () => _confirmDelete(context, ref, t),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const TransactionFormScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  void _confirmDelete(
      BuildContext context, WidgetRef ref, transaction) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: const Text(
            'Delete this transaction? The balance will be recalculated.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref
                  .read(transactionsProvider.notifier)
                  .deleteTransaction(transaction.id);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.loss),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final TransactionFilters filters;
  final WidgetRef ref;

  const _FilterBar({required this.filters, required this.ref});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _FilterChip(
              label: filters.type?.isNotEmpty == true
                  ? Formatters.typeLabel(filters.type!)
                  : 'All types',
              active: filters.type?.isNotEmpty == true,
              onTap: () => _showTypeFilter(context),
            ),
            const SizedBox(width: 8),
            _FilterChip(
              label: filters.month?.isNotEmpty == true
                  ? Formatters.monthName(int.parse(filters.month!))
                  : 'All months',
              active: filters.month?.isNotEmpty == true,
              onTap: () => _showMonthFilter(context),
            ),
            const SizedBox(width: 8),
            _FilterChip(
              label: filters.year?.isNotEmpty == true
                  ? filters.year!
                  : 'All years',
              active: filters.year?.isNotEmpty == true,
              onTap: () => _showYearFilter(context),
            ),
            if (filters.type?.isNotEmpty == true ||
                filters.month?.isNotEmpty == true ||
                filters.year?.isNotEmpty == true) ...[
              const SizedBox(width: 8),
              ActionChip(
                label: const Text('Clear', style: TextStyle(fontSize: 12)),
                onPressed: () {
                  ref.read(transactionFiltersProvider.notifier).state =
                      const TransactionFilters();
                  ref.read(transactionsProvider.notifier).refresh();
                },
                backgroundColor: AppColors.loss.withOpacity(0.15),
                side: BorderSide.none,
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showTypeFilter(BuildContext context) {
    final types = ['', 'expense', 'withdrawal', 'income_credit', 'adjustment'];
    final labels = ['All types', 'Expense', 'Withdrawal', 'Income Credit', 'Adjustment'];
    showModalBottomSheet(
      context: context,
      builder: (ctx) => ListView.builder(
        shrinkWrap: true,
        itemCount: types.length,
        itemBuilder: (_, i) => ListTile(
          title: Text(labels[i]),
          selected: filters.type == types[i] ||
              (filters.type == null && types[i].isEmpty),
          onTap: () {
            Navigator.pop(ctx);
            ref.read(transactionFiltersProvider.notifier).state =
                filters.copyWith(type: types[i]);
            ref.read(transactionsProvider.notifier).refresh();
          },
        ),
      ),
    );
  }

  void _showMonthFilter(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => ListView.builder(
        shrinkWrap: true,
        itemCount: 13,
        itemBuilder: (_, i) {
          if (i == 0) {
            return ListTile(
              title: const Text('All months'),
              selected: filters.month == null || filters.month!.isEmpty,
              onTap: () {
                Navigator.pop(ctx);
                ref.read(transactionFiltersProvider.notifier).state =
                    filters.copyWith(month: '');
                ref.read(transactionsProvider.notifier).refresh();
              },
            );
          }
          return ListTile(
            title: Text(Formatters.monthName(i)),
            selected: filters.month == i.toString(),
            onTap: () {
              Navigator.pop(ctx);
              ref.read(transactionFiltersProvider.notifier).state =
                  filters.copyWith(month: i.toString());
              ref.read(transactionsProvider.notifier).refresh();
            },
          );
        },
      ),
    );
  }

  void _showYearFilter(BuildContext context) {
    final currentYear = DateTime.now().year;
    final years = ['', ...List.generate(5, (i) => (currentYear - i).toString())];
    showModalBottomSheet(
      context: context,
      builder: (ctx) => ListView.builder(
        shrinkWrap: true,
        itemCount: years.length,
        itemBuilder: (_, i) => ListTile(
          title: Text(years[i].isEmpty ? 'All years' : years[i]),
          selected: filters.year == years[i] ||
              (filters.year == null && years[i].isEmpty),
          onTap: () {
            Navigator.pop(ctx);
            ref.read(transactionFiltersProvider.notifier).state =
                filters.copyWith(year: years[i]);
            ref.read(transactionsProvider.notifier).refresh();
          },
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withOpacity(0.15)
              : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? AppColors.primary : AppColors.border,
            width: 0.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: active ? AppColors.primary : AppColors.textSecondary,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.arrow_drop_down,
              size: 16,
              color: active ? AppColors.primary : AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final transaction;
  final String symbol;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TransactionTile({
    required this.transaction,
    required this.symbol,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusBadge.fromType(t.type),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t.category,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${Formatters.shortDate(t.date)}${t.description != null && t.description.isNotEmpty ? ' · ${t.description}' : ''}',
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${Formatters.txnSign(t.type)}${Formatters.money(t.amount, symbol: symbol)}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: t.type == 'income_credit'
                  ? AppColors.profit
                  : t.type == 'adjustment'
                      ? AppColors.accent
                      : AppColors.loss,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 18, color: AppColors.textMuted),
            onSelected: (value) {
              if (value == 'edit') onEdit();
              if (value == 'delete') onDelete();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }
}
