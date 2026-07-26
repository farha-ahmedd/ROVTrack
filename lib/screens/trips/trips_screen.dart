import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/trip.dart';
import '../../providers/finance_provider.dart';
import '../../providers/trip_provider.dart';
import '../../providers/view_status.dart';
import '../../services/supabase_service.dart';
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
    final String dateRange = trip.isOngoing
        ? '${Formatters.date(trip.startDate)} → Ongoing'
        : '${Formatters.date(trip.startDate)} → ${Formatters.date(trip.endDate!)}';

    return Card(
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      trip.vessel,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (_subtitle(trip).isNotEmpty)
                      Text(
                        _subtitle(trip),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(dateRange, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        _Chip(
                          icon: Icons.event_available_outlined,
                          label:
                              '${trip.days} day${trip.days == 1 ? '' : 's'}',
                        ),
                        _Chip(
                          icon: Icons.payments_outlined,
                          label: Formatters.money(trip.income, trip.currency),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (String v) => v == 'edit' ? onEdit() : onDelete(),
                itemBuilder: (_) => const <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(value: 'edit', child: Text('Edit')),
                  PopupMenuItem<String>(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(label, style: theme.textTheme.labelMedium),
        ],
      ),
    );
  }
}
