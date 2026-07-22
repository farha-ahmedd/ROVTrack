import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class KpiCard extends StatelessWidget {
  final String label;
  final num value;
  final String prefix;
  final Color accentColor;
  final IconData icon;
  final int decimals;

  const KpiCard({
    super.key,
    required this.label,
    required this.value,
    this.prefix = '\$',
    this.accentColor = AppColors.primary,
    required this.icon,
    this.decimals = 2,
  });

  @override
  Widget build(BuildContext context) {
    final displayValue = decimals == 0
        ? value.toStringAsFixed(0)
        : Formatters.money(value, symbol: prefix);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withOpacity(0.5), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            decimals == 0 ? displayValue : displayValue,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: accentColor,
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
