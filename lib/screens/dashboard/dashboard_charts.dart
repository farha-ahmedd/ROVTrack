import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../theme/app_theme.dart';

/// Palette used for donut categories and chart accents.
const List<Color> kChartPalette = <Color>[
  Color(0xFF00E5FF),
  Color(0xFF22C55E),
  Color(0xFFF59E0B),
  Color(0xFFEF4444),
  Color(0xFF0088CC),
  Color(0xFFAA00FF),
  Color(0xFF00FFCC),
  Color(0xFFFF4488),
  Color(0xFF64748B),
  Color(0xFFFFB020),
  Color(0xFF4ADE80),
];

String _shortMonth(DateTime m) => DateFormat('MMM').format(m);

String _compact(double v) {
  final double a = v.abs();
  if (a >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
  if (a >= 1000) return '${(v / 1000).toStringAsFixed(1)}k';
  return v.toStringAsFixed(0);
}

/// A titled card wrapper so all charts share the same frame.
class ChartCard extends StatelessWidget {
  const ChartCard({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: AppSpacing.md),
            SizedBox(height: 180, child: child),
          ],
        ),
      ),
    );
  }
}

/// Grouped bars: income vs expenses per month.
class IncomeExpenseBarChart extends StatelessWidget {
  const IncomeExpenseBarChart({
    super.key,
    required this.months,
    required this.income,
    required this.expenses,
  });

  final List<DateTime> months;
  final List<double> income;
  final List<double> expenses;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    const Color incomeColor = Color(0xFF00E5FF);
    const Color expenseColor = Color(0xFFEF4444);

    double maxY = 0;
    for (final double v in <double>[...income, ...expenses]) {
      if (v > maxY) maxY = v;
    }
    maxY = maxY == 0 ? 10 : maxY * 1.2;

    return Column(
      children: <Widget>[
        Expanded(
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (double v) => FlLine(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 38,
                    getTitlesWidget: (double v, TitleMeta meta) => Text(
                      _compact(v),
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (double v, TitleMeta meta) {
                      final int i = v.toInt();
                      if (i < 0 || i >= months.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(_shortMonth(months[i]),
                            style: theme.textTheme.labelSmall),
                      );
                    },
                  ),
                ),
              ),
              barGroups: <BarChartGroupData>[
                for (int i = 0; i < months.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: <BarChartRodData>[
                      BarChartRodData(
                        toY: income[i],
                        color: incomeColor,
                        width: 7,
                        borderRadius: BorderRadius.circular(2),
                      ),
                      BarChartRodData(
                        toY: expenses[i],
                        color: expenseColor,
                        width: 7,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            _LegendDot(color: incomeColor, label: 'Income'),
            SizedBox(width: AppSpacing.md),
            _LegendDot(color: expenseColor, label: 'Expenses'),
          ],
        ),
      ],
    );
  }
}

/// Balance over time (last N days).
class BalanceLineChart extends StatelessWidget {
  const BalanceLineChart({super.key, required this.points});

  final List<MapEntry<DateTime, double>> points;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    const Color line = Color(0xFF00FFCC);

    final List<FlSpot> spots = <FlSpot>[
      for (int i = 0; i < points.length; i++)
        FlSpot(i.toDouble(), points[i].value),
    ];

    double minY = points.isEmpty ? 0 : points.first.value;
    double maxY = minY;
    for (final MapEntry<DateTime, double> p in points) {
      if (p.value < minY) minY = p.value;
      if (p.value > maxY) maxY = p.value;
    }
    final double pad = (maxY - minY).abs() * 0.15 + 1;

    return LineChart(
      LineChartData(
        minY: minY - pad,
        maxY: maxY + pad,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (double v) => FlLine(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (double v, TitleMeta meta) =>
                  Text(_compact(v), style: theme.textTheme.labelSmall),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: (points.length / 4).clamp(1, double.infinity),
              getTitlesWidget: (double v, TitleMeta meta) {
                final int i = v.toInt();
                if (i < 0 || i >= points.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(DateFormat('d MMM').format(points[i].key),
                      style: theme.textTheme.labelSmall),
                );
              },
            ),
          ),
        ),
        lineBarsData: <LineChartBarData>[
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: line,
            barWidth: 2.5,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: line.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}

/// Donut of expense categories for the current month.
class ExpenseDonutChart extends StatelessWidget {
  const ExpenseDonutChart({super.key, required this.data});

  final Map<String, double> data;

  @override
  Widget build(BuildContext context) {
    final List<MapEntry<String, double>> entries = data.entries.toList()
      ..sort((MapEntry<String, double> a, MapEntry<String, double> b) =>
          b.value.compareTo(a.value));
    final double total =
        entries.fold(0.0, (double s, MapEntry<String, double> e) => s + e.value);

    return Row(
      children: <Widget>[
        Expanded(
          flex: 3,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 40,
              sections: <PieChartSectionData>[
                for (int i = 0; i < entries.length; i++)
                  PieChartSectionData(
                    value: entries[i].value,
                    color: kChartPalette[i % kChartPalette.length],
                    title: total == 0
                        ? ''
                        : '${(entries[i].value / total * 100).round()}%',
                    radius: 40,
                    titleStyle: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          flex: 4,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (int i = 0; i < entries.length && i < 6; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: _LegendDot(
                    color: kChartPalette[i % kChartPalette.length],
                    label: entries[i].key,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
