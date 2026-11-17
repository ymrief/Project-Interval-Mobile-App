import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';

void main() {
  final l10n = AppLocalizationsId();

  test('NetworkFailure memakai pesan koneksi', () {
    expect(failureMessage(l10n, const NetworkFailure()), l10n.failureNetwork);
  });

  test('RateLimitedFailure menyebut jumlah detik', () {
    final text = failureMessage(
      l10n,
      const RateLimitedFailure(retryAfter: Duration(seconds: 30)),
    );

    expect(text, contains('30'));
  });

  test('RateLimitedFailure tanpa retryAfter memakai pesan umum', () {
    expect(
      failureMessage(l10n, const RateLimitedFailure()),
      l10n.failureRateLimitedUnknownWait,
    );
  });

  test('422 aturan bisnis menampilkan pesan server', () {
    expect(
      failureMessage(
        l10n,
        const ValidationFailure(message: 'Cannot revert after MISSED window'),
      ),
      'Cannot revert after MISSED window',
    );
  });

  test('422 dengan error per field memakai pesan umum Indonesia', () {
    expect(
      failureMessage(
        l10n,
        const ValidationFailure(
          message: 'Validation failed',
          fieldErrors: {'name': 'Name is required'},
        ),
      ),
      l10n.failureValidation,
    );
  });

  test('error non-ApiFailure jatuh ke pesan tak terduga', () {
    expect(failureMessage(l10n, StateError('x')), l10n.failureUnknown);
  });
}