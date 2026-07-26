import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/certificate.dart';
import '../../models/finance_transaction.dart';
import '../../models/trip.dart';
import '../../providers/auth_provider.dart';
import '../../providers/certificate_provider.dart';
import '../../providers/finance_provider.dart';
import '../../providers/rov_state_provider.dart';
import '../../providers/trip_provider.dart';
import '../../providers/view_status.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../utils/income_calculator.dart';
import '../../widgets/certificate_status_badge.dart';
import '../../widgets/ocean/ocean_background.dart';
import '../../widgets/state_views.dart';
import '../certificates/certificate_form_screen.dart';
import 'dashboard_charts.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  Future<void> _reload(BuildContext context) async {
    await Future.wait<void>(<Future<void>>[
      context.read<TripProvider>().load(),
      context.read<CertificateProvider>().load(),
      context.read<FinanceProvider>().load(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final TripProvider trips = context.watch<TripProvider>();
    final CertificateProvider certs = context.watch<CertificateProvider>();
    final FinanceProvider finance = context.watch<FinanceProvider>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Dashboard')),
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: OceanBackground(
                rovState: context.read<RovStateProvider>()),
          ),
          RefreshIndicator(
            onRefresh: () => _reload(context),
            child: _body(context, trips, certs, finance),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, TripProvider trips,
      CertificateProvider certs, FinanceProvider finance) {
    final bool loading = <ViewStatus>[
      trips.status,
      certs.status,
      finance.status
    ].any((ViewStatus s) =>
        s == ViewStatus.loading || s == ViewStatus.initial);
    if (loading) return const LoadingView();

    if (finance.status == ViewStatus.error ||
        trips.status == ViewStatus.error) {
      return ListView(children: <Widget>[
        SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.7,
          child: ErrorView(
            message: finance.errorMessage ??
                trips.errorMessage ??
                'Could not load your data.',
            onRetry: () => _reload(context),
          ),
        ),
      ]);
    }

    final FinanceSummary s = finance.summary;
    final String cur = s.baseCurrency;
    final DateTime now = DateTime.now();
    final List<DateTime> months = List<DateTime>.generate(
        6, (int i) => DateTime(now.year, now.month - 5 + i, 1));
    final MonthlyMap incomeMap = finance.incomeByMonth();
    final MonthlyMap expenseMap = finance.expensesByMonth();
    final Map<String, double> breakdown = finance.expenseBreakdownThisMonth();
    final List<Trip> activeTrips =
        trips.trips.where((Trip t) => t.isOngoing).toList();
    final List<FinanceTransaction> recent = finance.recent(limit: 10);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        MediaQuery.paddingOf(context).top + kToolbarHeight + AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      children: <Widget>[
        Text('Ahoy 🏴‍☠️',
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold)),
        if (context.watch<AuthProvider>().email != null)
          Text(context.watch<AuthProvider>().email!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: AppSpacing.md),

        if (finance.needsSetup) _SetupHint(),

        // KPI cards
        _KpiGrid(summary: s, currency: cur),
        const SizedBox(height: AppSpacing.lg),

        // Charts
        ChartCard(
          title: 'Income vs Expenses · last 6 months',
          child: IncomeExpenseBarChart(
            months: months,
            income: months
                .map((DateTime m) => incomeMap[m] ?? 0)
                .toList(growable: false),
            expenses: months
                .map((DateTime m) => expenseMap[m] ?? 0)
                .toList(growable: false),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ChartCard(
          title: 'Balance trend · last 90 days',
          child: BalanceLineChart(points: finance.balanceSeries()),
        ),
        if (breakdown.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          ChartCard(
            title: 'Expense breakdown · this month',
            child: ExpenseDonutChart(data: breakdown),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),

        // Recent transactions
        const _SectionHeader(title: 'Recent transactions'),
        const SizedBox(height: AppSpacing.sm),
        if (recent.isEmpty)
          const _MutedCard(text: 'No transactions yet.')
        else
          ...recent.map((FinanceTransaction t) =>
              _MiniTransaction(txn: t, currency: cur)),
        const SizedBox(height: AppSpacing.lg),

        // Active trips
        const _SectionHeader(title: 'Active trips'),
        const SizedBox(height: AppSpacing.sm),
        if (activeTrips.isEmpty)
          const _MutedCard(text: 'No ongoing trips right now.')
        else
          ...activeTrips
              .map((Trip t) => _ActiveTripTile(trip: t, currency: cur)),
        const SizedBox(height: AppSpacing.lg),

        // Certificates needing attention
        if (certs.needsAttention.isNotEmpty) ...<Widget>[
          const _SectionHeader(title: 'Certificates needing attention'),
          const SizedBox(height: AppSpacing.sm),
          ...certs.needsAttention.map((Certificate c) => _CertAttentionTile(c)),
        ],
      ],
    );
  }

}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.summary, required this.currency});

  final FinanceSummary summary;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final List<_Kpi> kpis = <_Kpi>[
      _Kpi('Current Balance', Formatters.money(summary.currentBalance, currency),
          Icons.account_balance_wallet_outlined, highlight: true),
      _Kpi('This Month', Formatters.money(summary.thisMonthEarnings, currency),
          Icons.trending_up),
      _Kpi('Pending Income',
          Formatters.money(summary.pendingIncome, currency),
          Icons.hourglass_bottom_outlined),
      _Kpi('Total Expenses',
          Formatters.money(summary.totalExpenses, currency), Icons.south_east,
          negative: true),
      _Kpi('Net Profit', Formatters.money(summary.netProfit, currency),
          Icons.savings_outlined,
          negative: summary.netProfit < 0),
      _Kpi('Active Trips', '${summary.activeTrips}',
          Icons.directions_boat_outlined),
    ];

    return LayoutBuilder(builder: (BuildContext context, BoxConstraints c) {
      final int columns = c.maxWidth > 520 ? 3 : 2;
      const double spacing = AppSpacing.sm;
      final double width = (c.maxWidth - spacing * (columns - 1)) / columns;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: kpis
            .map((_Kpi k) => SizedBox(width: width, child: _KpiCard(kpi: k)))
            .toList(),
      );
    });
  }
}

