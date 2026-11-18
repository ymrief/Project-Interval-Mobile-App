import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/features/user/presentation/password_validators.dart';
import 'package:interval_app/features/user/presentation/profile_error_messages.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';

void main() {
  final l10n = AppLocalizationsId();

  group('updateProfileErrors', () {
    test('fullName dan timezone dipetakan dari nama field', () {
      final errors = updateProfileErrors(
        l10n,
        const ValidationFailure(
          fieldErrors: {
            'fullName': 'Full name must be between 2 and 100 characters',
            'timezone': 'Timezone is not a valid IANA zone id',
          },
        ),
      );

      expect(errors.fields['fullName'], l10n.authValidationFullName);
      expect(errors.fields['timezone'], l10n.profileTimezoneRejected);
    });

    test('field tak dikenal menjadi pesan umum', () {
      final errors = updateProfileErrors(
        l10n,
        const ValidationFailure(fieldErrors: {'lainnya': 'x'}),
      );

      expect(errors.fields, isEmpty);
      expect(errors.general, l10n.failureValidation);
    });

    test('kegagalan jaringan menjadi pesan umum', () {
      final errors = updateProfileErrors(l10n, const NetworkFailure());

      expect(errors.general, l10n.failureNetwork);
    });
  });

  group('changePasswordErrors', () {
    test('currentPassword dan newPassword dipetakan dari nama field', () {
      final errors = changePasswordErrors(
        l10n,
        const ValidationFailure(
          fieldErrors: {
            'currentPassword': 'Password does not match',
            'newPassword': 'New password must be different from the current password',
          },
        ),
      );

      expect(errors.fields['currentPassword'], l10n.passwordCurrentIncorrect);
      expect(errors.fields['newPassword'], l10n.passwordNewRejected);
    });

    test('kegagalan server menjadi pesan umum', () {
      final errors = changePasswordErrors(l10n, const ServerFailure());

      expect(errors.general, l10n.failureServer);
    });
  });

  group('validator kata sandi', () {
    test('kata sandi baru tidak boleh sama dengan yang lama', () {
      expect(
        validateNewPasswordDiffers(l10n, 'samasama123', 'samasama123'),
        l10n.passwordMustDiffer,
      );
      expect(validateNewPasswordDiffers(l10n, 'baru-lain-123', 'lama-123'), isNull);
    });

    test('aturan panjang tetap berlaku', () {
      expect(
        validateNewPasswordDiffers(l10n, 'pendek', 'lama-123'),
        l10n.authValidationPassword,
      );
    });

    test('konfirmasi harus sama', () {
      expect(validatePasswordConfirmation(l10n, 'abc12345', 'abc12345'), isNull);
      expect(
        validatePasswordConfirmation(l10n, 'abc12346', 'abc12345'),
        l10n.passwordConfirmMismatch,
      );
    });
  });
}