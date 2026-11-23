import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/network_status.dart';
import 'package:interval_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:interval_app/core/config/api_base_url.dart';
import 'package:interval_app/core/config/env.dart';

/// Kunci ScaffoldMessenger tingkat aplikasi: SnackBar dan banner tampil di
/// Scaffold mana pun yang sedang aktif, termasuk saat berpindah layar.
final rootMessengerKeyProvider = Provider<GlobalKey<ScaffoldMessengerState>>(
      (ref) => GlobalKey<ScaffoldMessengerState>(),
);

/// Menampilkan banner "tanpa jaringan" selama request terakhir gagal menyambung,
/// dan menyembunyikannya begitu ada request yang berhasil. Memakai MaterialBanner
/// agar tata letak per layar diurus framework (tidak perlu mengatur inset).
final offlineBannerProvider = Provider<void>((ref) {
  final key = ref.watch(rootMessengerKeyProvider);
  ref.listen<bool>(networkOnlineProvider, (previous, online) {
    final messenger = key.currentState;
    if (messenger == null) return;
    messenger.hideCurrentMaterialBanner();
    if (online) return;

    final context = key.currentContext;
    if (context == null) return;
    final l10n = AppLocalizations.of(context);
    messenger.showMaterialBanner(
      MaterialBanner(
        key: const Key('offline_banner'),
        leading: const Icon(Icons.cloud_off_outlined),
        content: Text(
          ref.read(envProvider).isDev
              ? '${l10n.offlineBanner}\n${ref.read(apiBaseUrlProvider)}'
              : l10n.offlineBanner,
        ),
        actions: [
          TextButton(
            key: const Key('offline_banner_retry'),
            // Beranda adalah sumber data yang paling mungkin tampil; tiap layar
            // lain tetap punya tombol coba lagi sendiri.
            onPressed: () => ref.read(dashboardProvider.notifier).refresh(),
            child: Text(l10n.commonRetry),
          ),
          TextButton(
            key: const Key('offline_banner_close'),
            onPressed: messenger.hideCurrentMaterialBanner,
            child: Text(l10n.commonClose),
          ),
        ],
      ),
    );
  });
});