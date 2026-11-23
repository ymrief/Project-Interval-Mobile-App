import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Lambang aplikasi: kotak gradien dengan ikon obat, dan nama aplikasi.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 72, this.showName = true});

  final double size;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [scheme.primary, scheme.tertiary],
              ),
              borderRadius: BorderRadius.circular(size * 0.3),
            ),
            child: Icon(Icons.medication_rounded, size: size * 0.55, color: scheme.onPrimary),
          ),
        ),
        if (showName) ...[
          const SizedBox(height: 12),
          Text(AppLocalizations.of(context).appName, style: theme.textTheme.headlineMedium),
        ],
      ],
    );
  }
}