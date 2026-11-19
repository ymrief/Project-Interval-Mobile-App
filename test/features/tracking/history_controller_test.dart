import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/page_response.dart';
import 'package:interval_app/core/time/clock.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/tracking/data/tracking_repository.dart';
import 'package:interval_app/features/tracking/domain/history_filter.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/features/tracking/domain/medication_log.dart';
import 'package:interval_app/features/tracking/presentation/history_controller.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/tracking_fixtures.dart';

class _MockTrackingRepository extends Mock implements TrackingRepository {}

List<MedicationLog> _logs(int from, int count, {LogStatus status = LogStatus.taken}) => [
  for (var i = from; i < from + count; i++)
    fakeHistoryLog(id: 'l$i', name: 'Obat $i', status: status),
];

PageResponse<MedicationLog> _page(
    List<MedicationLog> items, {
      int page = 0,
      int totalPages = 1,
      int? total,
    }) =>
    PageResponse(
      items: items,
      page: page,
      size: 20,
      totalItems: total ?? items.length,
      totalPages: totalPages,
    );

void main() {
  late _MockTrackingRepository tracking;
  late DateTime now;

  // 12 Nov 2026 13:00 UTC = tanggal lokal 2026-11-12 di Jakarta.
  final defaultRange = DateRange(DateTime.utc(2026, 10, 14), DateTime.utc(2026, 11, 12));

  setUpAll(() {
    initTimeSupport();
    registerFallbackValue(defaultRange);
  });

  setUp(() {
    tracking = _MockTrackingRepository();
    now = DateTime.utc(2026, 11, 12, 13);
  });

  ProviderContainer container() {
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        trackingRepositoryProvider.overrideWithValue(tracking),
        currentUserIdProvider.overrideWithValue('u1'),
        currentTimezoneProvider.overrideWithValue('Asia/Jakarta'),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  void stubList({
    int page = 0,
    DateRange? range,
    LogStatus? status,
    String? medicationId,
    required PageResponse<MedicationLog> result,
  }) =>
      when(
            () => tracking.list(
          page: page,
          size: 20,
          range: range ?? defaultRange,
          status: status,
          medicationId: medicationId,
        ),
      ).thenAnswer((_) async => result);

  Future<HistoryListState> loaded(ProviderContainer c) {
    final done = Completer<HistoryListState>();
    c.listen<HistoryListState>(historyListProvider, (_, next) {
      if (!next.loadingFirst && !done.isCompleted) done.complete(next);
    }, fireImmediately: true);
    return done.future;
  }

  test('memuat halaman pertama dengan rentang 30 hari EKSPLISIT yang berakhir hari ini', () async {
    stubList(result: _page(_logs(0, 3), total: 3));
    final c = container();

    final state = await loaded(c);

    expect(state.items.map((l) => l.id), ['l0', 'l1', 'l2']);
    expect(state.range, defaultRange);
    expect(state.totalItems, 3);
    verify(
          () => tracking.list(page: 0, size: 20, range: defaultRange, status: null, medicationId: null),
    ).called(1);
  });

  test('gagal memuat awal: error tercatat dan bisa dicoba lagi', () async {
    when(() => tracking.list(
      page: any(named: 'page'),
      size: any(named: 'size'),
      range: any(named: 'range'),
      status: any(named: 'status'),
      medicationId: any(named: 'medicationId'),
    )).thenAnswer((_) async => throw const NetworkFailure());
    final c = container();

    final failed = await loaded(c);
    expect(failed.firstError, isA<NetworkFailure>());

    stubList(result: _page(_logs(0, 2)));
    await c.read(historyListProvider.notifier).reload();

    expect(c.read(historyListProvider).firstError, isNull);
    expect(c.read(historyListProvider).items, hasLength(2));
  });

  group('filter', () {
    test('status: memuat ulang dengan status, daftar lama dibuang', () async {
      stubList(result: _page(_logs(0, 3)));
      stubList(status: LogStatus.missed, result: _page(_logs(10, 1, status: LogStatus.missed)));
      final c = container();
      await loaded(c);

      c.read(historyListProvider.notifier).setFilter(
        c.read(historyListProvider).filter.withStatus(LogStatus.missed),
      );
      await loaded(c);

      expect(c.read(historyListProvider).items.single.id, 'l10');
      verify(
            () => tracking.list(page: 0, size: 20, range: defaultRange, status: LogStatus.missed, medicationId: null),
      ).called(1);
    });

    test('preset 7 hari memakai rentang 7 hari', () async {
      final last7 = DateRange(DateTime.utc(2026, 11, 6), DateTime.utc(2026, 11, 12));
      stubList(result: _page(_logs(0, 3)));
      stubList(range: last7, result: _page(_logs(0, 1)));
      final c = container();
      await loaded(c);

      c.read(historyListProvider.notifier).setFilter(
        c.read(historyListProvider).filter.withPreset(RangePreset.last7Days),
      );
      await loaded(c);

      expect(c.read(historyListProvider).range, last7);
    });

    test('preset mendatang menjangkau 2 hari ke depan', () async {
      final upcoming = DateRange(DateTime.utc(2026, 11, 12), DateTime.utc(2026, 11, 14));
      stubList(result: _page(_logs(0, 1)));
      stubList(range: upcoming, result: _page(_logs(5, 2, status: LogStatus.pending)));
      final c = container();
      await loaded(c);

      c.read(historyListProvider.notifier).setFilter(
        c.read(historyListProvider).filter.withPreset(RangePreset.upcoming),
      );
      await loaded(c);

      expect(c.read(historyListProvider).items, hasLength(2));
    });

    test('obat: medicationId dikirim', () async {
      stubList(result: _page(_logs(0, 1)));
      stubList(medicationId: 'm9', result: _page(_logs(3, 1)));
      final c = container();
      await loaded(c);

      c.read(historyListProvider.notifier).setFilter(
        c.read(historyListProvider).filter.withMedication('m9'),
      );
      await loaded(c);

      expect(c.read(historyListProvider).items.single.id, 'l3');
    });

    test('respons filter lama yang terlambat diabaikan', () async {
      final slow = Completer<PageResponse<MedicationLog>>();
      when(() => tracking.list(page: 0, size: 20, range: defaultRange, status: null, medicationId: null))
          .thenAnswer((_) => slow.future);
      stubList(status: LogStatus.skipped, result: _page(_logs(50, 1, status: LogStatus.skipped)));
      final c = container();
      c.read(historyListProvider); // pemuatan awal yang lambat
      await Future<void>.delayed(Duration.zero);

      c.read(historyListProvider.notifier).setFilter(
        c.read(historyListProvider).filter.withStatus(LogStatus.skipped),
      );
      await loaded(c);
      slow.complete(_page(_logs(0, 3)));
      await Future<void>.delayed(Duration.zero);

      expect(c.read(historyListProvider).items.map((l) => l.id), ['l50']);
    });
  });

  group('memuat lanjutan', () {
    test('menambahkan halaman berikutnya dan berhenti di halaman terakhir', () async {
      stubList(result: _page(_logs(0, 20), totalPages: 2, total: 25));
      stubList(page: 1, result: _page(_logs(20, 5), page: 1, totalPages: 2, total: 25));
      final c = container();
      await loaded(c);

      await c.read(historyListProvider.notifier).loadMore();

      final state = c.read(historyListProvider);
      expect(state.items, hasLength(25));
      expect(state.hasMore, isFalse);
      expect(state.totalItems, 25);
    });

    test('item keluar dari filter: halaman dihitung dari jumlah item dan tidak ada yang terlewat', () async {
      stubList(status: LogStatus.taken, result: _page(_logs(0, 20), totalPages: 2, total: 25));
      stubList(result: _page(const []));
      final c = container();
      await loaded(c);
      final notifier = c.read(historyListProvider.notifier);
      notifier.setFilter(c.read(historyListProvider).filter.withStatus(LogStatus.taken));
      await loaded(c);

      // l5 berubah menjadi SKIPPED di layar detail: keluar dari filter TAKEN (19 item tersisa).
      notifier.upsert(fakeHistoryLog(id: 'l5', status: LogStatus.skipped));
      expect(c.read(historyListProvider).items, hasLength(19));

      // Server kini mengembalikan m20 di halaman 0 karena l5 tidak lagi TAKEN.
      stubList(
        status: LogStatus.taken,
        result: _page([..._logs(0, 5), ..._logs(6, 14), ..._logs(20, 1)], totalPages: 2, total: 24),
      );
      await notifier.loadMore();

      final ids = c.read(historyListProvider).items.map((l) => l.id).toList();
      expect(ids, hasLength(20));
      expect(ids, contains('l20')); // yang terlewat bila memakai page+1
      expect(ids, isNot(contains('l5')));
      expect(ids.toSet(), hasLength(20));
    });

    test('memakai rentang yang SAMA walau tengah malam terlewati di antaranya', () async {
      stubList(result: _page(_logs(0, 20), totalPages: 2));
      stubList(page: 1, result: _page(_logs(20, 2), page: 1, totalPages: 2));
      final c = container();
      await loaded(c);

      now = DateTime.utc(2026, 11, 12, 17, 0, 5); // lewat tengah malam WIB
      await c.read(historyListProvider.notifier).loadMore();

      verify(() => tracking.list(page: 1, size: 20, range: defaultRange, status: null, medicationId: null))
          .called(1);
    });

    test('gagal: moreError terisi dan tidak mencoba lagi sendiri', () async {
      stubList(result: _page(_logs(0, 20), totalPages: 2));
      final c = container();
      await loaded(c);
      when(() => tracking.list(page: 1, size: 20, range: defaultRange, status: null, medicationId: null))
          .thenAnswer((_) async => throw const NetworkFailure());
      final notifier = c.read(historyListProvider.notifier);

      await notifier.loadMore();
      await notifier.loadMore(); // diabaikan sampai pengguna menekan coba lagi

      expect(c.read(historyListProvider).moreError, isA<NetworkFailure>());
      verify(() => tracking.list(page: 1, size: 20, range: defaultRange, status: null, medicationId: null))
          .called(1);
    });
  });

  group('upsert', () {
    test('mengganti log di tempatnya', () async {
      stubList(result: _page(_logs(0, 3)));
      final c = container();
      await loaded(c);

      c.read(historyListProvider.notifier)
          .upsert(fakeHistoryLog(id: 'l1', name: 'Obat 1', notes: 'Catatan baru'));

      expect(c.read(historyListProvider).items[1].notes, 'Catatan baru');
      expect(c.read(historyListProvider).items.map((l) => l.id), ['l0', 'l1', 'l2']);
    });

    test('status tidak lagi cocok filter: keluar dari daftar dan total berkurang', () async {
      stubList(result: _page(_logs(0, 2)));
      stubList(status: LogStatus.taken, result: _page(_logs(0, 2), total: 2));
      final c = container();
      await loaded(c);
      c.read(historyListProvider.notifier).setFilter(
        c.read(historyListProvider).filter.withStatus(LogStatus.taken),
      );
      await loaded(c);

      c.read(historyListProvider.notifier)
          .upsert(fakeHistoryLog(id: 'l0', status: LogStatus.skipped));

      final state = c.read(historyListProvider);
      expect(state.items.map((l) => l.id), ['l1']);
      expect(state.totalItems, 1);
    });

    test('log yang tidak ada di daftar diabaikan', () async {
      stubList(result: _page(_logs(0, 2)));
      final c = container();
      await loaded(c);

      c.read(historyListProvider.notifier).upsert(fakeHistoryLog(id: 'asing'));

      expect(c.read(historyListProvider).items, hasLength(2));
    });
  });
}