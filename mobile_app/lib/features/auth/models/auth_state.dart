// Auth domain models.

class User {
  final int id;
  final String fullName;
  final String email;
  final String? phone;
  final String? createdAt;

  User({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone,
    this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? 0,
      fullName: json['full_name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'],
      createdAt: json['created_at'],
    );
  }
}

/// Response of register/login: a JWT plus the authenticated user.
class AuthResponse {
  final String token;
  final User user;

  AuthResponse({required this.token, required this.user});

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      token: json['token'] ?? '',
      user: User.fromJson(json['user'] ?? const {}),
    );
  }
}
