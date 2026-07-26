import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Persists the local app-lock settings (a hashed PIN + biometric preference)
/// in encrypted secure storage, and performs biometric authentication.
///
/// This lock is a *device-local* gate layered on top of the Supabase session —
/// it does not replace authentication, it protects an already-signed-in app.
class AppLockService {
  AppLockService({
    FlutterSecureStorage? storage,
    LocalAuthentication? localAuth,
  })  : _storage = storage ?? const FlutterSecureStorage(),
        _localAuth = localAuth ?? LocalAuthentication();

  final FlutterSecureStorage _storage;
  final LocalAuthentication _localAuth;

  static const String _kEnabled = 'lock_enabled';
  static const String _kPinHash = 'lock_pin_hash';
  static const String _kBiometrics = 'lock_biometrics';

  Future<bool> isEnabled() async =>
      (await _storage.read(key: _kEnabled)) == 'true';

  Future<bool> isBiometricPreferred() async =>
      (await _storage.read(key: _kBiometrics)) == 'true';

  /// Enables the lock with the given PIN (stored only as a salted-ish hash).
  Future<void> enable({required String pin, required bool useBiometrics}) async {
    await _storage.write(key: _kPinHash, value: _hash(pin));
    await _storage.write(key: _kEnabled, value: 'true');
    await _storage.write(key: _kBiometrics, value: useBiometrics.toString());
  }

  Future<void> disable() async {
    await _storage.delete(key: _kEnabled);
    await _storage.delete(key: _kPinHash);
    await _storage.delete(key: _kBiometrics);
  }

  Future<bool> verifyPin(String pin) async {
    final String? stored = await _storage.read(key: _kPinHash);
    if (stored == null) return false;
    return stored == _hash(pin);
  }

  /// Whether the device has biometrics (or a device passcode) available.
  Future<bool> canUseBiometrics() async {
    try {
      final bool supported = await _localAuth.isDeviceSupported();
      final bool canCheck = await _localAuth.canCheckBiometrics;
      return supported && canCheck;
    } catch (_) {
      return false;
    }
  }

  /// Prompts the OS biometric dialog. Returns true only on success.
  Future<bool> authenticateBiometric() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Unlock The Pirate Portal',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
    } catch (_) {
      return false;
    }
  }

  String _hash(String pin) => sha256.convert(utf8.encode('pp::$pin')).toString();
}
