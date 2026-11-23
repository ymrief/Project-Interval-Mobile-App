import 'package:interval_app/app/theme/tokens.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/core/widgets/icon_badge.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Menampilkan error apa pun (biasanya [ApiFailure]) dengan pesan Indonesia.
/// Tombol coba lagi hanya muncul bila [onRetry] diberikan DAN mengulang masuk
/// akal untuk jenis kegagalan itu (lihat [isRetryable]).
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final retry = onRetry;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconBadge(
              icon: Icons.cloud_off_outlined,
              size: 80,
              background: theme.colorScheme.errorContainer,
              foreground: theme.colorScheme.onErrorContainer,
            ),
            const SizedBox(height: AppSpacing.lg),
            Semantics(
              liveRegion: true,
              child: Text(
                failureMessage(l10n, error),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
            ),
            if (retry != null && isRetryable(error)) ...[
              const SizedBox(height: AppSpacing.lg),
              FilledButton.tonal(onPressed: retry, child: Text(l10n.commonRetry)),
            ],
          ],
        ),
      ),
    );
  }
}