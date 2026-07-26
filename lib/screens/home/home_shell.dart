import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/certificate_provider.dart';
import '../../providers/finance_provider.dart';
import '../../providers/trip_provider.dart';
import '../certificates/certificates_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../settings/settings_screen.dart';
import '../transactions/transactions_screen.dart';
import '../trips/trips_screen.dart';

/// Signed-in shell with bottom navigation. Loads the user's data once on
/// mount and keeps each tab alive via an [IndexedStack].
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const List<Widget> _screens = <Widget>[
    DashboardScreen(),
    TripsScreen(),
    TransactionsScreen(),
    CertificatesScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    final TripProvider trips = context.read<TripProvider>();
    final FinanceProvider finance = context.read<FinanceProvider>();
    context.read<CertificateProvider>().load();
    // Load trips + finance, then bank income for any already-completed trips.
    await Future.wait<void>(<Future<void>>[trips.load(), finance.load()]);
    if (!mounted) return;
    try {
      await finance.reconcileTripIncome(trips.trips);
    } catch (_) {
      // Reconciliation is best-effort; the dashboard still works without it.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (int i) => setState(() => _index = i),
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_boat_outlined),
            selectedIcon: Icon(Icons.directions_boat),
            label: 'Trips',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Money',
          ),
          NavigationDestination(
            icon: Icon(Icons.verified_outlined),
            selectedIcon: Icon(Icons.verified),
            label: 'Certs',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
