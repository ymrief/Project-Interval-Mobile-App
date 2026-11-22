import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/app/localization.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/core/widgets/error_view.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) => MaterialApp(
  locale: const Locale('id'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: appLocalizationsDelegates,
  home: Scaffold(body: child),
);

void main() {
  final l10n = AppLocalizationsId();

  group('isRetryable', () {
    test('masuk akal diulang: jaringan, server, batas laju, tak terduga', () {
      expect(isRetryable(const NetworkFailure()), isTrue);
      expect(isRetryable(const ServerFailure()), isTrue);
      expect(isRetryable(const RateLimitedFailure()), isTrue);
      expect(isRetryable(const UnknownFailure()), isTrue);
      expect(isRetryable(StateError('x')), isTrue);
    });

    test('hasilnya tidak berubah bila diulang: 404, 401, 403, 409, 422, 400', () {
      expect(isRetryable(const NotFoundFailure()), isFalse);
      expect(isRetryable(const UnauthorizedFailure()), isFalse);
      expect(isRetryable(const ForbiddenFailure()), isFalse);
      expect(isRetryable(const ConflictFailure()), isFalse);
      expect(isRetryable(const ValidationFailure()), isFalse);
      expect(isRetryable(const BadRequestFailure()), isFalse);
    });
  });

  testWidgets('jaringan putus: tombol Coba lagi tampil dan berfungsi', (tester) async {
    var retried = 0;
    await tester.pumpWidget(
      _wrap(ErrorView(error: const NetworkFailure(), onRetry: () => retried++)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.commonRetry));

    expect(retried, 1);
  });

  testWidgets('404: pesan tampil tetapi TANPA tombol Coba lagi', (tester) async {
    await tester.pumpWidget(
      _wrap(ErrorView(error: const NotFoundFailure(), onRetry: () {})),
    );
    await tester.pumpAndSettle();

    expect(find.text(l10n.failureNotFound), findsOneWidget);
    expect(find.text(l10n.commonRetry), findsNothing);
  });
}