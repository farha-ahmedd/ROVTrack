import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/trip.dart';
import '../../providers/finance_provider.dart';
import '../../providers/trip_provider.dart';
import '../../providers/view_status.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/feedback.dart';
import '../../widgets/state_views.dart';
import 'trip_form_screen.dart';

class TripsScreen extends StatelessWidget {
  const TripsScreen({super.key});

  Future<void> _openForm(BuildContext context, {Trip? trip}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => TripFormScreen(trip: trip)),
    );
  }

  Future<void> _delete(BuildContext context, Trip trip) async {
    final bool ok = await confirmDialog(
      context,
      title: 'Delete trip?',
      message: 'This will permanently remove "${trip.vessel}".',
    );
    if (!ok || !context.mounted) return;
    try {
      // Remove any banked income for this trip before deleting the trip.
      await context.read<FinanceProvider>().onTripDeleted(trip.id);
      if (!context.mounted) return;
      await context.read<TripProvider>().deleteTrip(trip.id);
      if (context.mounted) showSnack(context, 'Trip deleted');
    } on DataException catch (e) {
      if (context.mounted) showSnack(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TripProvider provider = context.watch<TripProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Trips')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Add trip'),
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.load(),
        child: _body(context, provider),
      ),
    );
  }

  Widget _body(BuildContext context, TripProvider provider) {
    switch (provider.status) {
      case ViewStatus.loading:
      case ViewStatus.initial:
        return const LoadingView();
      case ViewStatus.error:
        return ListView(
          // ListView so RefreshIndicator still works over the error state.
          children: <Widget>[
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.7,
              child: ErrorView(
                message: provider.errorMessage ?? 'Could not load trips.',
                onRetry: () => provider.load(),
              ),
            ),
          ],
        );
      case ViewStatus.ready:
        if (provider.isEmpty) {
          return ListView(
            children: <Widget>[
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.7,
                child: EmptyView(
                  icon: Icons.directions_boat_outlined,
                  title: 'No trips yet',
                  message: 'Log your first offshore trip to start tracking '
                      'income and days at sea.',
                  actionLabel: 'Add trip',
                  onAction: () => _openForm(context),
                ),
              ),
            ],
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.md, AppSpacing.md, 96),
          itemCount: provider.trips.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (BuildContext context, int i) {
            final Trip trip = provider.trips[i];
            return _TripCard(
              trip: trip,
              onEdit: () => _openForm(context, trip: trip),
              onDelete: () => _delete(context, trip),
            );
          },
        );
    }
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({
    required this.trip,
    required this.onEdit,
    required this.onDelete,
  });

  final Trip trip;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  /// Combines client · system · role into a single subtitle line.
  String _subtitle(Trip trip) {
    return <String?>[trip.client, trip.system, trip.role]
        .where((String? s) => s != null && s.isNotEmpty)
        .join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TripStatus status = trip.status;
    final (Color accent, String label) = switch (status) {
      TripStatus.future => (AppColors.statusPending, 'Future'),
      TripStatus.ongoing => (AppColors.sonarPulse, 'Ongoing'),
      TripStatus.completed => (AppColors.statusNeutral, 'Completed'),
    };
    final String dateRange = switch (status) {
      TripStatus.future => 'Starts ${Formatters.date(trip.startDate)}',
      TripStatus.ongoing => '${Formatters.date(trip.startDate)} → now',
      TripStatus.completed =>
        '${Formatters.date(trip.startDate)} → ${Formatters.date(trip.endDate!)}',
    };

    return Container(
      decoration: BoxDecoration(
        color: AppColors.oceanDeep.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(width: 5, color: accent),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _IconBox(accent: accent),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    trip.vessel,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                _StatusPill(label: label, accent: accent),
                              ],
                            ),
                            if (_subtitle(trip).isNotEmpty) ...<Widget>[
                              const SizedBox(height: 2),
                              Text(
                                _subtitle(trip),
                                style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: <Widget>[
                                Icon(Icons.calendar_today_outlined,
                                    size: 14,
                                    color: theme.colorScheme.onSurfaceVariant),
                                const SizedBox(width: 6),
                                Text(dateRange,
                                    style: theme.textTheme.bodyMedium),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.xs,
                              children: <Widget>[
                                _StatChip(
                                  icon: Icons.event_available_outlined,
                                  label:
                                      '${trip.days} day${trip.days == 1 ? '' : 's'}',
                                ),
                                _StatChip(
                                  icon: Icons.payments_outlined,
                                  label: Formatters.money(
                                      trip.income, trip.currency),
                                  accent: AppColors.sonarCyan,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (String v) =>
                            v == 'edit' ? onEdit() : onDelete(),
                        itemBuilder: (_) => const <PopupMenuEntry<String>>[
                          PopupMenuItem<String>(
                              value: 'edit', child: Text('Edit')),
                          PopupMenuItem<String>(
                              value: 'delete', child: Text('Delete')),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  const _IconBox({required this.accent});
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            accent.withValues(alpha: 0.28),
            accent.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.4)),
      ),
      child: Icon(Icons.directions_boat_rounded, color: accent, size: 26),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.accent});
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.icon, required this.label, this.accent});

  final IconData icon;
  final String label;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color c = accent ?? theme.colorScheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: (accent ?? theme.colorScheme.surfaceContainerHighest)
            .withValues(alpha: accent != null ? 0.14 : 0.6),
        borderRadius: BorderRadius.circular(999),
        border: accent != null
            ? Border.all(color: accent!.withValues(alpha: 0.4))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: c),
          const SizedBox(width: 6),
          Text(label,
              style: theme.textTheme.labelMedium?.copyWith(
                  color: accent != null ? c : null,
                  fontWeight: accent != null ? FontWeight.w700 : null)),
        ],
      ),
    );
  }
}
