import 'package:flutter/material.dart';

/// The Pirate Portal ocean/sonar colour tokens (deep-sea viewport theme).
class AppColors {
  const AppColors._();

  // Ocean surfaces (lighter navy/teal)
  static const Color oceanVoid = Color(0xFF153F5C); // page / scene background
  static const Color oceanDeep = Color(0xFF1B4E70); // card backgrounds
  static const Color oceanMid = Color(0xFF215B80); // inputs, table rows
  static const Color oceanSurface = Color(0xFF29688F); // hover states
  static const Color oceanBorder = Color(0xFF3A7BA6); // default borders

  // Sonar accents
  static const Color sonarCyan = Color(0xFF00E5FF); // primary accent
  static const Color sonarBlue = Color(0xFF0088CC); // secondary accent
  static const Color sonarPulse = Color(0xFF00FFCC); // active / ping

  // Status
  static const Color statusProfit = Color(0xFF22C55E);
  static const Color statusLoss = Color(0xFFEF4444);
  static const Color statusPending = Color(0xFFF59E0B);
  static const Color statusNeutral = Color(0xFF64748B);

  // Bioluminescent palette (drifters)
  static const List<Color> biolum = <Color>[
    Color(0xFF0055FF),
    Color(0xFF00FF88),
    Color(0xFFAA00FF),
    Color(0xFF00FFCC),
    Color(0xFFFF4488),
  ];
}
