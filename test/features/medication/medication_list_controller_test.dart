import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/page_response.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/medication/data/medication_repository.dart';
import 'package:interval_app/features/medication/domain/medication.dart';
import 'package:interval_app/features/medication/presentation/medication_list_controller.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/medication_fixtures.dart';

class _MockMedicationRepository extends Mock implements MedicationRepository {}

List<Medication> _meds(int from, int count) => [
  for (var i = from; i < from + count; i++) fakeMedication(id: 'm$i', name: 'Obat $i'),
];

PageResponse<Medication> _page(
    List<Medication> items, {
      int page = 0,
      int totalPages = 1,
    }) =>
    PageResponse(
      items: items,
      page: page,
      size: 20,
      totalItems: items.length,
      totalPages: totalPages,
    );

ProviderContainer _container(MedicationRepository repo) {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      medicationRepositoryProvider.overrideWithValue(repo),
      currentUserIdProvider.overrideWithValue('u1'),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

/// Menunggu sampai pemuatan halaman pertama (yang berjalan sendiri setelah build) selesai.
Future<MedicationListState> _loaded(ProviderContainer c) {
  final done = Completer<MedicationListState>();
  c.listen<MedicationListState>(medicationListProvider, (_, next) {
    if (!next.loadingFirst && !done.isCompleted) done.complete(next);
  }, fireImmediately: true);
  return done.future;
}

void main() {
  late _MockMedicationRepository repo;

  setUp(() => repo = _MockMedicationRepository());

  void stubList({
    int page = 0,
    bool? active,
    required PageResponse<Medication> result,
  }) =>
      when(() => repo.list(page: page, size: 20, active: active))
          .thenAnswer((_) async => result);

  test('memuat halaman pertama saat dibuat', () async {
    stubList(result: _page(_meds(0, 3)));
    final c = _container(repo);

    final state = await _loaded(c);

    expect(state.items.map((m) => m.id), ['m0', 'm1', 'm2']);
    expect(state.hasMore, isFalse);
    verify(() => repo.list(page: 0, size: 20, active: null)).called(1);
  });

  test('gagal memuat awal: error disimpan dan bisa dicoba lagi', () async {
    when(() => repo.list(page: 0, size: 20, active: null))
        .thenAnswer((_) async => throw const NetworkFailure());
    final c = _container(repo);

    final failed = await _loaded(c);
    expect(failed.firstError, isA<NetworkFailure>());
    expect(failed.items, isEmpty);

    stubList(result: _page(_meds(0, 2)));
    await c.read(medicationListProvider.notifier).reload();

    expect(c.read(medicationListProvider).firstError, isNull);
    expect(c.read(medicationListProvider).items, hasLength(2));
  });

  group('memuat lanjutan', () {
    test('menambahkan halaman berikutnya dan berhenti di halaman terakhir', () async {
      stubList(result: _page(_meds(0, 20), totalPages: 2));
      stubList(page: 1, result: _page(_meds(20, 5), page: 1, totalPages: 2));
      final c = _container(repo);
      await _loaded(c);

      await c.read(medicationListProvider.notifier).loadMore();

      final state = c.read(medicationListProvider);
      expect(state.items, hasLength(25));
      expect(state.hasMore, isFalse);

      await c.read(medicationListProvider.notifier).loadMore(); // tidak ada lagi
      verify(() => repo.list(page: 1, size: 20, active: null)).called(1);
    });

    test('setelah item dihapus, halaman dihitung dari jumlah item (tidak ada yang terlewat)', () async {
      stubList(result: _page(_meds(0, 20), totalPages: 2));
      final c = _container(repo);
      await _loaded(c);

      // Server kini memuat m20 di halaman 0 karena m5 sudah terhapus.
      final shifted = [..._meds(0, 5), ..._meds(6, 14), ..._meds(20, 1)];
      stubList(result: _page(shifted, totalPages: 2));
      final notifier = c.read(medicationListProvider.notifier)..remove('m5');
      expect(c.read(medicationListProvider).items, hasLength(19));

      await notifier.loadMore();

      final ids = c.read(medicationListProvider).items.map((m) => m.id).toList();
      expect(ids, hasLength(20));
      expect(ids, contains('m20')); // item yang akan terlewat bila memakai page+1
      expect(ids, isNot(contains('m5')));
      expect(ids.toSet(), hasLength(20)); // tanpa duplikat
      verify(() => repo.list(page: 0, size: 20, active: null)).called(2);
    });

    test('gagal: moreError terisi dan tidak mencoba lagi sendiri', () async {
      stubList(result: _page(_meds(0, 20), totalPages: 2));
      final c = _container(repo);
      await _loaded(c);
      when(() => repo.list(page: 1, size: 20, active: null))
          .thenAnswer((_) async => throw const NetworkFailure());
      final notifier = c.read(medicationListProvider.notifier);

      await notifier.loadMore();
      await notifier.loadMore(); // diabaikan sampai pengguna menekan coba lagi

      expect(c.read(medicationListProvider).moreError, isA<NetworkFailure>());
      expect(c.read(medicationListProvider).items, hasLength(20));
      verify(() => repo.list(page: 1, size: 20, active: null)).called(1);

      stubList(page: 1, result: _page(_meds(20, 2), page: 1, totalPages: 2));
      await notifier.retryLoadMore();

      expect(c.read(medicationListProvider).moreError, isNull);
      expect(c.read(medicationListProvider).items, hasLength(22));
    });
  });

  group('filter', () {
    test('mengganti filter memuat ulang dengan parameter active', () async {
      stubList(result: _page(_meds(0, 3)));
      stubList(active: true, result: _page(_meds(10, 1)));
      final c = _container(repo);
      await _loaded(c);

      c.read(medicationListProvider.notifier).setFilter(MedicationFilter.active);
      await _loaded(c);

      expect(c.read(medicationListProvider).items.single.id, 'm10');
      verify(() => repo.list(page: 0, size: 20, active: true)).called(1);
    });

    test('respons filter lama yang terlambat diabaikan', () async {
      final slow = Completer<PageResponse<Medication>>();
      when(() => repo.list(page: 0, size: 20, active: null)).thenAnswer((_) => slow.future);
      stubList(active: false, result: _page(_meds(50, 1)));
      final c = _container(repo);
      c.read(medicationListProvider); // memulai pemuatan awal yang lambat
      await Future<void>.delayed(Duration.zero);

      c.read(medicationListProvider.notifier).setFilter(MedicationFilter.paused);
      await _loaded(c);
      slow.complete(_page(_meds(0, 3)));
      await Future<void>.delayed(Duration.zero);

      final state = c.read(medicationListProvider);
      expect(state.filter, MedicationFilter.paused);
      expect(state.items.map((m) => m.id), ['m50']);
    });
  });

  group('refresh', () {
    test('berhasil: mengganti daftar tanpa layar memuat', () async {
      stubList(result: _page(_meds(0, 2)));
      final c = _container(repo);
      await _loaded(c);
      stubList(result: _page(_meds(0, 4)));

      final failure = await c.read(medicationListProvider.notifier).refresh();

      expect(failure, isNull);
      expect(c.read(medicationListProvider).items, hasLength(4));
    });

    test('gagal: daftar lama dipertahankan dan kegagalan dikembalikan', () async {
      stubList(result: _page(_meds(0, 2)));
      final c = _container(repo);
      await _loaded(c);
      when(() => repo.list(page: 0, size: 20, active: null))
          .thenAnswer((_) async => throw const NetworkFailure());

      final failure = await c.read(medicationListProvider.notifier).refresh();

      expect(failure, isA<NetworkFailure>());
      final state = c.read(medicationListProvider);
      expect(state.items, hasLength(2));
      expect(state.firstError, isNull);
    });
  });

  group('upsert dan remove', () {
    test('mengganti item di tempatnya (urutan tetap)', () async {
      stubList(result: _page(_meds(0, 3)));
      final c = _container(repo);
      await _loaded(c);

      c.read(medicationListProvider.notifier)
          .upsert(fakeMedication(id: 'm1', name: 'Berganti nama'));

      final items = c.read(medicationListProvider).items;
      expect(items.map((m) => m.id), ['m0', 'm1', 'm2']);
      expect(items[1].name, 'Berganti nama');
    });

    test('obat baru dimasukkan paling atas', () async {
      stubList(result: _page(_meds(0, 2)));
      final c = _container(repo);
      await _loaded(c);

      c.read(medicationListProvider.notifier).upsert(fakeMedication(id: 'baru'));

      expect(c.read(medicationListProvider).items.first.id, 'baru');
    });

    test('dijeda saat filter Aktif: keluar dari daftar', () async {
      stubList(result: _page(_meds(0, 2)));
      stubList(active: true, result: _page(_meds(0, 2)));
      final c = _container(repo);
      await _loaded(c);
      final notifier = c.read(medicationListProvider.notifier)
        ..setFilter(MedicationFilter.active);
      await _loaded(c);

      notifier.upsert(fakeMedication(id: 'm0', isActive: false));

      expect(c.read(medicationListProvider).items.map((m) => m.id), ['m1']);
    });

    test('obat baru yang tidak cocok filter tidak dimasukkan', () async {
      stubList(active: false, result: _page(const []));
      stubList(result: _page(_meds(0, 1)));
      final c = _container(repo);
      await _loaded(c);
      c.read(medicationListProvider.notifier).setFilter(MedicationFilter.paused);
      await _loaded(c);

      c.read(medicationListProvider.notifier).upsert(fakeMedication(id: 'baru'));

      expect(c.read(medicationListProvider).items, isEmpty);
    });

    test('remove menghapus item', () async {
      stubList(result: _page(_meds(0, 3)));
      final c = _container(repo);
      await _loaded(c);

      c.read(medicationListProvider.notifier).remove('m1');

      expect(c.read(medicationListProvider).items.map((m) => m.id), ['m0', 'm2']);
    });
  });
}