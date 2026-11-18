import 'package:interval_app/core/network/patch_value.dart';
import 'package:interval_app/features/medication/domain/medication.dart';

/// Teks kosong atau hanya spasi dianggap tidak ada (backend memperlakukannya sama).
String? blankToNull(String? raw) {
  final trimmed = raw?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}

/// Body `POST /api/medications`.
class NewMedication {
  const NewMedication({
    required this.name,
    this.dosageForm = DosageForm.other,
    this.dosage,
    this.instructions,
    this.notes,
    this.imageUrl,
  });

  final String name;
  final DosageForm dosageForm;
  final String? dosage;
  final String? instructions;
  final String? notes;
  final String? imageUrl;

  /// Field opsional yang kosong tidak dikirim sama sekali.
  Map<String, Object?> toJson() => {
    'name': name.trim(),
    'dosageForm': dosageForm.apiValue,
    'dosage': ?blankToNull(dosage),
    'instructions': ?blankToNull(instructions),
    'notes': ?blankToNull(notes),
    'imageUrl': ?blankToNull(imageUrl),
  };
}

/// Body `PATCH /api/medications/{id}`. Field wajib (`name`, `dosageForm`,
/// `isActive`) memakai null = tidak berubah. Field nullable memakai
/// [PatchValue] agar "tidak berubah" dan "dikosongkan" bisa dibedakan.
class MedicationPatch {
  const MedicationPatch({
    this.name,
    this.dosageForm,
    this.isActive,
    this.dosage = const Keep(),
    this.instructions = const Keep(),
    this.notes = const Keep(),
    this.imageUrl = const Keep(),
  });

  final String? name;
  final DosageForm? dosageForm;
  final bool? isActive;
  final PatchValue<String> dosage;
  final PatchValue<String> instructions;
  final PatchValue<String> notes;
  final PatchValue<String> imageUrl;

  /// Hanya field yang berubah. [Clear] menghasilkan `null` eksplisit.
  Map<String, Object?> toJson() {
    final json = <String, Object?>{
      'name': ?name,
      'dosageForm': ?dosageForm?.apiValue,
      'isActive': ?isActive,
    };
    dosage.writeTo(json, 'dosage');
    instructions.writeTo(json, 'instructions');
    notes.writeTo(json, 'notes');
    imageUrl.writeTo(json, 'imageUrl');
    return json;
  }

  /// true bila tidak ada yang berubah (tidak perlu memanggil server).
  bool get isEmpty => toJson().isEmpty;
}

/// Membandingkan isian form dengan obat aslinya dan menghasilkan PATCH minimal.
///
/// - Teks tidak berubah: tidak dikirim, sehingga mengubah nama saja tidak
///   menyentuh catatan.
/// - Teks dikosongkan (atau hanya spasi) padahal sebelumnya terisi: [Clear].
/// - Teks kosong dan sebelumnya memang kosong: tidak berubah.
MedicationPatch buildMedicationPatch(
    Medication original, {
      required String name,
      required DosageForm dosageForm,
      required String dosage,
      required String instructions,
      required String notes,
      required String imageUrl,
    }) {
  PatchValue<String> text(String? before, String raw) {
    final after = blankToNull(raw);
    // `before` dinormalisasi juga: server mungkin menyimpan spasi tepi.
    if (after == blankToNull(before)) return const Keep();
    return after == null ? const Clear() : Assign(after);
  }

  final trimmedName = name.trim();
  return MedicationPatch(
    name: trimmedName != original.name ? trimmedName : null,
    dosageForm: dosageForm != original.dosageForm ? dosageForm : null,
    dosage: text(original.dosage, dosage),
    instructions: text(original.instructions, instructions),
    notes: text(original.notes, notes),
    imageUrl: text(original.imageUrl, imageUrl),
  );
}