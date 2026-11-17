import 'package:flutter_riverpod/flutter_riverpod.dart';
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
    return Scaffold(
      body: session is SessionRestoreFailed
          ? ErrorView(
        error: session.failure,
        onRetry: () => ref.read(sessionProvider.notifier).restore(),
      )
          : const LoadingView(),
    );
  }
}