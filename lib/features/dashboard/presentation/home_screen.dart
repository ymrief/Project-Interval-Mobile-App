import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:interval_app/app/routes.dart';
import 'package:interval_app/core/config/env.dart';
import 'package:interval_app/core/storage/auth_tokens.dart';
import 'package:interval_app/core/storage/token_storage.dart';
import 'package:interval_app/features/auth/data/auth_repository.dart';
import 'package:interval_app/features/auth/domain/session_state.dart';
import 'package:interval_app/features/auth/presentation/session_controller.dart';
import 'package:interval_app/features/user/presentation/timezone_mismatch_banner.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:interval_app/features/dashboard/presentation/dashboard_summary_card.dart';
import 'package:interval_app/features/dashboard/presentation/today_doses_section.dart';
import 'package:interval_app/features/notification/presentation/notification_permission_card.dart';
import 'package:interval_app/app/theme/tokens.dart';
import 'package:interval_app/core/widgets/icon_badge.dart';
import 'package:interval_app/core/widgets/initials.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider);
    final user = session is SessionAuthenticated ? session.user : null;
    final env = ref.watch(envProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.homeTitle),
        actions: [
          IconButton(
            key: const Key('home_profile_button'),
            tooltip: l10n.profileTitle,
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.push(AppRoutes.profile),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          final messenger = ScaffoldMessenger.of(context);
          final failure = await ref.read(dashboardProvider.notifier).refresh();
          if (failure != null) {
            messenger.showSnackBar(
              SnackBar(content: Text(failureMessage(l10n, failure))),
            );
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.xxl),
          children: [
            const TimezoneMismatchBanner(),
            const NotificationPermissionCard(),
            if (user != null) ...[
              _GreetingHeader(name: user.fullName, timezone: user.timezone),
              const SizedBox(height: AppSpacing.lg),
            ],
            const DashboardSummaryCard(),
            const SizedBox(height: AppSpacing.xl),
            const TodayDosesSection(),
            const SizedBox(height: AppSpacing.xl),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _QuickAction(
                      key: const Key('home_medications'),
                      icon: Icons.medication_outlined,
                      label: l10n.homeMedications,
                      onTap: () => context.push(AppRoutes.medications),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _QuickAction(
                      key: const Key('home_history'),
                      icon: Icons.history,
                      label: l10n.homeHistory,
                      onTap: () => context.push(AppRoutes.history),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _QuickAction(
                      key: const Key('home_adherence'),
                      icon: Icons.insights_outlined,
                      label: l10n.homeAdherence,
                      onTap: () => context.push(AppRoutes.adherence),
                    ),
                  ),
                ],
              ),
            ),
            if (env.isDev) ...[
              const SizedBox(height: AppSpacing.xxl),
              const _DevTools(),
            ],
          ],
        ),
      ),
    );
  }
}

class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader({required this.name, required this.timezone});

  final String name;
  final String timezone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Row(
      children: [
        CircleAvatar(
          radius: 26,
          backgroundColor: theme.colorScheme.primaryContainer,
          child: ExcludeSemantics(
            child: Text(
              initialsOf(name),
              style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onPrimaryContainer),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.homeGreeting(name), style: theme.textTheme.titleLarge, maxLines: 2),
              Text(
                l10n.homeTimezone(timezone),
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg, horizontal: AppSpacing.sm),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconBadge(icon: icon),
              const SizedBox(height: AppSpacing.sm),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Alat uji khusus dev (teks sengaja tidak dilokalisasi). Access token hanya
/// berlaku 15 menit, jadi tanpa ini refresh token sulit diuji manual.
class _DevTools extends ConsumerStatefulWidget {
  const _DevTools();

  @override
  ConsumerState<_DevTools> createState() => _DevToolsState();
}

class _DevToolsState extends ConsumerState<_DevTools> {
  String _result = '';

  Future<void> _corruptAccessToken() async {
    final store = ref.read(authTokenStoreProvider);
    final current = store.current;
    if (current == null) return;
    await store.save(
      AuthTokens(accessToken: 'token-rusak', refreshToken: current.refreshToken),
    );
    if (mounted) {
      setState(
            () => _result =
        'Access token dirusak. Sekarang jalankan 3 panggilan bersamaan.',
      );
    }
  }

  Future<void> _threeConcurrentCalls() async {
    final store = ref.read(authTokenStoreProvider);
    final repo = ref.read(authRepositoryProvider);
    final before = store.current?.refreshToken;

    final results = await Future.wait(
      List.generate(
        3,
            (_) => repo.fetchMe().then((_) => true).catchError((_) => false),
      ),
    );

    final ok = results.where((r) => r).length;
    final rotated = store.current?.refreshToken != before;
    if (mounted) {
      setState(
            () => _result =
        '$ok dari 3 berhasil. Refresh token berganti: ${rotated ? 'ya' : 'tidak'}.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dev tools', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _corruptAccessToken,
              child: const Text('1. Rusak access token'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _threeConcurrentCalls,
              child: const Text('2. Panggil /users/me 3x bersamaan'),
            ),
            if (_result.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(_result),
            ],
          ],
        ),
      ),
    );
  }
}