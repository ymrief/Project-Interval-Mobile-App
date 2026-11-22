import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/core/widgets/error_view.dart';
import 'package:interval_app/features/tracking/domain/adherence_report.dart';
import 'package:interval_app/features/tracking/domain/history_filter.dart';
import 'package:interval_app/features/tracking/presentation/date_range_picker.dart';
import 'package:interval_app/features/tracking/presentation/medication_filter.dart';
import 'package:interval_app/features/tracking/presentation/tracking_providers.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

String _percent(AppLocalizations l10n, double? value) =>
    value == null ? l10n.summaryNoValue : '${NumberFormat('0.##', 'id').format(value)}%';

class AdherenceScreen extends ConsumerWidget {
  const AdherenceScreen({super.key});

  Future<void> _pickCustom(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final range = ref.read(adherenceRangeProvider);

    final picked = await ref.read(dateRangePickerProvider).pick(
      context,
      initial: range,
      first: DateTime.utc(2020),
      last: shiftDays(range.to, 365),
    );
    if (picked == null) return;
    if (!picked.withinLimit) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.historyRangeTooLong)));
      return;
    }
    ref.read(adherenceFilterProvider.notifier).setPreset(RangePreset.custom, custom: picked);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final filter = ref.watch(adherenceFilterProvider);
    final range = ref.watch(adherenceRangeProvider);
    final report = ref.watch(adherenceReportProvider);
    final trend = ref.watch(adherenceTrendProvider);
    final controller = ref.read(adherenceFilterProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.adherenceTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final (preset, label) in [
                (RangePreset.last30Days, l10n.historyRangeLast30),
                (RangePreset.last7Days, l10n.historyRangeLast7),
              ])
                ChoiceChip(
                  key: Key('range_${preset.name}'),
                  label: Text(label),
                  selected: filter.preset == preset,
                  onSelected: (_) => controller.setPreset(preset),
                ),
              ChoiceChip(
                key: const Key('range_custom'),
                label: Text(l10n.historyRangeCustom),
                selected: filter.preset == RangePreset.custom,
                onSelected: (_) => _pickCustom(context, ref),
              ),
            ],
          ),
          const SizedBox(height: 8),
          MedicationFilterButton(
            key: const Key('adherence_medication'),
            selectedId: filter.medicationId,
            onChanged: controller.setMedication,
          ),
          const SizedBox(height: 8),
          Text(
            key: const Key('adherence_range_text'),
            l10n.historyRangeText(
              formatDateShortId(range.from),
              formatDateShortId(range.to),
            ),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          report.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => ErrorView(
              error: error,
              onRetry: () {
                ref.invalidate(adherenceReportProvider);
                ref.invalidate(adherenceTrendProvider);
              },
            ),
            data: (r) => _ReportCard(report: r),
          ),
          const SizedBox(height: 24),
          Text(l10n.adherenceTrend, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          trend.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => Row(
              children: [
                Expanded(child: Text(l10n.adherenceTrendFailed)),
                TextButton(
                  key: const Key('trend_retry'),
                  onPressed: () => ref.invalidate(adherenceTrendProvider),
                  child: Text(l10n.commonRetry),
                ),
              ],
            ),
            data: (points) => _TrendChart(points: points),
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report});

  final AdherenceReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.adherenceHeadline, style: theme.textTheme.titleMedium),
            Text(
              _percent(l10n, report.adherencePercentage),
              key: const Key('adherence_percentage'),
              style: theme.textTheme.displaySmall,
            ),
            const SizedBox(height: 4),
            Text(l10n.adherenceFormula, style: theme.textTheme.bodySmall),
            const SizedBox(height: 16),
            Row(
              children: [
                _Count(key: const Key('adherence_count_taken'), value: report.taken, label: l10n.summaryTaken),
                _Count(key: const Key('adherence_count_skipped'), value: report.skipped, label: l10n.summarySkipped),
                _Count(key: const Key('adherence_count_missed'), value: report.missed, label: l10n.summaryMissed),
                _Count(key: const Key('adherence_count_pending'), value: report.pending, label: l10n.summaryPending),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${l10n.adherenceTotal}: ${report.totalScheduled}',
              key: const Key('adherence_count_total'),
            ),
            const SizedBox(height: 16),
            Text(l10n.adherenceDistribution, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            report.totalScheduled == 0
                ? Text(l10n.adherenceNoData, key: const Key('adherence_no_data'))
                : _DistributionBar(report: report),
          ],
        ),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({super.key, required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text('$value', style: theme.textTheme.headlineSmall),
          Text(label, style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/// Batang bertumpuk: bagian tiap status sebanding dengan jumlahnya.
class _DistributionBar extends StatelessWidget {
  const _DistributionBar({required this.report});

  final AdherenceReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final segments = [
      (report.taken, scheme.primary, l10n.summaryTaken),
      (report.skipped, scheme.tertiary, l10n.summarySkipped),
      (report.missed, scheme.error, l10n.summaryMissed),
      (report.pending, scheme.outline, l10n.summaryPending),
    ].where((s) => s.$1 > 0).toList();

    return Semantics(
      label: segments.map((s) => '${s.$3} ${s.$1}').join(', '),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              key: const Key('adherence_distribution'),
              height: 16,
              child: Row(
                children: [
                  for (final s in segments)
                  // Expanded dengan flex = jumlah dosis: lebar sebanding.
                    Expanded(flex: s.$1, child: ColoredBox(color: s.$2)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            children: [
              for (final s in segments)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: s.$2, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 4),
                    Text('${s.$3} ${s.$1}', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Batang adherence per periode. Tinggi batang sebanding dengan persentase;
/// periode tanpa dosis yang dihitung (null) tampil sebagai strip tanpa batang.
class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.points});

  final List<TrendPoint> points;

  static const _barHeight = 120.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final bucketDays = points.isEmpty ? 1 : points.first.range.days;

    if (points.every((p) => p.report.adherencePercentage == null)) {
      return Text(l10n.adherenceNoData, key: const Key('trend_no_data'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          key: const Key('trend_chart'),
          // Label di atas dan di bawah batang ikut membesar mengikuti skala teks;
          // tinggi tetap akan meluap pada skala 2x.
          height: _barHeight + 44 * math.max(1.0, MediaQuery.textScalerOf(context).scale(1)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < points.length; i++)
                Expanded(
                  child: Semantics(
                    label:
                    '${formatDayMonthId(points[i].range.from)}: ${_percent(l10n, points[i].report.adherencePercentage)}',
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          points[i].report.adherencePercentage == null
                              ? l10n.summaryNoValue
                              : '${points[i].report.adherencePercentage!.round()}',
                          style: theme.textTheme.labelSmall,
                        ),
                        const SizedBox(height: 2),
                        SizedBox(
                          height: _barHeight,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: points[i].report.adherencePercentage == null
                                ? const SizedBox.shrink()
                                : FractionallySizedBox(
                              heightFactor:
                              (points[i].report.adherencePercentage! / 100).clamp(0.02, 1.0),
                              child: Container(
                                key: Key('trend_bar_$i'),
                                margin: const EdgeInsets.symmetric(horizontal: 2),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            formatDayMonthId(points[i].range.from),
                            style: theme.textTheme.labelSmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(l10n.adherenceTrendBucket(bucketDays), style: theme.textTheme.bodySmall),
      ],
    );
  }
}