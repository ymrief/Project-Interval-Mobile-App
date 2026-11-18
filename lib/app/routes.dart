/// Dipisah dari router.dart agar layar bisa memakainya tanpa impor melingkar.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const home = '/home';
  static const profile = '/profile';
  static const timezonePicker = '/profile/timezone';
  static const changePassword = '/profile/password';

  static const medications = '/medications';
  static const medicationNew = '/medications/new';
  static const medicationDetailPattern = '/medications/:id';
  static const medicationEditPattern = '/medications/:id/edit';

  static String medicationDetail(String id) => '/medications/$id';
  static String medicationEdit(String id) => '/medications/$id/edit';
}