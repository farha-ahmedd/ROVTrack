import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/supabase_service.dart';

/// Failure raised by auth actions with a message safe to show in the UI.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Holds the current authentication session and exposes auth actions.
///
/// The session is kept in sync with Supabase's `onAuthStateChange` stream, so
/// sign-in/out anywhere (including token refresh) updates the whole app.
class AuthProvider extends ChangeNotifier {
  AuthProvider() {
    _session = SupabaseService.auth.currentSession;
    _subscription =
        SupabaseService.auth.onAuthStateChange.listen((AuthState data) {
      _session = data.session;
      notifyListeners();
    });
  }

  late final StreamSubscription<AuthState> _subscription;
  Session? _session;

  bool get isAuthenticated => _session != null;
  User? get user => _session?.user;
  String? get email => _session?.user.email;

  Future<void> signIn({required String email, required String password}) async {
    try {
      await SupabaseService.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on AuthException catch (e) {
      throw AuthFailure(_friendly(e));
    } catch (_) {
      throw const AuthFailure('Could not sign in. Please try again.');
    }
  }

  /// Registers a new account. If email confirmation is enabled in Supabase,
  /// [session] will be null and the user must confirm via email first.
  Future<bool> signUp({
    required String email,
    required String password,
  }) async {
    try {
      final AuthResponse response = await SupabaseService.auth.signUp(
        email: email.trim(),
        password: password,
      );
      // Returns true when a session is created immediately (email confirmation
      // disabled); false when the user still needs to confirm their email.
      return response.session != null;
    } on AuthException catch (e) {
      throw AuthFailure(_friendly(e));
    } catch (_) {
      throw const AuthFailure('Could not create your account. Please try again.');
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await SupabaseService.auth.resetPasswordForEmail(email.trim());
    } on AuthException catch (e) {
      throw AuthFailure(_friendly(e));
    } catch (_) {
      throw const AuthFailure('Could not send the reset email. Please try again.');
    }
  }

  Future<void> signOut() async {
    try {
      await SupabaseService.auth.signOut();
    } on AuthException catch (e) {
      throw AuthFailure(_friendly(e));
    }
  }

  String _friendly(AuthException e) {
    final String msg = e.message.toLowerCase();
    if (msg.contains('invalid login')) {
      return 'Incorrect email or password.';
    }
    if (msg.contains('already registered') || msg.contains('already exists')) {
      return 'An account with that email already exists.';
    }
    if (msg.contains('password')) {
      return 'Password must be at least 6 characters.';
    }
    return e.message;
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
