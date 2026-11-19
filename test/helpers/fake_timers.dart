import 'dart:async';

class FakeTimer implements Timer {
  FakeTimer(this.duration, this._callback);

  final Duration duration;
  final void Function() _callback;
  bool _active = true;

  @override
  void cancel() => _active = false;

  @override
  bool get isActive => _active;

  @override
  int get tick => 0;

  /// Menjalankan callback seolah waktunya sudah tiba (sekali, kecuali dibatalkan).
  void fire() {
    if (!_active) return;
    _active = false;
    _callback();
  }
}

/// Pengganti `timerFactoryProvider`: mencatat timer yang dibuat dan tidak pernah
/// berjalan sendiri.
class FakeTimers {
  final List<FakeTimer> created = [];

  Timer call(Duration duration, void Function() callback) {
    final timer = FakeTimer(duration, callback);
    created.add(timer);
    return timer;
  }

  /// Timer aktif terakhir (tengah malam berikutnya yang sedang ditunggu).
  FakeTimer get active => created.lastWhere((t) => t.isActive);
}