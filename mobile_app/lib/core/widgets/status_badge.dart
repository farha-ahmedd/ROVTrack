import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
  });

  factory StatusBadge.fromType(String type) {
    switch (type) {
      case 'income_credit':
        return const StatusBadge(label: 'Income', color: AppColors.income);
      case 'expense':
        return const StatusBadge(label: 'Expense', color: AppColors.expense);
      case 'withdrawal':
        return const StatusBadge(label: 'Withdrawal', color: AppColors.withdrawal);
      case 'adjustment':
        return const StatusBadge(label: 'Adjustment', color: AppColors.adjustment);
      case 'ongoing':
        return const StatusBadge(label: 'Ongoing', color: AppColors.pending);
      case 'completed':
        return const StatusBadge(label: 'Completed', color: AppColors.profit);
      case 'pending':
        return const StatusBadge(label: 'Pending', color: AppColors.pending);
      case 'credited':
        return const StatusBadge(label: 'Credited', color: AppColors.profit);
      default:
        return StatusBadge(label: type, color: AppColors.textMuted);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3), width: 0.5),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
