import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/status_badge.dart';
import '../providers/reports_provider.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(reportsProvider);

    return state.when(
      loading: () => const LoadingWidget(message: 'Generating report...'),
      error: (error, _) => AppErrorWidget(
        message: error.toString(),
        onRetry: () => ref.invalidate(reportsProvider),
      ),
      data: (report) {
        final sym = report.currencySymbol;
        final s = report.summary;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reports',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Financial summary',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => _shareReport(report, sym),
                  icon: const Icon(Icons.share_outlined),
                  color: AppColors.primary,
                ),
              ],
            ),
            const SizedBox(height: 16),

            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.0,
              children: [
                _SummaryCard(
                  label: 'Balance',
                  value: Formatters.money(s.currentBalance, symbol: sym),
                  color: AppColors.accent,
                ),
                _SummaryCard(
                  label: 'Total Income',
                  value: Formatters.money(s.totalAccumulatedIncome, symbol: sym),
                  color: AppColors.profit,
                ),
                _SummaryCard(
                  label: 'Total Expenses',
                  value: Formatters.money(s.totalExpenses, symbol: sym),
                  color: AppColors.loss,
                ),
                _SummaryCard(
                  label: 'Net Profit',
                  value: Formatters.money(s.netProfit, symbol: sym),
                  color: s.netProfit >= 0 ? AppColors.profit : AppColors.loss,
                ),
              ],
            ),
            const SizedBox(height: 16),

            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Monthly Income',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  if (report.monthly.isEmpty)
                    const Text(
                      'No records',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                    )
                  else
                    ...report.monthly.map((m) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${m.monthName} ${m.year}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${m.totalWorkingDays} days',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusBadge.fromType(m.isCredited ? 'credited' : 'pending'),
                          const SizedBox(width: 12),
                          Text(
                            Formatters.money(m.totalIncome, symbol: sym),
                            style: const TextStyle(
                              fontSize: 13,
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
            const SizedBox(height: 12),

            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Trips',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  if (report.trips.isEmpty)
                    const Text(
                      'No trips',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                    )
                  else
                    ...report.trips.map((t) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.title,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${t.workingDays} days · ${Formatters.money(t.dailyRate, symbol: sym)}/day',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusBadge.fromType(
                            t.status == 'Ongoing' ? 'ongoing' : 'completed',
                          ),
                          const SizedBox(width: 12),
                          Text(
                            Formatters.money(t.total, symbol: sym),
                            style: const TextStyle(
                              fontSize: 13,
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
        );
      },
    );
  }

  void _shareReport(report, String sym) {
    final s = report.summary;
    final text = StringBuffer();
    text.writeln('ROVTrack Financial Report');
    text.writeln('Generated: ${report.generatedAt}');
    text.writeln('');
    text.writeln('Balance: ${Formatters.money(s.currentBalance, symbol: sym)}');
    text.writeln('Total Income: ${Formatters.money(s.totalAccumulatedIncome, symbol: sym)}');
    text.writeln('Total Expenses: ${Formatters.money(s.totalExpenses, symbol: sym)}');
    text.writeln('Net Profit: ${Formatters.money(s.netProfit, symbol: sym)}');
    text.writeln('Trips: ${s.tripCount}');

  Share.share(text.toString());
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withOpacity(0.5), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
