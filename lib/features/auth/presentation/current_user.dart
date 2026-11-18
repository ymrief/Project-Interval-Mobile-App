import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/features/auth/domain/session_state.dart';
import 'package:interval_app/features/auth/presentation/session_controller.dart';

/// Id pengguna yang sedang masuk, atau null. Provider data milik pengguna
/// memantau ini: saat berganti (keluar, atau masuk sebagai akun lain), provider
/// itu dibangun ulang dari nol sehingga data akun lama tidak pernah terlihat.
/// Provider tidak memberi tahu pendengarnya selama nilainya sama, jadi
/// memperbarui profil (id tetap) tidak memuat ulang apa pun.
final currentUserIdProvider = Provider<String?>((ref) {
  final session = ref.watch(sessionProvider);
  return session is SessionAuthenticated ? session.user.id : null;
});

/// Timezone profil pengguna yang sedang masuk.
final currentTimezoneProvider = Provider<String?>((ref) {
  final session = ref.watch(sessionProvider);
  return session is SessionAuthenticated ? session.user.timezone : null;
});