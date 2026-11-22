import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/session_expired_signal.dart';
import 'package:interval_app/core/storage/token_storage.dart';
import 'package:interval_app/features/auth/data/auth_repository.dart';
import 'package:interval_app/features/auth/domain/session_state.dart';
import 'package:interval_app/features/auth/domain/user_profile.dart';
import 'package:interval_app/features/notification/application/device_registration.dart';
import 'package:interval_app/features/dashboard/data/dashboard_cache.dart';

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
    // Sebelum token dihapus: DELETE /api/devices butuh Bearer.
    await _unregisterDevice();
    await _repo.logout();
    await _clearLocalData();
    if (ref.mounted) state = const SessionUnauthenticated();
  }

  /// Keluar dari SEMUA perangkat. Melempar [ApiFailure] bila server gagal
  /// mencabut sesi; dalam kasus itu sesi di perangkat ini sengaja dipertahankan.
  Future<void> signOutEverywhere() async {
    await _unregisterDevice();
    try {
      await _repo.logoutAll();
    } on ApiFailure {
      // Sesi tetap berjalan, jadi perangkat ini harus tetap menerima pengingat.
      unawaited(_registerDevice());
      rethrow;
    }
    await _store.clear();
    await _clearLocalData();
    if (ref.mounted) state = const SessionUnauthenticated();
  }

  /// Best effort: kegagalan apa pun (termasuk provider belum dikonfigurasi di
  /// test) tidak boleh menghalangi keluar.
  Future<void> _unregisterDevice() async {
    try {
      await ref
          .read(deviceRegistrationProvider)
          .unregister()
          .timeout(const Duration(seconds: 5));
    } on Object {
      // diabaikan: termasuk TimeoutException
    }
  }

  Future<void> _registerDevice() async {
    try {
      await ref.read(deviceRegistrationProvider).sync();
    } on Object {
      // diabaikan
    }
  }

  /// Menghapus data yang disimpan di perangkat. Best effort.
  Future<void> _clearLocalData() async {
    try {
      await ref.read(dashboardCacheProvider).clear();
    } on Object {
      // diabaikan
    }
  }

  /// Memperbarui profil di memori setelah PATCH berhasil.
  void updateUser(UserProfile user) {
    if (state is SessionAuthenticated) state = SessionAuthenticated(user);
  }

  /// Dipanggil saat lapisan jaringan menyatakan sesi berakhir.
  void expire() {
    if (state is SessionUnauthenticated) return;
    // Data kesehatan di cache tidak boleh tertinggal setelah sesi berakhir.
    unawaited(_clearLocalData());
    state = const SessionUnauthenticated(expired: true);
  }
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(
  SessionController.new,
);