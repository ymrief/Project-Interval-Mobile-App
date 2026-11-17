class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.timezone,
  });

  /// Dipakai untuk respons register, login (`user`), dan `GET /users/me`.
  /// Field tambahan (`isActive`, `createdAt`) diabaikan sampai Tahap 4.
  factory UserProfile.fromJson(Object? data) {
    final map = data as Map<String, dynamic>;
    return UserProfile(
      id: map['id'] as String,
      fullName: map['fullName'] as String,
      email: map['email'] as String,
      timezone: map['timezone'] as String,
    );
  }

  final String id;
  final String fullName;
  final String email;

  /// Nama IANA. Semua "hari ini" dan jam jadwal mengikuti zona ini.
  final String timezone;

  @override
  bool operator ==(Object other) =>
      other is UserProfile &&
          other.id == id &&
          other.fullName == fullName &&
          other.email == email &&
          other.timezone == timezone;

  @override
  int get hashCode => Object.hash(id, fullName, email, timezone);
}