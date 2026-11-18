import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/network_providers.dart';
import 'package:interval_app/features/schedule/domain/schedule.dart';
import 'package:interval_app/features/schedule/domain/schedule_input.dart';

class ScheduleRepository {
  ScheduleRepository({required this._api});

  final ApiClient _api;

  /// Daftar biasa TANPA paginasi (`data` berupa array), terbaru dulu.
  Future<List<Schedule>> listForMedication(String medicationId) => _api.get(
    '/api/schedules',
    query: {'medicationId': medicationId},
    parse: (data) => [
      for (final item in data as List<dynamic>) Schedule.fromJson(item),
    ],
  );

  Future<Schedule> get(String id) =>
      _api.get('/api/schedules/$id', parse: Schedule.fromJson);

  /// Server menjawab 201; occurrence 48 jam ke depan dibuat otomatis.
  Future<Schedule> create(String medicationId, NewSchedule schedule) => _api.post(
    '/api/medications/$medicationId/schedules',
    body: schedule.toJson(),
    parse: Schedule.fromJson,
  );

  Future<Schedule> update(String id, SchedulePatch patch) => _api.patch(
    '/api/schedules/$id',
    body: patch.toJson(),
    parse: Schedule.fromJson,
  );

  Future<Schedule> setActive(String id, {required bool isActive}) =>
      update(id, SchedulePatch(isActive: isActive));

  /// Soft delete (204); occurrence mendatang dibatalkan.
  Future<void> delete(String id) => _api.send('DELETE', '/api/schedules/$id');
}

final scheduleRepositoryProvider = Provider<ScheduleRepository>(
      (ref) => ScheduleRepository(api: ref.watch(apiClientProvider)),
);