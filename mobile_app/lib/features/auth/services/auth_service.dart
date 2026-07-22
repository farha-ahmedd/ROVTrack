import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/storage/secure_storage.dart';
import '../models/auth_state.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(
    ref.read(apiClientProvider),
    ref.read(secureStorageProvider),
  );
});

/// Thin wrapper over the REST auth endpoints. Persists the JWT to secure storage
/// on register/login and clears it on logout.
class AuthService {
  final ApiClient _api;
  final SecureStorageService _storage;

  AuthService(this._api, this._storage);

  Future<AuthResponse> register({
    required String fullName,
    required String email,
    required String password,
    String? phone,
    double initialBalance = 0,
    String currencySymbol = '\$',
  }) async {
    final response = await _api.post(
      ApiConstants.authRegister,
      body: {
        'full_name': fullName,
        'email': email,
        'password': password,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        'initialBalance': initialBalance,
        'currencySymbol': currencySymbol,
      },
      fromJson: (data) => AuthResponse.fromJson(data),
    );
    await _storage.saveToken(response.token);
    return response;
  }

  Future<AuthResponse> login(String email, String password) async {
    final response = await _api.post(
      ApiConstants.authLogin,
      body: {'email': email, 'password': password},
      fromJson: (data) => AuthResponse.fromJson(data),
    );
    await _storage.saveToken(response.token);
    return response;
  }

  Future<void> logout() async {
    try {
      await _api.post(ApiConstants.authLogout, fromJson: (data) => data);
    } catch (_) {
      // Even if the network call fails, we still drop the local token below.
    }
    await _storage.deleteToken();
  }

  Future<User> getMe() async {
    return _api.get(ApiConstants.authMe, fromJson: (data) => User.fromJson(data));
  }

  Future<User> updateProfile({
    String? fullName,
    String? phone,
    String? currentPassword,
    String? newPassword,
  }) async {
    return _api.put(
      ApiConstants.authProfile,
      body: {
        if (fullName != null) 'full_name': fullName,
        if (phone != null) 'phone': phone,
        if (currentPassword != null) 'currentPassword': currentPassword,
        if (newPassword != null) 'newPassword': newPassword,
      },
      fromJson: (data) => User.fromJson(data),
    );
  }

  /// Requests a reset token. In development the backend returns the token in the
  /// response body (there is no email service); it is surfaced to the user so
  /// they can complete the reset in-app.
  Future<String?> forgotPassword(String email) async {
    final data = await _api.post(
      ApiConstants.authForgotPassword,
      body: {'email': email},
      fromJson: (data) => data as Map<String, dynamic>,
    );
    return data['resetToken'] as String?;
  }

  Future<void> resetPassword(String token, String newPassword) async {
    await _api.post(
      ApiConstants.authResetPassword,
      body: {'token': token, 'password': newPassword},
      fromJson: (data) => data,
    );
  }

  Future<String?> currentToken() => _storage.getToken();
}
