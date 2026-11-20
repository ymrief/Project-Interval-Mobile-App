import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:interval_app/app/routes.dart';
import 'package:interval_app/features/auth/domain/session_state.dart';
import 'package:interval_app/features/auth/presentation/login_screen.dart';
import 'package:interval_app/features/auth/presentation/register_screen.dart';
import 'package:interval_app/features/auth/presentation/session_controller.dart';
import 'package:interval_app/features/auth/presentation/splash_screen.dart';
import 'package:interval_app/features/dashboard/presentation/home_screen.dart';
import 'package:interval_app/features/medication/presentation/medication_detail_screen.dart';
import 'package:interval_app/features/medication/presentation/medication_form_screen.dart';
import 'package:interval_app/features/medication/presentation/medication_list_screen.dart';
import 'package:interval_app/features/user/presentation/change_password_screen.dart';
import 'package:interval_app/features/user/presentation/profile_screen.dart';
import 'package:interval_app/features/user/presentation/timezone_picker_screen.dart';
import 'package:interval_app/features/schedule/presentation/schedule_form_screen.dart';
import 'package:interval_app/features/tracking/presentation/adherence_screen.dart';
import 'package:interval_app/features/tracking/presentation/history_screen.dart';
import 'package:interval_app/features/tracking/presentation/log_detail_screen.dart';
import 'package:interval_app/features/notification/presentation/notification_history_screen.dart';
import 'package:interval_app/features/notification/presentation/notification_settings_screen.dart';

/// Aturan arah berdasarkan sesi. Fungsi murni agar mudah diuji.
/// Mengembalikan null bila posisi sekarang sudah benar.
String? sessionRedirect(SessionState session, String location) {
  const authPaths = {AppRoutes.login, AppRoutes.register};
  return switch (session) {
    SessionLoading() || SessionRestoreFailed() =>
    location == AppRoutes.splash ? null : AppRoutes.splash,
    SessionUnauthenticated() =>
    authPaths.contains(location) ? null : AppRoutes.login,
    SessionAuthenticated() =>
    (location == AppRoutes.splash || authPaths.contains(location))
        ? AppRoutes.home
        : null,
  };
}

final routerProvider = Provider<GoRouter>((ref) {
  // Router dipicu ulang setiap kali sesi berubah, lalu redirect dievaluasi lagi.
  final refresh = ValueNotifier<int>(0);
  ref.onDispose(refresh.dispose);
  ref.listen(sessionProvider, (_, _) => refresh.value++);

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) =>
        sessionRedirect(ref.read(sessionProvider), state.matchedLocation),
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(path: AppRoutes.register, builder: (_, _) => const RegisterScreen()),
      GoRoute(path: AppRoutes.home, builder: (_, _) => const HomeScreen()),
      GoRoute(path: AppRoutes.profile, builder: (_, _) => const ProfileScreen()),
      GoRoute(
        path: AppRoutes.timezonePicker,
        // Zona terpilih dikirim lewat `extra` agar daftar menandai pilihan saat ini.
        builder: (_, state) => TimezonePickerScreen(selected: state.extra as String?),
      ),
      GoRoute(
        path: AppRoutes.changePassword,
        builder: (_, _) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.medications,
        builder: (_, _) => const MedicationListScreen(),
      ),
      // `/medications/new` HARUS dideklarasikan sebelum `/medications/:id`,
      // kalau tidak "new" dibaca sebagai id.
      GoRoute(
        path: AppRoutes.medicationNew,
        builder: (_, _) => const MedicationFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.medicationDetailPattern,
        builder: (_, state) =>
            MedicationDetailScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.medicationEditPattern,
        builder: (_, state) => MedicationEditScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.scheduleNewPattern,
        builder: (_, state) =>
            ScheduleCreateScreen(medicationId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.scheduleEditPattern,
        builder: (_, state) => ScheduleEditScreen(
          medicationId: state.pathParameters['id']!,
          scheduleId: state.pathParameters['scheduleId']!,
        ),
      ),
      GoRoute(path: AppRoutes.history, builder: (_, _) => const HistoryScreen()),
      GoRoute(
        path: AppRoutes.logDetailPattern,
        builder: (_, state) => LogDetailScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(path: AppRoutes.adherence, builder: (_, _) => const AdherenceScreen()),
      GoRoute(
        path: AppRoutes.notificationSettings,
        builder: (_, _) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.notificationHistory,
        builder: (_, _) => const NotificationHistoryScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});