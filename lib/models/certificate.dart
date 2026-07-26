import 'package:flutter/material.dart';

/// Lifecycle status of a certificate relative to today.
enum CertificateStatus { valid, expiringSoon, expired }

/// A professional certificate (e.g. BOSIET, MIST, medical, passport) with an
/// expiry date the user wants to keep an eye on.
@immutable
class Certificate {
  const Certificate({
    required this.id,
    required this.name,
    required this.expiryDate,
    this.issuer,
    this.issueDate,
    this.reference,
    this.notes,
    this.createdAt,
  });

  /// Certificates within this many days of expiry are flagged "expiring soon".
  static const int expiringSoonThresholdDays = 60;

  final String id;
  final String name;
  final String? issuer;
  final DateTime? issueDate;
  final DateTime expiryDate;
  final String? reference;
  final String? notes;
  final DateTime? createdAt;

  /// Whole days from today until expiry. Negative once expired.
  int get daysUntilExpiry {
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    final DateTime expiry = DateUtils.dateOnly(expiryDate);
    return expiry.difference(today).inDays;
  }

  CertificateStatus get status {
    final int days = daysUntilExpiry;
    if (days < 0) return CertificateStatus.expired;
    if (days <= expiringSoonThresholdDays) return CertificateStatus.expiringSoon;
    return CertificateStatus.valid;
  }

  factory Certificate.fromMap(Map<String, dynamic> map) {
    return Certificate(
      id: map['id'] as String,
      name: (map['name'] as String?) ?? '',
      issuer: map['issuer'] as String?,
      issueDate: map['issue_date'] == null
          ? null
          : DateTime.parse(map['issue_date'] as String),
      expiryDate: DateTime.parse(map['expiry_date'] as String),
      reference: map['reference'] as String?,
      notes: map['notes'] as String?,
      createdAt: map['created_at'] == null
          ? null
          : DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsert() {
    return <String, dynamic>{
      'name': name,
      'issuer': issuer,
      'issue_date': issueDate == null ? null : _dateOnly(issueDate!),
      'expiry_date': _dateOnly(expiryDate),
      'reference': reference,
      'notes': notes,
    };
  }

  Certificate copyWith({
    String? name,
    String? issuer,
    DateTime? issueDate,
    bool clearIssueDate = false,
    DateTime? expiryDate,
    String? reference,
    String? notes,
  }) {
    return Certificate(
      id: id,
      name: name ?? this.name,
      issuer: issuer ?? this.issuer,
      issueDate: clearIssueDate ? null : (issueDate ?? this.issueDate),
      expiryDate: expiryDate ?? this.expiryDate,
      reference: reference ?? this.reference,
      notes: notes ?? this.notes,
      createdAt: createdAt,
    );
  }

  static String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
