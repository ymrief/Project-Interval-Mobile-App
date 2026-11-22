import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Apakah request terakhir berhasil menjangkau server. Bernilai true sampai ada
/// request yang gagal menyambung.
class NetworkStatusController extends Notifier<bool> {
  @override
  bool build() => true;

  void report({required bool online}) {
    if (state != online) state = online;
  }
}

final networkOnlineProvider = NotifierProvider<NetworkStatusController, bool>(
  NetworkStatusController.new,
);