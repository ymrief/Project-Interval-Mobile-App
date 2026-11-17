/// Pasangan token sesi. `tokenType` dan `expiresIn` dari backend sengaja
/// diabaikan: kedaluwarsa ditangani reaktif lewat 401 (lihat auth_interceptor.dart).
class AuthTokens {
  const AuthTokens({required this.accessToken, required this.refreshToken});

  /// [data] adalah `data` dari respons login, refresh, atau ganti password.
  factory AuthTokens.fromJson(Object? data) {
    final map = data as Map<String, dynamic>;
    return AuthTokens(
      accessToken: map['accessToken'] as String,
      refreshToken: map['refreshToken'] as String,
    );
  }

  final String accessToken;
  final String refreshToken;

  @override
  bool operator ==(Object other) =>
      other is AuthTokens &&
          other.accessToken == accessToken &&
          other.refreshToken == refreshToken;

  @override
  int get hashCode => Object.hash(accessToken, refreshToken);

  // Sengaja tidak mencetak isi token agar tidak bocor ke log.
  @override
  String toString() => 'AuthTokens(***)';
}