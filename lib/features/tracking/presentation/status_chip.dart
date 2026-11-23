import 'package:interval_app/app/theme/status_colors.dart';
import 'package:interval_app/core/widgets/tinted_badge.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/features/tracking/presentation/log_status_label.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

IconData logStatusIcon(LogStatus status) => switch (status) {
  LogStatus.taken => Icons.check_circle_outline,
  LogStatus.skipped => Icons.skip_next_outlined,
  LogStatus.missed => Icons.error_outline,
  LogStatus.pending => Icons.schedule,
  LogStatus.cancelled => Icons.block,
};

/// Lencana status dosis berwarna. Dipakai di Beranda, riwayat, dan detail.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final LogStatus status;

  @override
  Widget build(BuildContext context) {
    final palette = StatusColors.of(context).forStatus(status);
    return TintedBadge(
      label: status.label(AppLocalizations.of(context)),
      background: palette.container,
      foreground: palette.onContainer,
      icon: logStatusIcon(status),
    );
  }
}