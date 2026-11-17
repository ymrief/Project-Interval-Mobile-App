import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/session_expired_signal.dart';
import 'package:interval_app/core/storage/token_storage.dart';
import 'package:interval_app/features/auth/data/auth_repository.dart';
import 'package:interval_app/features/auth/domain/session_state.dart';

enum RegisterOutcome {
  /// Akun dibuat dan sudah masuk.
  signedIn,

  /// Akun dibuat, tetapi masuk otomatis gagal (mis. jaringan putus di tengah).
  accountCreatedOnly,
}

class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() {
    final signal = ref.watch(sessionExpiredSignalProvider);
    void onExpired() => expire();
    signal.addListener(onExpired);
    ref.onDispose(() => signal.removeListener(onExpired));

    // build() harus sinkron; pemulihan sesi berjalan segera setelahnya.
    Future<void>.microtask(restore);
    return const SessionLoading();
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);
  AuthTokenStore get _store => ref.read(authTokenStoreProvider);

  /// Memulihkan sesi dari token tersimpan. Juga dipakai tombol "Coba lagi".
  Future<void> restore() async {
    state = const SessionLoading();
    await _store.load();
    if (!ref.mounted) return;
    if (_store.current == null) {
      state = const SessionUnauthenticated();
      return;
    }
    try {
      final user = await _repo.fetchMe();
      if (ref.mounted) state = SessionAuthenticated(user);
    } on UnauthorizedFailure {
      // Access dan refresh token sama-sama tidak sah.
      if (ref.mounted) state = const SessionUnauthenticated(expired: true);
    } on ApiFailure catch (failure) {
      // Jaringan atau server: jangan buang sesi yang mungkin masih sah.
      if (ref.mounted) state = SessionRestoreFailed(failure);
    }
  }

  /// Melempar [ApiFailure] kalau gagal; layar login yang menampilkannya.
  Future<void> signIn({required String email, required String password}) async {
    final user = await _repo.login(email: email, password: password);
    if (ref.mounted) state = SessionAuthenticated(user);
  }

  /// Melempar [ApiFailure] hanya jika pendaftarannya sendiri gagal.
  Future<RegisterOutcome> register({
    required String fullName,
    required String email,
    required String password,
    String? timezone,
  }) async {
    await _repo.register(
      fullName: fullName,
      email: email,
      password: password,
      timezone: timezone,
    );
    try {
      await signIn(email: email, password: password);
      return RegisterOutcome.signedIn;
    } on ApiFailure {
      return RegisterOutcome.accountCreatedOnly;
    }
  }

  Future<void> signOut() async {
    await _repo.logout();
    // Tahap 5 dan seterusnya: invalidate provider data milik pengguna di sini
    // agar data akun lama tidak terlihat oleh akun berikutnya.
    if (ref.mounted) state = const SessionUnauthenticated();
  }

  /// Dipanggil saat lapisan jaringan menyatakan sesi berakhir.
  void expire() {
    if (state is SessionUnauthenticated) return;
    state = const SessionUnauthenticated(expired: true);
  }
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(
  SessionController.new,
);