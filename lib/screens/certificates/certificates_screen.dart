import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/certificate.dart';
import '../../providers/certificate_provider.dart';
import '../../providers/view_status.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/certificate_status_badge.dart';
import '../../widgets/feedback.dart';
import '../../widgets/state_views.dart';
import 'certificate_form_screen.dart';

class CertificatesScreen extends StatelessWidget {
  const CertificatesScreen({super.key});

  Future<void> _openForm(BuildContext context, {Certificate? certificate}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CertificateFormScreen(certificate: certificate),
      ),
    );
  }

  Future<void> _delete(BuildContext context, Certificate cert) async {
    final bool ok = await confirmDialog(
      context,
      title: 'Delete certificate?',
      message: 'This will permanently remove "${cert.name}".',
    );
    if (!ok || !context.mounted) return;
    try {
      await context.read<CertificateProvider>().deleteCertificate(cert.id);
      if (context.mounted) showSnack(context, 'Certificate deleted');
    } on DataException catch (e) {
      if (context.mounted) showSnack(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final CertificateProvider provider = context.watch<CertificateProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Certificates')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Add certificate'),
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.load(),
        child: _body(context, provider),
      ),
    );
  }

  Widget _body(BuildContext context, CertificateProvider provider) {
    switch (provider.status) {
      case ViewStatus.loading:
      case ViewStatus.initial:
        return const LoadingView();
      case ViewStatus.error:
        return ListView(
          children: <Widget>[
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.7,
              child: ErrorView(
                message:
                    provider.errorMessage ?? 'Could not load certificates.',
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
                  icon: Icons.verified_outlined,
                  title: 'No certificates yet',
                  message: 'Add your offshore certificates to get reminders '
                      'before they expire.',
                  actionLabel: 'Add certificate',
                  onAction: () => _openForm(context),
                ),
              ),
            ],
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.md, AppSpacing.md, 96),
          itemCount: provider.certificates.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (BuildContext context, int i) {
            final Certificate cert = provider.certificates[i];
            return _CertificateCard(
              certificate: cert,
              onEdit: () => _openForm(context, certificate: cert),
              onDelete: () => _delete(context, cert),
            );
          },
        );
    }
  }
}

class _CertificateCard extends StatelessWidget {
  const _CertificateCard({
    required this.certificate,
    required this.onEdit,
    required this.onDelete,
  });

  final Certificate certificate;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int days = certificate.daysUntilExpiry;
    final String expiryLine =
        'Expires ${Formatters.date(certificate.expiryDate)} · ${Formatters.relativeDays(days)}';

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
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            certificate.name,
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        CertificateStatusBadge(status: certificate.status),
                      ],
                    ),
                    if (certificate.issuer != null &&
                        certificate.issuer!.isNotEmpty)
                      Text(
                        certificate.issuer!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(expiryLine, style: theme.textTheme.bodyMedium),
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
