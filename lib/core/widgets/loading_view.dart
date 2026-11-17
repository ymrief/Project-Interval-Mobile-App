import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: CircularProgressIndicator(semanticsLabel: l10n.commonLoading),
    );
  }
}