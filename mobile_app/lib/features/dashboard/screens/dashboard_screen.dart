import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/kpi_card.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/status_badge.dart';
import '../providers/dashboard_provider.dart';
import '../models/dashboard_data.dart';
import '../widgets/income_expense_chart.dart';
import '../widgets/balance_trend_chart.dart';
import '../widgets/expense_donut_chart.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardProvider);

    return state.when(
      loading: () => const LoadingWidget(message: 'Loading dashboard...'),
      error: (error, _) => AppErrorWidget(
        message: error.toString(),
        onRetry: () => ref.read(dashboardProvider.notifier).refresh(),
      ),
      data: (data) {
        final sym = data.currencySymbol;
        final kpis = data.kpis;

        return RefreshIndicator(
          onRefresh: () => ref.read(dashboardProvider.notifier).refresh(),
          color: AppColors.primary,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Mission Dashboard',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Live financial telemetry',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),

              if (data.salaryAlert != null) _SalaryAlertCard(
                alert: data.salaryAlert!,
                symbol: sym,
                ref: ref,
              ),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.6,
                children: [
                  KpiCard(
                    label: 'Balance',
                    value: kpis.currentBalance,
                    prefix: sym,
                    accentColor: AppColors.accent,
                    icon: Icons.account_balance_wallet_outlined,
                  ),
                  KpiCard(
                    label: 'This Month',
                    value: kpis.thisMonthEarnings,
                    prefix: sym,
                    accentColor: AppColors.profit,
                    icon: Icons.trending_up,
                  ),
                  KpiCard(
                    label: 'Total Expenses',
                    value: kpis.totalExpenses,
                    prefix: sym,
                    accentColor: AppColors.loss,
                    icon: Icons.receipt_long_outlined,
                  ),
                  KpiCard(
                    label: 'Net Profit',
                    value: kpis.netProfit,
                    prefix: sym,
                    accentColor: kpis.netProfit >= 0
                        ? AppColors.profit
                        : AppColors.loss,
                    icon: Icons.savings_outlined,
                  ),
                  KpiCard(
                    label: 'Prev Month',
                    value: kpis.previousMonthPaid,
                    prefix: sym,
                    accentColor: AppColors.profit,
                    icon: Icons.paid_outlined,
                  ),
                  KpiCard(
                    label: 'Active Trips',
                    value: kpis.activeTrips,
                    prefix: '',
                    accentColor: AppColors.accent,
                    icon: Icons.directions_boat_outlined,
                    decimals: 0,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Income vs Expenses',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    IncomeExpenseChart(
                      data: data.charts.incomeExpense,
                      symbol: sym,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Balance Trend — 90 days',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    BalanceTrendChart(
                      data: data.charts.balanceTrend,
                      symbol: sym,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Expense Breakdown',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    ExpenseDonutChart(
                      data: data.charts.expenseBreakdown,
                      symbol: sym,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recent Transactions',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    if (data.recentTransactions.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'No transactions yet',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                        ),
                      )
                    else
                      ...data.recentTransactions.map((t) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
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
                                            fontSize: 13,
                                            color: AppColors.textPrimary,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${Formatters.shortDate(t.date)}${t.description != null ? ' · ${t.description}' : ''}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${Formatters.txnSign(t.type)}${Formatters.money(t.amount, symbol: sym)}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: t.type == 'income_credit'
                                    ? AppColors.profit
                                    : t.type == 'adjustment'
                                        ? AppColors.accent
                                        : AppColors.loss,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      )),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Active Trips',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    if (data.activeTrips.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'No ongoing trips',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                        ),
                      )
                    else
                      ...data.activeTrips.map((t) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.border.withOpacity(0.5),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.title,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${t.daysElapsed} days · ${Formatters.money(t.dailyRate, symbol: sym)}/day',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              Formatters.money(t.earned, symbol: sym),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.profit,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      )),
                  ],
                ),
              ),
              const SizedBox(height: 80),
            ],
          ),
        );
      },
    );
  }
}

class _SalaryAlertCard extends StatefulWidget {
  final SalaryAlert alert;
  final String symbol;
  final WidgetRef ref;

  const _SalaryAlertCard({
    required this.alert,
    required this.symbol,
    required this.ref,
  });

  @override
  State<_SalaryAlertCard> createState() => _SalaryAlertCardState();
}

class _SalaryAlertCardState extends State<_SalaryAlertCard> {
  bool _crediting = false;

  Future<void> _credit() async {
    setState(() => _crediting = true);
    try {
      await widget.ref.read(dashboardProvider.notifier).creditSalary(
        widget.alert.year,
        widget.alert.month,
      );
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
      if (mounted) setState(() => _crediting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.pending.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.pending.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.bolt, color: AppColors.pending, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                children: [
                  TextSpan(
                    text: widget.alert.monthName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.pending,
                    ),
                  ),
                  const TextSpan(text: ' salary ready — '),
                  TextSpan(
                    text: Formatters.money(widget.alert.amount, symbol: widget.symbol),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.pending,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 36,
            child: ElevatedButton(
              onPressed: _crediting ? null : _credit,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                textStyle: const TextStyle(fontSize: 13),
              ),
              child: _crediting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Credit'),
            ),
          ),
        ],
      ),
    );
  }
}
