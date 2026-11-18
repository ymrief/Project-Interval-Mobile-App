import 'package:interval_app/features/medication/domain/medication.dart';
import 'package:interval_app/l10n/app_localizations.dart';

extension DosageFormLabel on DosageForm {
  String label(AppLocalizations l10n) => switch (this) {
    DosageForm.tablet => l10n.dosageFormTablet,
    DosageForm.capsule => l10n.dosageFormCapsule,
    DosageForm.syrup => l10n.dosageFormSyrup,
    DosageForm.drops => l10n.dosageFormDrops,
    DosageForm.other => l10n.dosageFormOther,
  };
}