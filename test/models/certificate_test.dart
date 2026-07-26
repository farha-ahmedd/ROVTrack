import 'package:flutter_test/flutter_test.dart';
import 'package:the_pirate_portal/models/certificate.dart';

void main() {
  group('Certificate status', () {
    Certificate withExpiry(DateTime expiry) => Certificate(
          id: '1',
          name: 'BOSIET',
          expiryDate: expiry,
        );

    test('is expired when expiry date is in the past', () {
      final Certificate cert =
          withExpiry(DateTime.now().subtract(const Duration(days: 5)));
      expect(cert.status, CertificateStatus.expired);
      expect(cert.daysUntilExpiry, lessThan(0));
    });

    test('is expiring soon within the threshold', () {
      final Certificate cert =
          withExpiry(DateTime.now().add(const Duration(days: 10)));
      expect(cert.status, CertificateStatus.expiringSoon);
    });

    test('is valid well beyond the threshold', () {
      final Certificate cert =
          withExpiry(DateTime.now().add(const Duration(days: 200)));
      expect(cert.status, CertificateStatus.valid);
    });

    test('round-trips through fromMap / toInsert', () {
      final Certificate cert = Certificate(
        id: 'xyz',
        name: 'Medical',
        issuer: 'OGUK',
        issueDate: DateTime(2025, 1, 1),
        expiryDate: DateTime(2027, 1, 1),
        reference: 'MED-123',
      );
      final Map<String, dynamic> map = cert.toInsert()
        ..['id'] = cert.id
        ..['created_at'] = null;
      final Certificate restored = Certificate.fromMap(map);
      expect(restored.name, 'Medical');
      expect(restored.issuer, 'OGUK');
      expect(restored.issueDate, DateTime(2025, 1, 1));
      expect(restored.expiryDate, DateTime(2027, 1, 1));
      expect(restored.reference, 'MED-123');
    });
  });
}
