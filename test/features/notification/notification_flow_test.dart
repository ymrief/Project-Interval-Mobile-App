import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/page_response.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/dashboard/data/dashboard_repository.dart';
import 'package:interval_app/features/notification/application/push_messaging.dart';
import 'package:interval_app/features/notification/data/notification_repository.dart';
import 'package:interval_app/features/notification/domain/notification_models.dart';
import 'package:interval_app/features/tracking/data/tracking_repository.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/dashboard_fixtures.dart';
import '../../helpers/fake_push.dart';
import '../../helpers/tracking_fixtures.dart';

class _MockNotificationRepository extends Mock implements NotificationRepository {}

class _MockDashboardRepository extends Mock implements DashboardRepository {}

class _MockTrackingRepository extends Mock implements TrackingRepository {}

NotificationHistoryItem _item(
    String id, {
      DeliveryStatus status = DeliveryStatus.sent,
      NotificationType type = NotificationType.medicationReminder,
      String? logId = 'l1',
      String? error,
    }) =>
    NotificationHistoryItem(
      id: id,
      medicationLogId: logId,
      type: type,
      deliveryStatus: status,
      sentAt: status == DeliveryStatus.sent ? DateTime.utc(2026, 11, 12, 13, 0, 2) : null,
      errorMessage: error,
      createdAt: DateTime.utc(2026, 11, 12, 13),
    );

