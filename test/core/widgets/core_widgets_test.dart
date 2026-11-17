import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/app/localization.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/widgets/empty_view.dart';
import 'package:interval_app/core/widgets/error_view.dart';
import 'package:interval_app/core/widgets/loading_view.dart';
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

  testWidgets('LoadingView menampilkan indikator', (tester) async {
    await tester.pumpWidget(_wrap(const LoadingView()));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('EmptyView menampilkan pesan', (tester) async {
    await tester.pumpWidget(_wrap(const EmptyView(message: 'Belum ada obat')));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada obat'), findsOneWidget);
  });

  testWidgets('ErrorView menampilkan pesan dan memanggil onRetry', (
      tester,
      ) async {
    var retried = 0;
    await tester.pumpWidget(
      _wrap(ErrorView(error: const NetworkFailure(), onRetry: () => retried++)),
    );
    await tester.pumpAndSettle();

    expect(find.text(l10n.failureNetwork), findsOneWidget);

    await tester.tap(find.text(l10n.commonRetry));
    expect(retried, 1);
  });

  testWidgets('ErrorView tanpa onRetry tidak menampilkan tombol', (
      tester,
      ) async {
    await tester.pumpWidget(_wrap(const ErrorView(error: ServerFailure())));
    await tester.pumpAndSettle();

    expect(find.text(l10n.commonRetry), findsNothing);
  });
}