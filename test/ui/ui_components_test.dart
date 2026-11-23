import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/app/localization.dart';
import 'package:interval_app/app/theme/app_theme.dart';
import 'package:interval_app/app/theme/status_colors.dart';
import 'package:interval_app/core/widgets/empty_view.dart';
import 'package:interval_app/core/widgets/initials.dart';
import 'package:interval_app/core/widgets/tinted_badge.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/features/tracking/presentation/status_chip.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme,
  locale: const Locale('id'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: appLocalizationsDelegates,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  final l10n = AppLocalizationsId();

  group('initialsOf', () {
    test('dua kata pertama, huruf besar', () {
      expect(initialsOf('Budi Santoso'), 'BS');
      expect(initialsOf('budi santoso wijaya'), 'BS');
    });

    test('satu kata, spasi berlebih, dan kosong', () {
      expect(initialsOf('Budi'), 'B');
      expect(initialsOf('  Budi   Santoso  '), 'BS');
      expect(initialsOf(''), '?');
      expect(initialsOf('   '), '?');
    });
  });

  group('StatusColors', () {
    test('tiap status punya warna aksen yang berbeda', () {
      for (final colors in [StatusColors.light, StatusColors.dark]) {
        final accents = {for (final s in LogStatus.values) colors.forStatus(s).accent};
        expect(accents, hasLength(LogStatus.values.length));
      }
    });

    test('lerp antara terang dan gelap menghasilkan warna di antaranya', () {
      final mid = StatusColors.light.lerp(StatusColors.dark, 0.5);

      expect(mid.taken.accent, isNot(StatusColors.light.taken.accent));
      expect(mid.taken.accent, isNot(StatusColors.dark.taken.accent));
    });

    testWidgets('tanpa ekstensi di tema: jatuh ke palet bawaan, tidak melempar', (tester) async {
      late StatusColors found;
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) {
              found = StatusColors.of(context);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(found.taken.accent, StatusColors.light.taken.accent);
    });

    testWidgets('mode gelap tanpa ekstensi memakai palet gelap', (tester) async {
      late StatusColors found;
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) {
              found = StatusColors.of(context);
              return const SizedBox();
            },
          ),
          theme: ThemeData(brightness: Brightness.dark),
        ),
      );

      expect(found.taken.accent, StatusColors.dark.taken.accent);
    });
  });

  group('AppTheme', () {
    test('terang dan gelap sama-sama memuat ekstensi warna status', () {
      expect(AppTheme.light().extension<StatusColors>(), isNotNull);
      expect(AppTheme.dark().extension<StatusColors>(), isNotNull);
      expect(AppTheme.dark().extension<StatusColors>()!.taken.accent, StatusColors.dark.taken.accent);
    });

    test('kecerahan skema mengikuti mode', () {
      expect(AppTheme.light().colorScheme.brightness, Brightness.light);
      expect(AppTheme.dark().colorScheme.brightness, Brightness.dark);
    });
  });

  group('StatusChip', () {
    for (final status in LogStatus.values) {
      testWidgets('menampilkan label status ${status.name}', (tester) async {
        await tester.pumpWidget(_wrap(StatusChip(status: status), theme: AppTheme.light()));
        await tester.pumpAndSettle();

        final labels = {
          LogStatus.pending: l10n.logStatusPending,
          LogStatus.taken: l10n.logStatusTaken,
          LogStatus.skipped: l10n.logStatusSkipped,
          LogStatus.missed: l10n.logStatusMissed,
          LogStatus.cancelled: l10n.logStatusCancelled,
        };
        expect(find.text(labels[status]!), findsOneWidget);
      });
    }

    testWidgets('latar lencana mengikuti palet status', (tester) async {
      await tester.pumpWidget(_wrap(const StatusChip(status: LogStatus.missed), theme: AppTheme.light()));
      await tester.pumpAndSettle();

      final decoration = tester.widget<DecoratedBox>(
        find.descendant(of: find.byType(TintedBadge), matching: find.byType(DecoratedBox)),
      ).decoration as BoxDecoration;

      expect(decoration.color, StatusColors.light.missed.container);
    });
  });

  testWidgets('EmptyView menampilkan pesan dan aksi', (tester) async {
    await tester.pumpWidget(
      _wrap(
        EmptyView(message: 'Belum ada obat', action: FilledButton(onPressed: () {}, child: const Text('Tambah'))),
        theme: AppTheme.light(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada obat'), findsOneWidget);
    expect(find.text('Tambah'), findsOneWidget);
  });
}