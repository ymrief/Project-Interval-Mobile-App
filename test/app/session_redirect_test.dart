import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/app/router.dart';
import 'package:interval_app/app/routes.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/features/auth/domain/session_state.dart';
import 'package:interval_app/features/auth/domain/user_profile.dart';

void main() {
  const user = UserProfile(
    id: 'u1',
    fullName: 'Budi',
    email: 'budi@example.com',
    timezone: 'Asia/Jakarta',
  );

  test('selama memuat, semua jalur diarahkan ke splash', () {
    expect(sessionRedirect(const SessionLoading(), AppRoutes.home), AppRoutes.splash);
    expect(sessionRedirect(const SessionLoading(), AppRoutes.splash), isNull);
  });

  test('gagal memulihkan sesi: tetap di splash untuk coba lagi', () {
    const state = SessionRestoreFailed(NetworkFailure());

    expect(sessionRedirect(state, AppRoutes.login), AppRoutes.splash);
    expect(sessionRedirect(state, AppRoutes.splash), isNull);
  });

  test('belum masuk: hanya login dan daftar yang boleh', () {
    const state = SessionUnauthenticated();

    expect(sessionRedirect(state, AppRoutes.home), AppRoutes.login);
    expect(sessionRedirect(state, AppRoutes.splash), AppRoutes.login);
    expect(sessionRedirect(state, AppRoutes.login), isNull);
    expect(sessionRedirect(state, AppRoutes.register), isNull);
  });

  test('sudah masuk: login, daftar, dan splash mengarah ke beranda', () {
    const state = SessionAuthenticated(user);

    expect(sessionRedirect(state, AppRoutes.login), AppRoutes.home);
    expect(sessionRedirect(state, AppRoutes.register), AppRoutes.home);
    expect(sessionRedirect(state, AppRoutes.splash), AppRoutes.home);
    expect(sessionRedirect(state, AppRoutes.home), isNull);
  });
}