import 'package:flutter/foundation.dart';

import '../models/certificate.dart';
import '../repositories/certificate_repository.dart';
import '../services/supabase_service.dart';
import 'view_status.dart';

/// Owns the list of certificates and exposes CRUD + expiry aggregates.
class CertificateProvider extends ChangeNotifier {
  CertificateProvider({CertificateRepository? repository})
      : _repository = repository ?? CertificateRepository();

  final CertificateRepository _repository;

  ViewStatus _status = ViewStatus.initial;
  String? _errorMessage;
  List<Certificate> _certificates = <Certificate>[];

  ViewStatus get status => _status;
  String? get errorMessage => _errorMessage;
  List<Certificate> get certificates =>
      List<Certificate>.unmodifiable(_certificates);
  bool get isEmpty => _certificates.isEmpty;

  List<Certificate> get expired => _certificates
      .where((Certificate c) => c.status == CertificateStatus.expired)
      .toList();

  List<Certificate> get expiringSoon => _certificates
      .where((Certificate c) => c.status == CertificateStatus.expiringSoon)
      .toList();

  /// Certificates needing attention (expired first, then soonest to expire).
  List<Certificate> get needsAttention =>
      <Certificate>[...expired, ...expiringSoon];

  Future<void> load() async {
    _status = ViewStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      _certificates = await _repository.fetchAll();
      _status = ViewStatus.ready;
    } on DataException catch (e) {
      _errorMessage = e.message;
      _status = ViewStatus.error;
    }
    notifyListeners();
  }

  void reset() {
    _certificates = <Certificate>[];
    _status = ViewStatus.initial;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> addCertificate(Certificate certificate) async {
    final Certificate created = await _repository.create(certificate);
    _certificates = <Certificate>[..._certificates, created]..sort(_byExpiryAsc);
    notifyListeners();
  }

  Future<void> updateCertificate(Certificate certificate) async {
    final Certificate updated = await _repository.update(certificate);
    _certificates = _certificates
        .map((Certificate c) => c.id == updated.id ? updated : c)
        .toList()
      ..sort(_byExpiryAsc);
    notifyListeners();
  }

  Future<void> deleteCertificate(String id) async {
    await _repository.delete(id);
    _certificates =
        _certificates.where((Certificate c) => c.id != id).toList();
    notifyListeners();
  }

  int _byExpiryAsc(Certificate a, Certificate b) =>
      a.expiryDate.compareTo(b.expiryDate);
}
