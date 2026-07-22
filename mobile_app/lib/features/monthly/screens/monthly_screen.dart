import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/status_badge.dart';
import '../../settings/providers/settings_provider.dart';
import '../providers/monthly_provider.dart';

class MonthlyScreen extends ConsumerWidget {
  const MonthlyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(monthlyProvider);
    final settingsState = ref.watch(settingsProvider);
    final sym = settingsState.whenOrNull(data: (s) => s.currencySymbol) ?? '\$';

    return state.when(
      loading: () => const LoadingWidget(message: 'Loading monthly income...'),
      error: (error, _) => AppErrorWidget(
        message: error.toString(),
        onRetry: () => ref.read(monthlyProvider.notifier).refresh(),
      ),
      data: (records) {
        if (records.isEmpty) {
          return const EmptyState(
            icon: Icons.calendar_month_outlined,
            title: 'No monthly records',
            subtitle: 'Add trips to generate monthly income records.',
          );
        }

        return RefreshIndicator(
          onRefresh: () => ref.read(monthlyProvider.notifier).refresh(),
          color: AppColors.primary,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: records.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Monthly Income',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Earned income by month, credit when payable',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                );
              }

              final record = records[index - 1];
              final canCredit = !record.isCredited && record.totalIncome > 0;
              final now = DateTime.now();
              final isPastMonth = record.year < now.year ||
                  (record.year == now.year && record.month < now.month);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            Formatters.monthYear(record.year, record.month),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          StatusBadge.fromType(
                            record.isCredited ? 'credited' : 'pending',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _InfoRow('Working days', record.totalWorkingDays.toString()),
                      _InfoRow(
                        'From trips',
                        Formatters.money(record.incomeFromTrips, symbol: sym),
                      ),
                      _InfoRow(
                        'Allowances',
                        Formatters.money(record.allowances, symbol: sym),
                      ),
                      const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total income',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            Formatters.money(record.totalIncome, symbol: sym),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.profit,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      if (canCredit && isPastMonth) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: _CreditButton(
                            year: record.year,
                            month: record.month,
                            ref: ref,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _CreditButton extends ConsumerStatefulWidget {
  final int year;
  final int month;
  final WidgetRef ref;

  const _CreditButton({
    required this.year,
    required this.month,
    required this.ref,
  });

  @override
  ConsumerState<_CreditButton> createState() => _CreditButtonState();
}

class _CreditButtonState extends ConsumerState<_CreditButton> {
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: _loading ? null : _credit,
      icon: _loading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : const Icon(Icons.bolt, size: 18),
      label: const Text('Credit Salary'),
    );
  }

  Future<void> _credit() async {
    setState(() => _loading = true);
    try {
      await widget.ref
          .read(monthlyProvider.notifier)
          .creditMonth(widget.year, widget.month);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Salary credited to balance')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
