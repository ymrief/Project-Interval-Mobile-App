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

  static const scheduleNewPattern = '/medications/:id/schedules/new';
  static const scheduleEditPattern = '/medications/:id/schedules/:scheduleId/edit';

  static String scheduleNew(String medicationId) =>
      '/medications/$medicationId/schedules/new';
  static String scheduleEdit(String medicationId, String scheduleId) =>
      '/medications/$medicationId/schedules/$scheduleId/edit';

  static const history = '/history';
  static const logDetailPattern = '/history/:id';
  static const adherence = '/adherence';

  static String logDetail(String id) => '/history/$id';

  static const notificationSettings = '/notifications/settings';
  static const notificationHistory = '/notifications';
}