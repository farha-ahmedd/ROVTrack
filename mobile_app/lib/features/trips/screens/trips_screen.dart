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
import '../providers/trips_provider.dart';
import '../models/trip.dart';
import 'trip_form_screen.dart';

class TripsScreen extends ConsumerWidget {
  const TripsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tripsProvider);
    final settingsState = ref.watch(settingsProvider);
    final sym = settingsState.whenOrNull(data: (s) => s.currencySymbol) ?? '\$';

    return Scaffold(
      body: state.when(
        loading: () => const LoadingWidget(message: 'Loading trips...'),
        error: (error, _) => AppErrorWidget(
          message: error.toString(),
          onRetry: () => ref.read(tripsProvider.notifier).refresh(),
        ),
        data: (trips) {
          if (trips.isEmpty) {
            return EmptyState(
              icon: Icons.directions_boat_outlined,
              title: 'No trips yet',
              subtitle: 'Log your first contract to start tracking income.',
              action: ElevatedButton.icon(
                onPressed: () => _openForm(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('New Trip'),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => ref.read(tripsProvider.notifier).refresh(),
            color: AppColors.primary,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: trips.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Trips & Contracts',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Daily-rate work logged across month boundaries',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  );
                }

                final trip = trips[index - 1];
                return _TripCard(trip: trip, symbol: sym, ref: ref);
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _openForm(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const TripFormScreen()),
    );
  }
}

class _TripCard extends StatelessWidget {
  final Trip trip;
  final String symbol;
  final WidgetRef ref;

  const _TripCard({
    required this.trip,
    required this.symbol,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    trip.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge.fromType(trip.isOngoing ? 'ongoing' : 'completed'),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${Formatters.shortDate(trip.startDate)} → ${trip.isOngoing ? 'ongoing' : Formatters.shortDate(trip.endDate)}',
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            const SizedBox(height: 4),
            Text(
              '${Formatters.money(trip.dailyRate, symbol: symbol)}/day · ${trip.workingDays} days · allowance ${Formatters.money(trip.allowance, symbol: symbol)}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            if (trip.notes != null && trip.notes!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                trip.notes!,
                style: const TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: AppColors.textMuted,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  Formatters.money(trip.earned, symbol: symbol),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.profit,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      color: AppColors.textMuted,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => TripFormScreen(trip: trip),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20),
                      color: AppColors.loss,
                      onPressed: () => _confirmDelete(context),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Trip'),
        content: Text('Delete "${trip.title}"? Monthly income will be recalculated.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(tripsProvider.notifier).deleteTrip(trip.id);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.loss),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
