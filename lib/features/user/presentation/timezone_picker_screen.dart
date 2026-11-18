import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:interval_app/core/time/clock.dart';
import 'package:interval_app/core/time/timezone_catalog.dart';
import 'package:interval_app/core/widgets/empty_view.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Mengembalikan nama IANA terpilih lewat `context.pop(id)`.
class TimezonePickerScreen extends ConsumerStatefulWidget {
  const TimezonePickerScreen({super.key, this.selected});

  final String? selected;

  @override
  ConsumerState<TimezonePickerScreen> createState() => _TimezonePickerScreenState();
}

class _TimezonePickerScreenState extends ConsumerState<TimezonePickerScreen> {
  late final List<TimezoneOption> _all;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _all = buildTimezoneOptions(ref.read(clockProvider)());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final results = filterTimezoneOptions(_all, _query);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.timezonePickerTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              key: const Key('timezone_search'),
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: l10n.timezoneSearchHint,
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? EmptyView(
              message: l10n.timezoneNoResults,
              icon: Icons.search_off,
            )
                : ListView.builder(
              itemCount: results.length,
              itemBuilder: (context, index) {
                final option = results[index];
                final selected = option.id == widget.selected;
                return ListTile(
                  title: Text(option.id),
                  subtitle: Text(
                    [
                      if (option.abbreviation != null) option.abbreviation!,
                      option.offsetLabel,
                    ].join(' · '),
                  ),
                  selected: selected,
                  trailing: selected ? const Icon(Icons.check) : null,
                  onTap: () => context.pop(option.id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}