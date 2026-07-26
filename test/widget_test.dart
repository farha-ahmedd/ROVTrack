import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_pirate_portal/models/certificate.dart';
import 'package:the_pirate_portal/widgets/certificate_status_badge.dart';
import 'package:the_pirate_portal/widgets/state_views.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('EmptyView shows title, message and action button',
      (WidgetTester tester) async {
    bool tapped = false;
    await tester.pumpWidget(_wrap(EmptyView(
      icon: Icons.inbox,
      title: 'Nothing here',
      message: 'Add your first item',
      actionLabel: 'Add',
      onAction: () => tapped = true,
    )));

    expect(find.text('Nothing here'), findsOneWidget);
    expect(find.text('Add your first item'), findsOneWidget);

    await tester.tap(find.text('Add'));
    expect(tapped, isTrue);
  });

  testWidgets('ErrorView retry button fires callback',
      (WidgetTester tester) async {
    int retries = 0;
    await tester.pumpWidget(_wrap(ErrorView(
      message: 'Boom',
      onRetry: () => retries++,
    )));

    expect(find.text('Boom'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retries, 1);
  });

  testWidgets('CertificateStatusBadge renders the right label per status',
      (WidgetTester tester) async {
    for (final (CertificateStatus status, String label) in <(
      CertificateStatus,
      String
    )>[
      (CertificateStatus.valid, 'Valid'),
      (CertificateStatus.expiringSoon, 'Expiring soon'),
      (CertificateStatus.expired, 'Expired'),
    ]) {
      await tester.pumpWidget(_wrap(CertificateStatusBadge(status: status)));
      expect(find.text(label), findsOneWidget);
    }
  });
}
