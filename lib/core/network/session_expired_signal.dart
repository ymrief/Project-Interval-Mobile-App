import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Lapisan jaringan (core) memberi tahu "sesi berakhir" lewat sinyal ini, dan
/// fitur auth yang mendengarkannya. Dengan begitu core tidak perlu mengimpor fitur.
class SessionExpiredSignal extends ChangeNotifier {
  void fire() => notifyListeners();
}

final sessionExpiredSignalProvider = Provider<SessionExpiredSignal>((ref) {
  final signal = SessionExpiredSignal();
  ref.onDispose(signal.dispose);
  return signal;
});