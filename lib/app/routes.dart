/// Dipisah dari router.dart agar layar bisa memakainya tanpa impor melingkar.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const home = '/home';
  static const profile = '/profile';
  static const timezonePicker = '/profile/timezone';
  static const changePassword = '/profile/password';
}