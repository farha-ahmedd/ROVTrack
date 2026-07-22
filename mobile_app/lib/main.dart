import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'routing/app_router.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.surface,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const ProviderScope(child: ROVTrackApp()));
}

class ROVTrackApp extends ConsumerWidget {
  const ROVTrackApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The router is stable across auth changes; auth-driven navigation happens
    // inside the router via refreshListenable + redirect, never by swapping
    // the MaterialApp tree (which would remount every screen).
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'ROVTrack',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: router,
    );
  }
}
