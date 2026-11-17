import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/features/auth/presentation/auth_error_messages.dart';
import 'package:interval_app/features/auth/presentation/auth_validators.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';

void main() {
  final l10n = AppLocalizationsId();

  group('validator', () {
    test('email', () {
      expect(validateEmail(l10n, 'budi@example.com'), isNull);
      expect(validateEmail(l10n, '  budi@example.com  '), isNull);
      expect(validateEmail(l10n, ''), l10n.authValidationRequired);
      expect(validateEmail(l10n, 'budi'), l10n.authValidationEmail);
      expect(validateEmail(l10n, '${'a' * 150}@x.co'), l10n.authValidationEmailTooLong);
    });

    test('nama lengkap 2-100 karakter setelah di-trim', () {
      expect(validateFullName(l10n, 'Bu'), isNull);
      expect(validateFullName(l10n, ' B '), l10n.authValidationFullName);
      expect(validateFullName(l10n, 'a' * 101), l10n.authValidationFullName);
    });

    test('kata sandi baru 8-72 karakter', () {
      expect(validateNewPassword(l10n, 'abcdefgh'), isNull);
      expect(validateNewPassword(l10n, 'abcdefg'), l10n.authValidationPassword);
      expect(validateNewPassword(l10n, 'a' * 73), l10n.authValidationPassword);
    });

    test('kata sandi dibatasi 72 BYTE, bukan hanya 72 karakter', () {
      // 40 karakter tetapi 80 byte UTF-8.
      expect(validateNewPassword(l10n, 'é' * 40), l10n.authValidationPassword);
    });

    test('login hanya mensyaratkan terisi', () {
      expect(validateRequired(l10n, 'x'), isNull);
      expect(validateRequired(l10n, ''), l10n.authValidationRequired);
    });
  });

  group('pesan error login', () {
    test('401 berarti kredensial salah', () {
      expect(
        loginErrorMessage(l10n, const UnauthorizedFailure()),
        l10n.authLoginInvalidCredentials,
      );
    });

    test('403 berarti akun nonaktif', () {
      expect(
        loginErrorMessage(l10n, const ForbiddenFailure()),
        l10n.authLoginDeactivated,
      );
    });

    test('429 menyebut lama tunggu', () {
      final text = loginErrorMessage(
        l10n,
        const RateLimitedFailure(retryAfter: Duration(seconds: 90)),
      );

      expect(text, contains('90'));
    });

    test('jaringan putus memakai pesan umum', () {
      expect(
        loginErrorMessage(l10n, const NetworkFailure()),
        l10n.failureNetwork,
      );
    });
  });

  group('pesan error pendaftaran', () {
    test('409 menjadi error di field email', () {
      final errors = registerErrors(l10n, const ConflictFailure());

      expect(errors.fields['email'], l10n.authEmailAlreadyRegistered);
      expect(errors.general, isNull);
    });

    test('422 dipetakan dari nama field, bukan dari teks server', () {
      final errors = registerErrors(
        l10n,
        const ValidationFailure(
          fieldErrors: {'password': 'Password must be between 8 and 72 characters'},
        ),
      );

      expect(errors.fields['password'], l10n.authValidationPassword);
    });

    test('422 pada field yang tidak dikenal menjadi pesan umum', () {
      final errors = registerErrors(
        l10n,
        const ValidationFailure(
          fieldErrors: {'timezone': 'Timezone is not a valid IANA zone id'},
        ),
      );

      expect(errors.fields, isEmpty);
      expect(errors.general, l10n.failureValidation);
    });

    test('kegagalan lain menjadi pesan umum', () {
      final errors = registerErrors(l10n, const ServerFailure());

      expect(errors.general, l10n.failureServer);
    });
  });
}