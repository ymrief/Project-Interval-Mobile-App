import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/features/auth/domain/user_profile.dart';

sealed class SessionState {
  const SessionState();
}

/// Memeriksa token tersimpan dan memuat profil.
final class SessionLoading extends SessionState {
  const SessionLoading();
}

final class SessionAuthenticated extends SessionState {
  const SessionAuthenticated(this.user);
  final UserProfile user;
}

final class SessionUnauthenticated extends SessionState {
  /// true bila sesi berakhir di tengah pemakaian (bukan keluar atau belum pernah masuk),
  /// agar layar login bisa menjelaskannya.
  const SessionUnauthenticated({this.expired = false});
  final bool expired;
}

/// Gagal memulihkan sesi karena jaringan atau server, bukan karena token tidak
/// sah. Token dipertahankan dan pengguna ditawari coba lagi.
final class SessionRestoreFailed extends SessionState {
  const SessionRestoreFailed(this.failure);
  final ApiFailure failure;
}