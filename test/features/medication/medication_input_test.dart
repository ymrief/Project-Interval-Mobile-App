import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/patch_value.dart';
import 'package:interval_app/features/medication/domain/medication.dart';
import 'package:interval_app/features/medication/domain/medication_input.dart';

import '../../helpers/medication_fixtures.dart';

void main() {
  // Obat asli: semua teks opsional terisi.
  final original = fakeMedication();

  MedicationPatch patchFor({
    String? name,
    DosageForm? dosageForm,
    String? dosage,
    String? instructions,
    String? notes,
    String? imageUrl,
    Medication? from,
  }) {
    final base = from ?? original;
    return buildMedicationPatch(
      base,
      name: name ?? base.name,
      dosageForm: dosageForm ?? base.dosageForm,
      dosage: dosage ?? base.dosage ?? '',
      instructions: instructions ?? base.instructions ?? '',
      notes: notes ?? base.notes ?? '',
      imageUrl: imageUrl ?? base.imageUrl ?? '',
    );
  }

  group('buildMedicationPatch', () {
    test('tanpa perubahan: kosong, tidak ada yang dikirim', () {
      final patch = patchFor();

      expect(patch.isEmpty, isTrue);
      expect(patch.toJson(), isEmpty);
    });

    test('mengubah nama saja TIDAK menyentuh catatan dan petunjuk', () {
      final patch = patchFor(name: 'Paracetamol Forte');

      expect(patch.toJson(), {'name': 'Paracetamol Forte'});
      expect(patch.toJson().containsKey('notes'), isFalse);
      expect(patch.toJson().containsKey('instructions'), isFalse);
    });

    test('mengosongkan catatan mengirim null eksplisit', () {
      final patch = patchFor(notes: '');

      expect(patch.toJson(), {'notes': null});
      expect(patch.toJson().containsKey('notes'), isTrue);
    });

    test('catatan berisi spasi saja juga dianggap dikosongkan', () {
      final patch = patchFor(notes: '   ');

      expect(patch.toJson(), {'notes': null});
    });

    test('teks kosong pada field yang memang kosong: tidak berubah', () {
      final bare = fakeMedication(
        dosage: null,
        instructions: null,
        notes: null,
      );

      final patch = patchFor(from: bare, notes: '  ');

      expect(patch.isEmpty, isTrue);
    });

    test('mengisi field yang tadinya kosong mengirim nilainya (di-trim)', () {
      final bare = fakeMedication(notes: null);

      final patch = patchFor(from: bare, notes: '  Simpan di kulkas ');

      expect(patch.toJson(), {'notes': 'Simpan di kulkas'});
    });

    test('mengubah catatan mengirim nilai baru', () {
      final patch = patchFor(notes: 'Catatan baru');

      expect(patch.toJson(), {'notes': 'Catatan baru'});
    });

    test('bentuk obat dikirim sebagai nilai enum HURUF BESAR', () {
      final patch = patchFor(dosageForm: DosageForm.syrup);

      expect(patch.toJson(), {'dosageForm': 'SYRUP'});
    });

    test('beberapa perubahan sekaligus hanya memuat yang berubah', () {
      final patch = patchFor(name: 'Baru', dosage: '', imageUrl: 'https://x.test/a.png');

      expect(patch.toJson(), {
        'name': 'Baru',
        'dosage': null,
        'imageUrl': 'https://x.test/a.png',
      });
    });

    test('spasi tepi pada nilai server tidak dianggap perubahan', () {
      final padded = fakeMedication(notes: '  Catatan  ');

      final patch = patchFor(from: padded, notes: 'Catatan');

      expect(patch.isEmpty, isTrue);
    });
  });

  group('MedicationPatch', () {
    test('menjeda hanya mengirim isActive', () {
      expect(const MedicationPatch(isActive: false).toJson(), {'isActive': false});
    });

    test('Keep tidak menulis, Assign menulis nilai, Clear menulis null', () {
      final json = <String, Object?>{};
      const Keep<String>().writeTo(json, 'a');
      const Assign('x').writeTo(json, 'b');
      const Clear<String>().writeTo(json, 'c');

      expect(json, {'b': 'x', 'c': null});
    });
  });

  group('NewMedication', () {
    test('field opsional yang kosong tidak dikirim', () {
      const draft = NewMedication(
        name: '  Amoxicillin ',
        dosageForm: DosageForm.capsule,
        dosage: '  ',
        notes: '',
      );

      expect(draft.toJson(), {'name': 'Amoxicillin', 'dosageForm': 'CAPSULE'});
    });

    test('field opsional yang terisi dikirim dalam bentuk di-trim', () {
      const draft = NewMedication(name: 'A', dosage: ' 500 mg ', instructions: ' x ');

      expect(draft.toJson(), {
        'name': 'A',
        'dosageForm': 'OTHER',
        'dosage': '500 mg',
        'instructions': 'x',
      });
    });
  });

  test('DosageForm.fromApi: nilai tak dikenal jatuh ke OTHER', () {
    expect(DosageForm.fromApi('SYRUP'), DosageForm.syrup);
    expect(DosageForm.fromApi('PATCH'), DosageForm.other);
    expect(DosageForm.fromApi(null), DosageForm.other);
  });

  test('Medication.fromJson membaca semua field dan waktu sebagai instan UTC', () {
    final m = Medication.fromJson({
      'id': 'm9',
      'name': 'Paracetamol',
      'dosage': '500 mg',
      'dosageForm': 'TABLET',
      'instructions': null,
      'notes': null,
      'imageUrl': null,
      'isActive': false,
      'createdAt': '2026-11-11T08:00:00+07:00',
      'updatedAt': '2026-11-11T09:30:00+07:00',
      'fieldBaru': 'diabaikan',
    });

    expect(m.id, 'm9');
    expect(m.isActive, isFalse);
    expect(m.instructions, isNull);
    expect(m.createdAt, DateTime.utc(2026, 11, 11, 1));
  });
}