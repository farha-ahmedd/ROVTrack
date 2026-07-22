import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

/// Lightweight logger. Logs only in debug builds; visible in `flutter run`
/// console and via `adb logcat` / DevTools.
class AppLogger {
  AppLogger._();

  static void info(String tag, String message) {
    if (kDebugMode) developer.log(message, name: 'ROVTrack/$tag');
  }

  static void error(String tag, String message,
      [Object? error, StackTrace? stackTrace]) {
    if (kDebugMode) {
      developer.log(
        message,
        name: 'ROVTrack/$tag',
        error: error,
        stackTrace: stackTrace,
        level: 1000,
      );
    }
  }
}
