import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/app/router.dart';
import 'package:interval_app/app/routes.dart';
import 'package:interval_app/features/auth/domain/session_state.dart';
import 'package:interval_app/features/auth/presentation/session_controller.dart';
import 'package:interval_app/features/notification/application/device_registration.dart';
import 'package:interval_app/features/notification/application/dose_link_handler.dart';
import 'package:interval_app/features/notification/application/local_notifier.dart';
import 'package:interval_app/features/notification/application/push_messaging.dart';

/// Menghubungkan FCM, notifikasi lokal, pendaftaran perangkat, dan navigasi.
///
/// - Foreground: pesan FCM ditampilkan sendiri sebagai notifikasi lokal.
/// - Background: sistem menampilkan; ketukan masuk lewat `onMessageOpenedApp`.
/// - Terminated: ketukan masuk lewat `getInitialMessage` saat start.
class NotificationCoordinator {
  NotificationCoordinator({
    required this._push,
    required this._local,
    required this._devices,
    required this._isSignedIn,
    required this._openLog,
  });

  final PushMessaging _push;
  final LocalNotifier _local;
  final DeviceRegistration _devices;
  final bool Function() _isSignedIn;
  final void Function(String logId) _openLog;

  final List<StreamSubscription<Object?>> _subscriptions = [];
  StreamSubscription<String>? _tokenRefresh;
  bool _disposed = false;

  /// Berlaku seumur aplikasi (bukan per pengguna): ketukan notifikasi bisa
  /// datang kapan saja, termasuk sebelum sesi pulih.
  Future<void> start() async {
    await _local.init();
    if (_disposed) return;
    _subscriptions
      ..add(_push.onMessage.listen(_onForeground))
      ..add(_push.onMessageOpenedApp.listen(_open))
      ..add(_local.onTap.listen(_openPayload));

    final initial = await _push.getInitialMessage();
    if (initial != null) _open(initial);
    final launch = await _local.launchPayload();
    if (launch != null) _openPayload(launch);
  }

  /// Sesi dimulai: daftarkan token dan pantau pergantiannya.
  Future<void> onSignedIn() async {
    await _tokenRefresh?.cancel();
    // Berlangganan lebih dulu agar pergantian token di tengah sync tidak terlewat.
    _tokenRefresh = _push.onTokenRefresh.listen((_) => unawaited(_devices.sync()));
    await _devices.sync();
  }

  void onSignedOut() {
    _tokenRefresh?.cancel();
    _tokenRefresh = null;
  }

  void _onForeground(PushMessage message) {
    // Setelah keluar, jangan tampilkan pengingat milik akun sebelumnya.
    if (!_isSignedIn()) return;
    unawaited(
      _local.show(message).catchError((Object e) {
        debugPrint('Gagal menampilkan notifikasi lokal: $e');
      }),
    );
  }

  void _open(PushMessage message) {
    final id = message.medicationLogId;
    if (id != null) _openLog(id);
  }

  void _openPayload(String payload) {
    if (payload.isNotEmpty) _openLog(payload);
  }

  void dispose() {
    _disposed = true;
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _tokenRefresh?.cancel();
  }
}

/// Dimulai saat aplikasi dibangun (IntervalApp memantaunya).
final notificationCoordinatorProvider = Provider<NotificationCoordinator>((ref) {
  bool signedIn() => ref.read(sessionProvider) is SessionAuthenticated;

  final handler = DoseLinkHandler(
    openNow: (id) => ref.read(routerProvider).push(AppRoutes.logDetail(id)),
    openAfterStartup: (id) {
      final router = ref.read(routerProvider);
      router.go(AppRoutes.home);
      router.push(AppRoutes.logDetail(id));
    },
  );

  final coordinator = NotificationCoordinator(
    push: ref.watch(pushMessagingProvider),
    local: ref.watch(localNotifierProvider),
    devices: ref.watch(deviceRegistrationProvider),
    isSignedIn: signedIn,
    openLog: (id) => handler.open(id, signedIn: signedIn()),
  );

  ref.listen<SessionState>(sessionProvider, (previous, next) {
    final wasSignedIn = previous is SessionAuthenticated;
    if (next is SessionAuthenticated && !wasSignedIn) {
      unawaited(coordinator.onSignedIn());
      handler.onSignedIn();
    } else if (next is! SessionAuthenticated && wasSignedIn) {
      coordinator.onSignedOut();
    }
    if (next is SessionUnauthenticated) handler.onSignedOut();
  }, fireImmediately: true);

  unawaited(coordinator.start());
  ref.onDispose(coordinator.dispose);
  return coordinator;
});