void main() {
  final l10n = AppLocalizationsId();
  late _MockNotificationRepository notifications;
  late _MockDashboardRepository dashboard;
  late _MockTrackingRepository tracking;
  late FakePushMessaging push;

  setUpAll(initTimeSupport);

  setUp(() {
    notifications = _MockNotificationRepository();
    dashboard = _MockDashboardRepository();
    tracking = _MockTrackingRepository();
    push = FakePushMessaging();
    when(() => dashboard.today()).thenAnswer((_) async => const []);
    when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary());
  });

  void stubPrefs([NotificationPreferences? prefs]) => when(() => notifications.getPreferences())
      .thenAnswer((_) async => prefs ?? const NotificationPreferences(
    notificationsEnabled: true,
    soundEnabled: true,
    reminderBeforeMinutes: 0,
  ));

  void stubHistory(List<NotificationHistoryItem> items) => when(
        () => notifications.history(
      page: any(named: 'page'),
      size: any(named: 'size'),
      deliveryStatus: any(named: 'deliveryStatus'),
    ),
  ).thenAnswer(
        (_) async => PageResponse(
      items: items,
      page: 0,
      size: 20,
      totalItems: items.length,
      totalPages: 1,
    ),
  );

  Future<void> pump(WidgetTester tester) => pumpAuthenticatedApp(
    tester,
    dashboardRepository: dashboard,
    push: push,
    overrides: [
      notificationRepositoryProvider.overrideWithValue(notifications),
      trackingRepositoryProvider.overrideWithValue(tracking),
    ],
  );

  Future<void> openSettings(WidgetTester tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('home_profile_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile_notifications')));
    await tester.pumpAndSettle();
  }

  group('kartu izin di Beranda', () {
    testWidgets('tampil bila izin belum diberikan dan ada obat aktif; mengaktifkan meminta izin', (tester) async {
      push.current = PushPermission.notDetermined;
      await pump(tester);

      expect(find.byKey(const Key('notification_permission_card')), findsOneWidget);

      await tester.tap(find.byKey(const Key('notification_permission_enable')));
      await tester.pumpAndSettle();

      expect(push.permissionRequests, 1);
      expect(find.byKey(const Key('notification_permission_card')), findsNothing);
    });

    testWidgets('ditolak: kartu menjelaskan cara mengaktifkan lewat Pengaturan', (tester) async {
      push.current = PushPermission.denied;
      push.afterRequest = PushPermission.denied;
      await pump(tester);

      expect(find.text(l10n.permissionDenied), findsOneWidget);

      await tester.tap(find.byKey(const Key('notification_permission_enable')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('notification_permission_card')), findsOneWidget);
    });

    testWidgets('tidak tampil bila izin sudah diberikan', (tester) async {
      push.current = PushPermission.granted;
      await pump(tester);

      expect(find.byKey(const Key('notification_permission_card')), findsNothing);
    });

    testWidgets('tidak tampil bila belum ada obat aktif', (tester) async {
      when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary(active: 0));
      push.current = PushPermission.notDetermined;
      await pump(tester);

      expect(find.byKey(const Key('notification_permission_card')), findsNothing);
    });

    testWidgets('tidak tampil bila Firebase tidak aktif', (tester) async {
      push.current = PushPermission.unavailable;
      await pump(tester);

      expect(find.byKey(const Key('notification_permission_card')), findsNothing);
    });
  });

  group('pengaturan', () {
    testWidgets('menampilkan nilai dari server dan status izin', (tester) async {
      stubPrefs(const NotificationPreferences(
        notificationsEnabled: true,
        soundEnabled: false,
        reminderBeforeMinutes: 10,
      ));
      push.current = PushPermission.granted;
      await openSettings(tester);

      expect(tester.widget<SwitchListTile>(find.byKey(const Key('pref_enabled'))).value, isTrue);
      expect(tester.widget<SwitchListTile>(find.byKey(const Key('pref_sound'))).value, isFalse);
      expect(
        tester.widget<ChoiceChip>(find.byKey(const Key('pref_minutes_10'))).selected,
        isTrue,
      );
      expect(find.text(l10n.permissionGranted), findsOneWidget);
    });

    testWidgets('mematikan notifikasi hanya mengirim notificationsEnabled', (tester) async {
      stubPrefs();
      when(() => notifications.updatePreferences(
        notificationsEnabled: any(named: 'notificationsEnabled'),
        soundEnabled: any(named: 'soundEnabled'),
        reminderBeforeMinutes: any(named: 'reminderBeforeMinutes'),
      )).thenAnswer((_) async => const NotificationPreferences(
        notificationsEnabled: false,
        soundEnabled: true,
        reminderBeforeMinutes: 0,
      ));
      await openSettings(tester);

      await tester.tap(find.byKey(const Key('pref_enabled')));
      await tester.pumpAndSettle();

      verify(() => notifications.updatePreferences(notificationsEnabled: false)).called(1);
      expect(tester.widget<SwitchListTile>(find.byKey(const Key('pref_enabled'))).value, isFalse);
    });

    testWidgets('gagal: nilai dikembalikan dan pesan tampil', (tester) async {
      stubPrefs();
      when(() => notifications.updatePreferences(
        notificationsEnabled: any(named: 'notificationsEnabled'),
        soundEnabled: any(named: 'soundEnabled'),
        reminderBeforeMinutes: any(named: 'reminderBeforeMinutes'),
      )).thenAnswer((_) async => throw const NetworkFailure());
      await openSettings(tester);

      await tester.tap(find.byKey(const Key('pref_sound')));
      await tester.pumpAndSettle();

      expect(tester.widget<SwitchListTile>(find.byKey(const Key('pref_sound'))).value, isTrue);
      expect(find.text(l10n.failureNetwork), findsOneWidget);
    });

    testWidgets('pilihan menit tercepat dikirim, 0 berarti tepat waktu saja', (tester) async {
      stubPrefs(const NotificationPreferences(
        notificationsEnabled: true,
        soundEnabled: true,
        reminderBeforeMinutes: 10,
      ));
      when(() => notifications.updatePreferences(
        notificationsEnabled: any(named: 'notificationsEnabled'),
        soundEnabled: any(named: 'soundEnabled'),
        reminderBeforeMinutes: any(named: 'reminderBeforeMinutes'),
      )).thenAnswer((_) async => const NotificationPreferences(
        notificationsEnabled: true,
        soundEnabled: true,
        reminderBeforeMinutes: 0,
      ));
      await openSettings(tester);

      await tester.tap(find.byKey(const Key('pref_minutes_0')));
      await tester.pumpAndSettle();

      verify(() => notifications.updatePreferences(reminderBeforeMinutes: 0)).called(1);
    });

    testWidgets('menit kustom 0-1440: nilai di luar rentang ditolak tanpa memanggil server', (tester) async {
      stubPrefs();
      await openSettings(tester);

      await tester.enterText(find.byKey(const Key('pref_minutes_custom')), '1441');
      await tester.tap(find.byKey(const Key('pref_minutes_apply')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.prefReminderInvalid), findsOneWidget);
      verifyNever(() => notifications.updatePreferences(
        notificationsEnabled: any(named: 'notificationsEnabled'),
        soundEnabled: any(named: 'soundEnabled'),
        reminderBeforeMinutes: any(named: 'reminderBeforeMinutes'),
      ));
    });

    testWidgets('menit kustom yang sah dikirim', (tester) async {
      stubPrefs();
      when(() => notifications.updatePreferences(
        notificationsEnabled: any(named: 'notificationsEnabled'),
        soundEnabled: any(named: 'soundEnabled'),
        reminderBeforeMinutes: any(named: 'reminderBeforeMinutes'),
      )).thenAnswer((_) async => const NotificationPreferences(
        notificationsEnabled: true,
        soundEnabled: true,
        reminderBeforeMinutes: 45,
      ));
      await openSettings(tester);

      await tester.enterText(find.byKey(const Key('pref_minutes_custom')), '45');
      await tester.tap(find.byKey(const Key('pref_minutes_apply')));
      await tester.pumpAndSettle();

      verify(() => notifications.updatePreferences(reminderBeforeMinutes: 45)).called(1);
      expect(
        tester.widget<ChoiceChip>(find.byKey(const Key('pref_minutes_45'))).selected,
        isTrue,
      );
    });

    testWidgets('422 dari server pada menit: pesan di bawah kolom', (tester) async {
      stubPrefs();
      when(() => notifications.updatePreferences(
        notificationsEnabled: any(named: 'notificationsEnabled'),
        soundEnabled: any(named: 'soundEnabled'),
        reminderBeforeMinutes: any(named: 'reminderBeforeMinutes'),
      )).thenAnswer(
            (_) async => throw const ValidationFailure(
          fieldErrors: {'reminderBeforeMinutes': 'Value must be between 0 and 1440'},
        ),
      );
      await openSettings(tester);

      await tester.tap(find.byKey(const Key('pref_minutes_15')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.prefReminderInvalid), findsOneWidget);
    });

    testWidgets('izin: tombol Aktifkan hanya bila belum diberikan', (tester) async {
      stubPrefs();
      push.current = PushPermission.notDetermined;
      await openSettings(tester);

      expect(find.byKey(const Key('pref_permission_enable')), findsOneWidget);
    });
  });

  group('riwayat notifikasi', () {
    Future<void> openHistory(WidgetTester tester) async {
      stubPrefs();
      await openSettings(tester);
      await tester.tap(find.byKey(const Key('pref_open_history')));
      await tester.pumpAndSettle();
    }

    testWidgets('menampilkan tipe, waktu zona profil, dan status pengiriman', (tester) async {
      stubHistory([
        _item('n1'),
        _item('n2', status: DeliveryStatus.failed, type: NotificationType.preReminder, error: 'Requested entity was not found'),
      ]);
      await openHistory(tester);

      expect(find.text(l10n.notificationTypeReminder), findsOneWidget);
      expect(find.text(l10n.notificationTypePre), findsOneWidget);
      expect(find.textContaining('12 Nov 2026 · 20:00'), findsWidgets);
      expect(find.text(l10n.deliverySent), findsWidgets);
      expect(find.textContaining('Requested entity was not found'), findsOneWidget);
    });

    testWidgets('filter status pengiriman meminta status itu', (tester) async {
      stubHistory([_item('n1')]);
      await openHistory(tester);
      clearInteractions(notifications);

      await tester.tap(find.byKey(const Key('delivery_FAILED')));
      await tester.pumpAndSettle();

      verify(() => notifications.history(page: 0, size: 20, deliveryStatus: DeliveryStatus.failed))
          .called(1);
    });

    testWidgets('kosong: pesan', (tester) async {
      stubHistory(const []);
      await openHistory(tester);

      expect(find.text(l10n.notificationHistoryEmpty), findsOneWidget);
    });

    testWidgets('mengetuk notifikasi membuka layar dosisnya', (tester) async {
      stubHistory([_item('n1', logId: 'l1')]);
      when(() => tracking.get('l1')).thenAnswer((_) async => fakeHistoryLog());
      await openHistory(tester);

      await tester.tap(find.byKey(const Key('notification_n1')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.logDetailTitle), findsOneWidget);
    });

    testWidgets('dosis yang sudah dihapus (tanpa medicationLogId) tidak bisa dibuka', (tester) async {
      stubHistory([_item('n1', logId: null)]);
      await openHistory(tester);

      await tester.tap(find.byKey(const Key('notification_n1')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.logDetailTitle), findsNothing);
    });

    testWidgets('gagal memuat: pesan dan coba lagi', (tester) async {
      when(
            () => notifications.history(
          page: any(named: 'page'),
          size: any(named: 'size'),
          deliveryStatus: any(named: 'deliveryStatus'),
        ),
      ).thenAnswer((_) async => throw const NetworkFailure());
      await openHistory(tester);
      expect(find.text(l10n.failureNetwork), findsOneWidget);

      stubHistory([_item('n1')]);
      await tester.tap(find.text(l10n.commonRetry));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('notification_n1')), findsOneWidget);
    });
  });
}