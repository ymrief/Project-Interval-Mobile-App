import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:interval_app/app/routes.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/core/widgets/error_view.dart';
import 'package:interval_app/core/widgets/loading_view.dart';
import 'package:interval_app/features/notification/application/push_messaging.dart';
import 'package:interval_app/features/notification/data/notification_repository.dart';
import 'package:interval_app/features/notification/domain/notification_models.dart';
import 'package:interval_app/features/notification/presentation/notification_providers.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final prefs = ref.watch(notificationPreferencesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.notificationSettingsTitle)),
      body: prefs.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
          error: error,
          onRetry: () => ref.invalidate(notificationPreferencesProvider),
        ),
        data: (initial) => _PreferencesForm(initial: initial),
      ),
    );
  }
}

const _presetMinutes = [0, 5, 10, 15, 30, 60];

class _PreferencesForm extends ConsumerStatefulWidget {
  const _PreferencesForm({required this.initial});

  final NotificationPreferences initial;

  @override
  ConsumerState<_PreferencesForm> createState() => _PreferencesFormState();
}

class _PreferencesFormState extends ConsumerState<_PreferencesForm> {
  late NotificationPreferences _prefs;
  late final TextEditingController _custom;
  late final AppLifecycleListener _lifecycle;
  bool _busy = false;
  String? _customError;

  @override
  void initState() {
    super.initState();
    _prefs = widget.initial;
    _custom = TextEditingController(text: '${_prefs.reminderBeforeMinutes}');
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(notificationPermissionProvider),
    );
  }

  @override
  void dispose() {
    _custom.dispose();
    _lifecycle.dispose();
    super.dispose();
  }

  /// Optimistik: tampilan berubah dulu, lalu dikembalikan bila server menolak.
  Future<void> _update({
    bool? notificationsEnabled,
    bool? soundEnabled,
    int? reminderBeforeMinutes,
  }) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(notificationRepositoryProvider);
    final previous = _prefs;

    setState(() {
      _busy = true;
      _customError = null;
      _prefs = previous.copyWith(
        notificationsEnabled: notificationsEnabled,
        soundEnabled: soundEnabled,
        reminderBeforeMinutes: reminderBeforeMinutes,
      );
    });
    try {
      final saved = await repo.updatePreferences(
        notificationsEnabled: notificationsEnabled,
        soundEnabled: soundEnabled,
        reminderBeforeMinutes: reminderBeforeMinutes,
      );
      if (!mounted) return;
      setState(() {
        _prefs = saved;
        _custom.text = '${saved.reminderBeforeMinutes}';
      });
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _prefs = previous;
        if (failure is ValidationFailure &&
            failure.fieldErrors.containsKey('reminderBeforeMinutes')) {
          _customError = l10n.prefReminderInvalid;
        }
      });
      if (_customError == null) {
        messenger.showSnackBar(SnackBar(content: Text(failureMessage(l10n, failure))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _applyCustom() {
    final l10n = AppLocalizations.of(context);
    final minutes = int.tryParse(_custom.text.trim());
    if (minutes == null || minutes < 0 || minutes > 1440) {
      setState(() => _customError = l10n.prefReminderInvalid);
      return;
    }
    if (minutes != _prefs.reminderBeforeMinutes) {
      _update(reminderBeforeMinutes: minutes);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final minutes = _prefs.reminderBeforeMinutes;
    final options = {..._presetMinutes, minutes}.toList()..sort();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _PermissionTile(),
        const Divider(),
        SwitchListTile(
          key: const Key('pref_enabled'),
          title: Text(l10n.prefEnabled),
          subtitle: Text(l10n.prefEnabledSubtitle),
          value: _prefs.notificationsEnabled,
          onChanged: _busy ? null : (v) => _update(notificationsEnabled: v),
        ),
        SwitchListTile(
          key: const Key('pref_sound'),
          title: Text(l10n.prefSound),
          subtitle: Text(l10n.prefSoundNote),
          value: _prefs.soundEnabled,
          onChanged: _busy ? null : (v) => _update(soundEnabled: v),
        ),
        const SizedBox(height: 16),
        Text(l10n.prefReminderBefore, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final value in options)
              ChoiceChip(
                key: Key('pref_minutes_$value'),
                label: Text(
                  value == 0 ? l10n.prefReminderOnTime : l10n.prefReminderMinutes(value),
                ),
                selected: minutes == value,
                onSelected: _busy ? null : (_) => _update(reminderBeforeMinutes: value),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                key: const Key('pref_minutes_custom'),
                controller: _custom,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.prefReminderCustom,
                  errorText: _customError,
                ),
                onChanged: (_) => setState(() => _customError = null),
              ),
            ),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: FilledButton.tonal(
                key: const Key('pref_minutes_apply'),
                onPressed: _busy ? null : _applyCustom,
                child: Text(l10n.prefReminderApply),
              ),
            ),
          ],
        ),
        const Divider(height: 32),
        ListTile(
          key: const Key('pref_open_history'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.history),
          title: Text(l10n.notificationHistoryTitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(AppRoutes.notificationHistory),
        ),
      ],
    );
  }
}

class _PermissionTile extends ConsumerStatefulWidget {
  @override
  ConsumerState<_PermissionTile> createState() => _PermissionTileState();
}

class _PermissionTileState extends ConsumerState<_PermissionTile> {
  bool _requesting = false;

  Future<void> _enable() async {
    setState(() => _requesting = true);
    try {
      await ref.read(pushMessagingProvider).requestPermission();
      ref.invalidate(notificationPermissionProvider);
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final permission = ref.watch(notificationPermissionProvider).value;

    final (icon, text) = switch (permission) {
      PushPermission.granted => (Icons.notifications_active_outlined, l10n.permissionGranted),
      PushPermission.denied => (Icons.notifications_off_outlined, l10n.permissionDenied),
      PushPermission.notDetermined => (Icons.notifications_none, l10n.permissionNotDetermined),
      PushPermission.unavailable => (Icons.block, l10n.permissionUnavailable),
      null => (Icons.notifications_none, ''),
    };

    return ListTile(
      key: const Key('pref_permission'),
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(l10n.permissionTitle),
      subtitle: Text(text),
      trailing: (permission == PushPermission.notDetermined ||
          permission == PushPermission.denied)
          ? FilledButton.tonal(
        key: const Key('pref_permission_enable'),
        onPressed: _requesting ? null : _enable,
        child: Text(l10n.permissionEnable),
      )
          : null,
    );
  }
}