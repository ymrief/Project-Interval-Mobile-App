import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/features/medication/presentation/medication_error_messages.dart';
import 'package:interval_app/features/medication/presentation/medication_validators.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';

void main() {
  final l10n = AppLocalizationsId();

  group('validator', () {
    test('nama wajib, di-trim, maksimal 150', () {
      expect(validateMedicationName(l10n, 'Paracetamol'), isNull);
      expect(validateMedicationName(l10n, ''), l10n.medicationNameInvalid);
      expect(validateMedicationName(l10n, '   '), l10n.medicationNameInvalid);
      expect(validateMedicationName(l10n, 'a' * 150), isNull);
      expect(validateMedicationName(l10n, 'a' * 151), l10n.medicationNameInvalid);
    });

    test('dosis maksimal 100', () {
      expect(validateMedicationDosage(l10n, 'a' * 100), isNull);
      expect(validateMedicationDosage(l10n, 'a' * 101), l10n.medicationDosageTooLong);
      expect(validateMedicationDosage(l10n, null), isNull);
    });

    test('petunjuk dan catatan maksimal 5000', () {
      expect(validateMedicationLongText(l10n, 'a' * 5000), isNull);
      expect(validateMedicationLongText(l10n, 'a' * 5001), l10n.medicationTextTooLong);
    });

    test('URL gambar: opsional, harus http:// atau https://', () {
      expect(validateMedicationImageUrl(l10n, ''), isNull);
      expect(validateMedicationImageUrl(l10n, 'https://x.test/a.png'), isNull);
      expect(validateMedicationImageUrl(l10n, 'http://x.test/a.png'), isNull);
      expect(validateMedicationImageUrl(l10n, 'ftp://x.test/a.png'), l10n.medicationImageUrlInvalid);
      expect(validateMedicationImageUrl(l10n, 'x.test/a.png'), l10n.medicationImageUrlInvalid);
      expect(
        validateMedicationImageUrl(l10n, 'https://x.test/${'a' * 500}'),
        l10n.medicationImageUrlInvalid,
      );
    });
  });

  group('medicationFormErrors', () {
    test('422 dipetakan dari nama field', () {
      final errors = medicationFormErrors(
        l10n,
        const ValidationFailure(
          fieldErrors: {
            'name': 'Medication name must not be blank',
            'imageUrl': 'Image URL must start with http:// or https://',
            'dosageForm': 'Value must be one of: TABLET, CAPSULE',
            'notes': 'Notes is too long',
          },
        ),
      );

      expect(errors.fields['name'], l10n.medicationNameInvalid);
      expect(errors.fields['imageUrl'], l10n.medicationImageUrlInvalid);
      expect(errors.fields['dosageForm'], l10n.medicationFormInvalid);
      expect(errors.fields['notes'], l10n.medicationTextTooLong);
    });

    test('field tak dikenal menjadi pesan umum', () {
      final errors = medicationFormErrors(
        l10n,
        const ValidationFailure(fieldErrors: {'lainnya': 'x'}),
      );

      expect(errors.fields, isEmpty);
      expect(errors.general, l10n.failureValidation);
    });

    test('kegagalan lain menjadi pesan umum', () {
      final errors = medicationFormErrors(l10n, const NetworkFailure());

      expect(errors.general, l10n.failureNetwork);
    });
  });
}