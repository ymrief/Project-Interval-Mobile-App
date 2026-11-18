enum DosageForm {
  tablet('TABLET'),
  capsule('CAPSULE'),
  syrup('SYRUP'),
  drops('DROPS'),
  other('OTHER');

  const DosageForm(this.apiValue);

  /// Nilai di JSON (selalu HURUF BESAR, peka huruf besar/kecil).
  final String apiValue;

  /// Nilai yang tidak dikenal (backend menambah enum baru) jatuh ke [other]
  /// supaya daftar tetap tampil, bukan crash.
  static DosageForm fromApi(String? value) => values.firstWhere(
        (f) => f.apiValue == value,
    orElse: () => other,
  );
}

class Medication {
  const Medication({
    required this.id,
    required this.name,
    this.dosage,
    required this.dosageForm,
    this.instructions,
    this.notes,
    this.imageUrl,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Dipakai untuk daftar, detail, create, dan update (bentuknya sama).
  factory Medication.fromJson(Object? data) {
    final map = data as Map<String, dynamic>;
    return Medication(
      id: map['id'] as String,
      name: map['name'] as String,
      dosage: map['dosage'] as String?,
      dosageForm: DosageForm.fromApi(map['dosageForm'] as String?),
      instructions: map['instructions'] as String?,
      notes: map['notes'] as String?,
      imageUrl: map['imageUrl'] as String?,
      isActive: map['isActive'] as bool,
      // Instan UTC; ubah ke zona profil saat ditampilkan (inZone).
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  final String id;
  final String name;
  final String? dosage;
  final DosageForm dosageForm;
  final String? instructions;
  final String? notes;
  final String? imageUrl;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  bool operator ==(Object other) =>
      other is Medication &&
          other.id == id &&
          other.name == name &&
          other.dosage == dosage &&
          other.dosageForm == dosageForm &&
          other.instructions == instructions &&
          other.notes == notes &&
          other.imageUrl == imageUrl &&
          other.isActive == isActive &&
          other.createdAt == createdAt &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    dosage,
    dosageForm,
    instructions,
    notes,
    imageUrl,
    isActive,
    createdAt,
    updatedAt,
  );
}