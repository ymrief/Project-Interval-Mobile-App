import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/core/time/device_timezone.dart';
import 'package:interval_app/features/auth/domain/session_state.dart';
import 'package:interval_app/features/auth/presentation/session_controller.dart';
import 'package:interval_app/features/user/data/user_repository.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Menawarkan memperbarui zona waktu profil bila berbeda dari perangkat.
/// Penting karena jam jadwal dibaca di zona profil: pengguna yang berpindah
/// zona akan menerima pengingat di jam yang salah sampai profil diperbarui.
class TimezoneMismatchBanner extends ConsumerStatefulWidget {
  const TimezoneMismatchBanner({super.key});

  @override
  ConsumerState<TimezoneMismatchBanner> createState() =>
      _TimezoneMismatchBannerState();
}

class _TimezoneMismatchBannerState extends ConsumerState<TimezoneMismatchBanner> {
  late final AppLifecycleListener _lifecycle;

  // Zona perangkat yang sudah diabaikan. Hanya di memori: tawaran muncul lagi
  // pada peluncuran berikutnya, dan segera bila zona perangkat berubah lagi.
  String? _dismissedFor;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    // Pengguna bisa mengubah zona di pengaturan sistem lalu kembali ke aplikasi.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(deviceTimezoneProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _update(String deviceTimezone) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(userRepositoryProvider);
    final session = ref.read(sessionProvider.notifier);

    setState(() => _updating = true);
    try {
      session.updateUser(await repo.updateProfile(timezone: deviceTimezone));
    } on ApiFailure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l10n, failure))));
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final device = ref.watch(deviceTimezoneProvider).value;
    if (session is! SessionAuthenticated ||
        device == null ||
        device == session.user.timezone ||
        device == _dismissedFor) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      key: const Key('timezone_banner'),
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.timezoneMismatchMessage(device, session.user.timezone)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  key: const Key('timezone_banner_dismiss'),
                  onPressed: _updating
                      ? null
                      : () => setState(() => _dismissedFor = device),
                  child: Text(l10n.timezoneMismatchDismiss),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const Key('timezone_banner_update'),
                  onPressed: _updating ? null : () => _update(device),
                  child: Text(l10n.timezoneMismatchUpdate),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}