import 'dart:async';
import 'package:interval_app/features/notification/application/device_registration.dart';
import 'package:mocktail/mocktail.dart';
import 'package:interval_app/features/notification/application/local_notifier.dart';
import 'package:interval_app/features/notification/application/push_messaging.dart';

class FakePushMessaging implements PushMessaging {
  String? token = 'token-1';
  PushPermission current = PushPermission.notDetermined;
  PushPermission afterRequest = PushPermission.granted;
  PushMessage? initial;
  int permissionRequests = 0;

  final tokenRefresh = StreamController<String>.broadcast();
  final foreground = StreamController<PushMessage>.broadcast();
  final opened = StreamController<PushMessage>.broadcast();

  @override
  Future<String?> getToken() async => token;

  @override
  Stream<String> get onTokenRefresh => tokenRefresh.stream;

  @override
  Stream<PushMessage> get onMessage => foreground.stream;

  @override
  Stream<PushMessage> get onMessageOpenedApp => opened.stream;

  @override
  Future<PushMessage?> getInitialMessage() async => initial;

  @override
  Future<PushPermission> permission() async => current;

  @override
  Future<PushPermission> requestPermission() async {
    permissionRequests++;
    current = afterRequest;
    return afterRequest;
  }
}

class FakeLocalNotifier implements LocalNotifier {
  bool initialized = false;
  final shown = <PushMessage>[];
  String? launch;
  final taps = StreamController<String>.broadcast();

  @override
  Future<void> init() async => initialized = true;

  @override
  Future<void> show(PushMessage message) async => shown.add(message);

  @override
  Stream<String> get onTap => taps.stream;

  @override
  Future<String?> launchPayload() async => launch;
}

PushMessage reminder({String? logId = 'log-1', String sound = 'true'}) => PushMessage(
  title: 'Waktunya minum obat',
  body: 'Paracetamol, 1 tablet',
  data: {
    'type': 'MEDICATION_REMINDER',
    'medicationLogId': ?logId,
    'scheduledAt': '2026-11-12T13:00:00Z',
    'sound': sound,
  },
);

class FakeDeviceRegistration extends Mock implements DeviceRegistration {
  FakeDeviceRegistration() {
    when(() => sync()).thenAnswer((_) async {});
    when(() => unregister()).thenAnswer((_) async {});
  }
}