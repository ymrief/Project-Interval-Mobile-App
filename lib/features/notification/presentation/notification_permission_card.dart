import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:interval_app/features/notification/application/push_messaging.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Mengajak pengguna mengaktifkan notifikasi. Tampil hanya bila izin belum
/// diberikan DAN pengguna sudah punya obat aktif (saat pengingat benar-benar
/// berguna), bukan saat aplikasi pertama dibuka. Android 13+ meminta izin
/// lewat dialog sistem; setelah ditolak, pengguna diarahkan ke Pengaturan.
class NotificationPermissionCard extends ConsumerStatefulWidget {
  const NotificationPermissionCard({super.key});

  @override
  ConsumerState<NotificationPermissionCard> createState() =>
      _NotificationPermissionCardState();
}

class _NotificationPermissionCardState
    extends ConsumerState<NotificationPermissionCard> {
  late final AppLifecycleListener _lifecycle;
  bool _requesting = false;

  @override
  void initState() {
    super.initState();
    // Pengguna bisa mengaktifkan izin di Pengaturan sistem lalu kembali ke aplikasi.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(notificationPermissionProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _enable() async {
    setState(() => _requesting = true);
    try {
      await ref.read(pushMessagingProvider).requestPermission();
      ref.invalidate(notificationPermissionProvider);
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final permission = ref.watch(notificationPermissionProvider).value;
    final hasActiveMedication = ref.watch(
      dashboardProvider.select((s) => (s.summary?.activeMedicationCount ?? 0) > 0),
    );
    if (!hasActiveMedication ||
        (permission != PushPermission.notDetermined &&
            permission != PushPermission.denied)) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final denied = permission == PushPermission.denied;

    return Card(
      key: const Key('notification_permission_card'),
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.homePermissionTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(denied ? l10n.permissionDenied : l10n.homePermissionBody),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                key: const Key('notification_permission_enable'),
                onPressed: _requesting ? null : _enable,
                child: Text(l10n.permissionEnable),
              ),
            ),
          ],
        ),
      ),
    );
  }
}