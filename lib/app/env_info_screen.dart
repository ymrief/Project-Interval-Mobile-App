import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/config/env.dart';
import 'package:interval_app/l10n/app_localizations.dart';

/// Layar sementara untuk memastikan flavor dan base URL benar.
/// Dihapus saat layar login dibuat di Tahap 3.
class EnvInfoScreen extends ConsumerWidget {
  const EnvInfoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final env = ref.watch(envProvider);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(env.appName)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.envFlavorLabel(env.flavor.name)),
            const SizedBox(height: 8),
            Text(l10n.envBaseUrlLabel(env.baseUrl)),
          ],
        ),
      ),
    );
  }
}