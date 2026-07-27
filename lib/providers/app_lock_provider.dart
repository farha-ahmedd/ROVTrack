import 'package:flutter/foundation.dart';

import '../services/app_lock_service.dart';

/// Drives the local app-lock: whether it's enabled and currently locked.
class AppLockProvider extends ChangeNotifier {
  AppLockProvider({AppLockService? service})
      : _service = service ?? AppLockService();

  final AppLockService _service;

  bool _enabled = false;
  bool _locked = false;
  bool _biometricPreferred = false;
  bool _initialised = false;

  bool get isEnabled => _enabled;
  bool get isLocked => _locked;
  bool get biometricPreferred => _biometricPreferred;
  bool get isInitialised => _initialised;

  AppLockService get service => _service;

  /// Loads persisted settings on startup. If a lock is set, the app starts
  /// locked so the gate is shown before any data.
  Future<void> load() async {
    _enabled = await _service.isEnabled();
    _biometricPreferred = await _service.isBiometricPreferred();
    _locked = _enabled;
    _initialised = true;
    notifyListeners();
  }

  Future<void> enable({required String pin, required bool useBiometrics}) async {
    await _service.enable(pin: pin, useBiometrics: useBiometrics);
    _enabled = true;
    _biometricPreferred = useBiometrics;
    _locked = false;
    notifyListeners();
  }

  Future<void> disable() async {
    await _service.disable();
    _enabled = false;
    _biometricPreferred = false;
    _locked = false;
    notifyListeners();
  }

  /// When true, backgrounding won't re-lock the app. Used for in-app system
  /// flows (e.g. the image picker) that briefly send the app to the background.
  bool _ignoreNextBackground = false;

  void suppressLockForPicker() => _ignoreNextBackground = true;
  void resumeLockAfterPicker() => _ignoreNextBackground = false;

  /// Re-locks the app (e.g. when it returns from the background).
  void lock() {
    if (_ignoreNextBackground) return;
    if (_enabled && !_locked) {
      _locked = true;
      notifyListeners();
    }
  }

  void unlock() {
    if (_locked) {
      _locked = false;
      notifyListeners();
    }
  }
}