class _Kpi {
  const _Kpi(this.label, this.value, this.icon,
      {this.highlight = false, this.negative = false});
  final String label;
  final String value;
  final IconData icon;
  final bool highlight;
  final bool negative;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.kpi});
  final _Kpi kpi;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    // `rov-near`: cards catch the ROV's headlights as it surges toward the UI.
    final double proximity = context.watch<RovStateProvider>().proximity;
    final Color bg = kpi.highlight
        ? theme.colorScheme.primaryContainer
        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6);
    final Color fg = kpi.highlight
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onSurface;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(
          color: AppColors.sonarCyan.withValues(alpha: 0.25 + proximity * 0.6),
          width: 1,
        ),
        boxShadow: proximity > 0.05
            ? <BoxShadow>[
                BoxShadow(
                  color: AppColors.sonarCyan.withValues(alpha: proximity * 0.35),
                  blurRadius: 18 * proximity,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(kpi.icon, size: 26, color: fg.withValues(alpha: 0.85)),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              kpi.value,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(color: fg, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 2),
          Text(kpi.label,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: fg.withValues(alpha: 0.8)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _SetupHint extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.tips_and_updates_outlined,
              color: theme.colorScheme.onSecondaryContainer),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Set your starting balance and base currency in Settings for '
              'accurate figures.',
              style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSecondaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => Text(
        title,
        style: Theme.of(context)
            .textTheme
            .titleLarge
            ?.copyWith(fontWeight: FontWeight.w700),
      );
}

class _MutedCard extends StatelessWidget {
  const _MutedCard({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      );
}

class _MiniTransaction extends StatelessWidget {
  const _MiniTransaction({required this.txn, required this.currency});
  final FinanceTransaction txn;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool credit = txn.signedAmount >= 0;
    final Color color =
        credit ? const Color(0xFF22C55E) : theme.colorScheme.error;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: color.withValues(alpha: 0.15),
        child: Icon(credit ? Icons.south_west : Icons.north_east,
            size: 22, color: color),
      ),
      title: Text(txn.category,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium),
      subtitle: Text('${txn.type.label} · ${Formatters.date(txn.date)}',
          style: theme.textTheme.bodyMedium),
      trailing: Text(
        '${credit ? '+' : '−'}${Formatters.money(txn.amount.abs(), currency)}',
        style: theme.textTheme.titleMedium
            ?.copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _ActiveTripTile extends StatelessWidget {
  const _ActiveTripTile({required this.trip, required this.currency});
  final Trip trip;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radius)),
        leading: const Icon(Icons.directions_boat_outlined, size: 28),
        title: Text(trip.vessel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium),
        subtitle: Text(
            '${trip.days} days · started ${Formatters.date(trip.startDate)}',
            style: theme.textTheme.bodyMedium),
        trailing: Text(
          Formatters.money(trip.income, trip.currency),
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _CertAttentionTile extends StatelessWidget {
  const _CertAttentionTile(this.certificate);
  final Certificate certificate;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radius)),
        leading: const Icon(Icons.warning_amber_outlined),
        title:
            Text(certificate.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${Formatters.date(certificate.expiryDate)} · '
          '${Formatters.relativeDays(certificate.daysUntilExpiry)}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        trailing: CertificateStatusBadge(status: certificate.status),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CertificateFormScreen(certificate: certificate),
          ),
        ),
      ),
    );
  }
}
