import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/config/server_address_dialog.dart';
import 'package:interval_app/core/widgets/brand_mark.dart';
import 'package:interval_app/core/widgets/error_view.dart';
import 'package:interval_app/core/widgets/loading_view.dart';
import 'package:interval_app/features/auth/domain/session_state.dart';
import 'package:interval_app/features/auth/presentation/session_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Layar awal selama sesi dipulihkan. Router memindahkan pengguna dari sini
/// begitu hasilnya diketahui; layar ini hanya menampilkan memuat atau error.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final notifier = ref.read(sessionProvider.notifier);

    if (session is SessionRestoreFailed) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ErrorView(error: session.failure, onRetry: notifier.restore),
              ),
              // Di flavor dev, alamat server yang salah adalah penyebab paling umum.
              ServerAddressButton(onChanged: notifier.restore),
              const SizedBox(height: 16),
            ],
          ),
        ),
      );
    }

    return const Scaffold(
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            BrandMark(),
            SizedBox(height: 32),
            SizedBox(height: 48, child: LoadingView()),
          ],
        ),
      ),
    );
  }
}