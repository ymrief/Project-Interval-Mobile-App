import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/config/api_base_url.dart';
import 'package:interval_app/core/config/env.dart';
import 'package:interval_app/core/config/server_probe.dart';
import 'package:material_ui/material_ui.dart';

/// Tombol `Server: <alamat>` yang membuka dialog pengaturan. Hanya tampil di
/// flavor dev; di prod tidak merender apa pun.
class ServerAddressButton extends ConsumerWidget {
  const ServerAddressButton({super.key, this.onChanged});

  /// Dipanggil setelah alamat berubah (mis. memulihkan sesi lagi dari splash).
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(envProvider).isDev) return const SizedBox.shrink();
    final url = ref.watch(apiBaseUrlProvider);

    return TextButton.icon(
      key: const Key('server_address_button'),
      icon: const Icon(Icons.dns_outlined),
      label: Text('Server: $url', maxLines: 1, overflow: TextOverflow.ellipsis),
      onPressed: () async {
        final changed = await showDialog<bool>(
          context: context,
          builder: (_) => const _ServerAddressDialog(),
        );
        if (changed == true) onChanged?.call();
      },
    );
  }
}

class _ServerAddressDialog extends ConsumerStatefulWidget {
  const _ServerAddressDialog();

  @override
  ConsumerState<_ServerAddressDialog> createState() => _ServerAddressDialogState();
}

class _ServerAddressDialogState extends ConsumerState<_ServerAddressDialog> {
  late final TextEditingController _controller;
  String? _error;
  ProbeResult? _result;
  bool _probing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(apiBaseUrlProvider));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _probe() async {
    final url = normalizeBaseUrl(_controller.text);
    if (url == null) {
      setState(() => _error = 'Alamat tidak valid. Contoh: http://192.168.1.23:8080');
      return;
    }
    setState(() {
      _error = null;
      _probing = true;
      _result = null;
    });
    final result = await ref.read(serverProbeProvider).check(url);
    if (mounted) {
      setState(() {
        _probing = false;
        _result = result;
      });
    }
  }

  Future<void> _save() async {
    final saved = await ref.read(apiBaseUrlProvider.notifier).save(_controller.text);
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = 'Alamat tidak valid. Contoh: http://192.168.1.23:8080');
    }
  }

  Future<void> _reset() async {
    await ref.read(apiBaseUrlProvider.notifier).reset();
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;

    return AlertDialog(
      title: const Text('Alamat server (dev)'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Emulator: http://10.0.2.2:8080\n'
                  'Perangkat fisik: http://<IP LAN komputer>:8080',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('server_url_field'),
              controller: _controller,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: InputDecoration(labelText: 'Alamat', errorText: _error),
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton(
                  key: const Key('server_probe_button'),
                  onPressed: _probing ? null : _probe,
                  child: const Text('Uji koneksi'),
                ),
                if (_probing) ...[
                  const SizedBox(width: 12),
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ],
              ],
            ),
            if (result != null) ...[
              const SizedBox(height: 8),
              Text(
                result.message,
                key: const Key('server_probe_result'),
                style: TextStyle(
                  color: result.reachable
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('server_reset_button'),
          onPressed: _reset,
          child: const Text('Setel ulang'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('server_save_button'),
          onPressed: _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}