import 'package:flutter/material.dart';

import '../models/certificate.dart';

/// Small coloured pill showing a certificate's expiry status.
class CertificateStatusBadge extends StatelessWidget {
  const CertificateStatusBadge({super.key, required this.status});

  final CertificateStatus status;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final (String label, Color bg, Color fg) = switch (status) {
      CertificateStatus.expired => (
          'Expired',
          scheme.errorContainer,
          scheme.onErrorContainer,
        ),
      CertificateStatus.expiringSoon => (
          'Expiring soon',
          const Color(0xFFFFE0B2),
          const Color(0xFF7A4F01),
        ),
      CertificateStatus.valid => (
          'Valid',
          scheme.secondaryContainer,
          scheme.onSecondaryContainer,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: fg, fontWeight: FontWeight.w600),
      ),
    );
  }
}
