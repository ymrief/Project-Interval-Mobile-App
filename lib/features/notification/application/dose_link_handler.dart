/// Membuka layar dosis dari notifikasi.
///
/// Saat aplikasi dimulai dari notifikasi, sesi belum pulih (masih di splash),
/// jadi tujuannya ditahan dan dibuka setelah masuk. Bila sesi berakhir atau
/// belum masuk, tujuannya dibuang: membukanya nanti sesudah login yang tidak
/// berhubungan akan mengejutkan pengguna.
class DoseLinkHandler {
  DoseLinkHandler({required this.openNow, required this.openAfterStartup});

  /// Sudah masuk dan aplikasi sedang berjalan: tumpuk layar dosis di atas layar sekarang.
  final void Function(String logId) openNow;

  /// Cold start: pastikan Beranda dulu supaya tombol kembali berakhir di Beranda.
  final void Function(String logId) openAfterStartup;

  String? _pending;

  void open(String logId, {required bool signedIn}) {
    if (signedIn) {
      openNow(logId);
    } else {
      _pending = logId;
    }
  }

  void onSignedIn() {
    final id = _pending;
    _pending = null;
    if (id != null) openAfterStartup(id);
  }

  void onSignedOut() => _pending = null;
}