import 'package:interval_app/features/medication/domain/medication.dart';

Medication fakeMedication({
  String id = 'm1',
  String name = 'Paracetamol',
  String? dosage = '500 mg',
  DosageForm dosageForm = DosageForm.tablet,
  String? instructions = 'Diminum setelah makan',
  String? notes = 'Beli di apotek A',
  String? imageUrl,
  bool isActive = true,
}) =>
    Medication(
      id: id,
      name: name,
      dosage: dosage,
      dosageForm: dosageForm,
      instructions: instructions,
      notes: notes,
      imageUrl: imageUrl,
      isActive: isActive,
      createdAt: DateTime.utc(2026, 11, 11, 1),
      updatedAt: DateTime.utc(2026, 11, 11, 1),
    );