import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/page_response.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/medication/data/medication_repository.dart';
import 'package:interval_app/features/medication/domain/medication.dart';
import 'package:interval_app/features/medication/domain/medication_input.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/medication_fixtures.dart';

class _MockMedicationRepository extends Mock implements MedicationRepository {}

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

void main() {
  final l10n = AppLocalizationsId();
  late _MockMedicationRepository repo;

  setUpAll(() {
    initTimeSupport();
    registerFallbackValue(const MedicationPatch());
    registerFallbackValue(const NewMedication(name: 'x'));
  });

  setUp(() => repo = _MockMedicationRepository());

  void stubList(List<Medication> items, {int page = 0, int totalPages = 1}) => when(
        () => repo.list(
      page: page,
      size: any(named: 'size'),
      active: any(named: 'active'),
    ),
  ).thenAnswer((_) async => _page(items, page: page, totalPages: totalPages));

  void stubGet(Medication m) =>
      when(() => repo.get(m.id)).thenAnswer((_) async => m);

  Future<void> openList(WidgetTester tester) async {
    await pumpAuthenticatedApp(
      tester,
      overrides: [medicationRepositoryProvider.overrideWithValue(repo)],
    );
    await tester.tap(find.byKey(const Key('home_medications')));
    await tester.pumpAndSettle();
  }

  Future<void> openDetail(WidgetTester tester, Medication m) async {
    stubGet(m);
    await tester.tap(find.byKey(Key('medication_${m.id}')));
    await tester.pumpAndSettle();
  }

  group('daftar', () {
    testWidgets('menampilkan obat, bentuk, dosis, dan lencana dijeda', (tester) async {
      stubList([
        fakeMedication(id: 'm1', name: 'Paracetamol'),
        fakeMedication(id: 'm2', name: 'Amoxicillin', isActive: false),
      ]);
      await openList(tester);

      expect(find.text('Paracetamol'), findsOneWidget);
      expect(find.text('500 mg · Tablet'), findsNWidgets(2));
      final amoxicillin = find.byKey(
        const Key('medication_m2'),
      );

      expect(amoxicillin, findsOneWidget);

      expect(
        find.descendant(
          of: amoxicillin,
          matching: find.text(l10n.medicationPausedBadge),
        ),
        findsOneWidget,
      );
    });

    testWidgets('kosong: pesan sesuai filter', (tester) async {
      stubList(const []);
      await openList(tester);

      expect(find.text(l10n.medicationsEmptyAll), findsOneWidget);

      await tester.tap(find.byKey(const Key('filter_paused')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.medicationsEmptyPaused), findsOneWidget);
    });

    testWidgets('filter Dijeda meminta active=false', (tester) async {
      stubList([fakeMedication()]);
      await openList(tester);

      await tester.tap(find.byKey(const Key('filter_paused')));
      await tester.pumpAndSettle();

      verify(() => repo.list(page: 0, size: 20, active: false)).called(1);
    });

    testWidgets('gagal memuat: pesan dan tombol coba lagi', (tester) async {
      when(
            () => repo.list(
          page: any(named: 'page'),
          size: any(named: 'size'),
          active: any(named: 'active'),
        ),
      ).thenAnswer((_) async => throw const NetworkFailure());
      await openList(tester);

      expect(find.text(l10n.failureNetwork), findsOneWidget);

      stubList([fakeMedication()]);
      await tester.tap(find.text(l10n.commonRetry));
      await tester.pumpAndSettle();

      expect(find.text('Paracetamol'), findsOneWidget);
    });

    testWidgets('menggulir ke bawah memuat halaman berikutnya', (tester) async {
      stubList(
        [for (var i = 0; i < 20; i++) fakeMedication(id: 'm$i', name: 'Obat $i')],
        totalPages: 2,
      );
      stubList(
        [for (var i = 20; i < 23; i++) fakeMedication(id: 'm$i', name: 'Obat $i')],
        page: 1,
        totalPages: 2,
      );
      await openList(tester);
      await tester.binding.setSurfaceSize(const Size(800, 700));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Obat 22'), 400);
      await tester.pumpAndSettle();

      expect(find.text('Obat 22'), findsOneWidget);
      verify(() => repo.list(page: 1, size: 20, active: any(named: 'active'))).called(1);
    });
  });

  group('tambah', () {
    testWidgets('mengirim isian lalu membuka detail obat baru', (tester) async {
      stubList(const []);
      final created = fakeMedication(id: 'baru', name: 'Ibuprofen');
      when(() => repo.create(any())).thenAnswer((_) async => created);
      stubGet(created);
      await openList(tester);

      await tester.tap(find.byKey(const Key('medication_add')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('medication_name')), 'Ibuprofen');
      await tester.enterText(find.byKey(const Key('medication_dosage')), '400 mg');
      await tester.tap(find.byKey(const Key('dosage_form_CAPSULE')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('medication_save')));
      await tester.pumpAndSettle();

      final draft = verify(() => repo.create(captureAny())).captured.single as NewMedication;
      expect(draft.toJson(), {
        'name': 'Ibuprofen',
        'dosageForm': 'CAPSULE',
        'dosage': '400 mg',
      });
      expect(find.text(l10n.medicationDetailTitle), findsOneWidget);
    });

    testWidgets('Simpan nonaktif sampai nama terisi', (tester) async {
      stubList(const []);
      await openList(tester);
      await tester.tap(find.byKey(const Key('medication_add')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<FilledButton>(find.byKey(const Key('medication_save'))).onPressed,
        isNull,
      );
    });

    testWidgets('URL gambar tidak valid ditolak di perangkat', (tester) async {
      stubList(const []);
      await openList(tester);
      await tester.tap(find.byKey(const Key('medication_add')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('medication_name')), 'Ibuprofen');
      await tester.enterText(find.byKey(const Key('medication_image_url')), 'ftp://x.test/a');
      await tester.pump();
      await tester.tap(find.byKey(const Key('medication_save')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.medicationImageUrlInvalid), findsOneWidget);
      verifyNever(() => repo.create(any()));
    });

    testWidgets('422 dari server tampil di bawah field', (tester) async {
      stubList(const []);
      when(() => repo.create(any())).thenAnswer(
            (_) async => throw const ValidationFailure(
          fieldErrors: {'name': 'Medication name must not be blank'},
        ),
      );
      await openList(tester);
      await tester.tap(find.byKey(const Key('medication_add')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('medication_name')), 'X');
      await tester.pump();
      await tester.tap(find.byKey(const Key('medication_save')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.medicationNameInvalid), findsOneWidget);
    });
  });

  group('ubah', () {
    testWidgets('mengubah nama saja hanya mengirim name', (tester) async {
      final original = fakeMedication();
      stubList([original]);
      final updated = fakeMedication(name: 'Paracetamol Forte');
      when(() => repo.update(any(), any())).thenAnswer((_) async => updated);
      await openList(tester);
      await openDetail(tester, original);
      stubGet(updated);

      await tester.tap(find.byKey(const Key('medication_edit')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('medication_name')),
        'Paracetamol Forte',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('medication_save')));
      await tester.pumpAndSettle();

      final patch = verify(() => repo.update(any(), captureAny())).captured.single
      as MedicationPatch;
      expect(patch.toJson(), {'name': 'Paracetamol Forte'});
      expect(find.text('Paracetamol Forte'), findsWidgets);
      // Catatan dan petunjuk tetap ada di detail.
      expect(find.text('Beli di apotek A'), findsOneWidget);
    });

    testWidgets('mengosongkan catatan mengirim null eksplisit', (tester) async {
      final original = fakeMedication();
      stubList([original]);
      final updated = fakeMedication(notes: null);
      when(() => repo.update(any(), any())).thenAnswer((_) async => updated);
      await openList(tester);
      await openDetail(tester, original);
      stubGet(updated);

      await tester.tap(find.byKey(const Key('medication_edit')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('medication_notes')), '');
      await tester.pump();
      await tester.tap(find.byKey(const Key('medication_save')));
      await tester.pumpAndSettle();

      final patch = verify(() => repo.update(any(), captureAny())).captured.single
      as MedicationPatch;
      expect(patch.toJson(), {'notes': null});
      // Petunjuk tidak tersentuh; catatan hilang dari detail.
      expect(find.text('Diminum setelah makan'), findsOneWidget);
      expect(find.text('Beli di apotek A'), findsNothing);
    });

    testWidgets('Simpan nonaktif selama tidak ada perubahan', (tester) async {
      final original = fakeMedication();
      stubList([original]);
      await openList(tester);
      await openDetail(tester, original);

      await tester.tap(find.byKey(const Key('medication_edit')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<FilledButton>(find.byKey(const Key('medication_save'))).onPressed,
        isNull,
      );
    });
  });

  group('detail', () {
    testWidgets('menampilkan semua isian dan tanggal di zona profil', (tester) async {
      final m = fakeMedication();
      stubList([m]);
      await openList(tester);
      await openDetail(tester, m);

      expect(find.text('500 mg'), findsOneWidget);
      expect(find.text('Diminum setelah makan'), findsOneWidget);
      expect(find.text('Beli di apotek A'), findsOneWidget);
      expect(find.text(l10n.medicationCreatedAt('11 Nov 2026')), findsOneWidget);
    });

    testWidgets('menjeda: hanya mengirim isActive, tombol berganti, daftar ikut berubah', (tester) async {
      final m = fakeMedication();
      stubList([m]);
      final paused = fakeMedication(isActive: false);
      when(() => repo.update(any(), any())).thenAnswer((_) async => paused);
      await openList(tester);
      await openDetail(tester, m);
      stubGet(paused);

      await tester.tap(find.byKey(const Key('medication_toggle_active')));
      await tester.pumpAndSettle();

      final patch = verify(() => repo.update(any(), captureAny())).captured.single
      as MedicationPatch;
      expect(patch.toJson(), {'isActive': false});
      expect(find.text(l10n.medicationResume), findsOneWidget);
      expect(find.text(l10n.medicationPausedBadge), findsOneWidget);
    });

    testWidgets('menghapus: konfirmasi, lalu kembali ke daftar tanpa obat itu', (tester) async {
      final m = fakeMedication();
      stubList([m]);
      when(() => repo.delete(any())).thenAnswer((_) async {});
      await openList(tester);
      await openDetail(tester, m);

      await tester.tap(find.byKey(const Key('medication_delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('medication_delete_confirm')));
      await tester.pumpAndSettle();

      verify(() => repo.delete('m1')).called(1);
      expect(find.text(l10n.medicationsEmptyAll), findsOneWidget);
    });

    testWidgets('Batal pada konfirmasi tidak menghapus', (tester) async {
      final m = fakeMedication();
      stubList([m]);
      await openList(tester);
      await openDetail(tester, m);

      await tester.tap(find.byKey(const Key('medication_delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.commonCancel));
      await tester.pumpAndSettle();

      verifyNever(() => repo.delete(any()));
      expect(find.text(l10n.medicationDetailTitle), findsOneWidget);
    });

    testWidgets('obat tidak ditemukan (404): pesan tampil', (tester) async {
      final m = fakeMedication();
      stubList([m]);
      when(() => repo.get('m1')).thenAnswer((_) async => throw const NotFoundFailure());
      await openList(tester);

      await tester.tap(find.byKey(Key('medication_${m.id}')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.failureNotFound), findsOneWidget);
    });
  });
}