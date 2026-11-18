enum LogStatus {
  pending('PENDING'),
  taken('TAKEN'),
  skipped('SKIPPED'),
  missed('MISSED'),
  cancelled('CANCELLED');

  const LogStatus(this.apiValue);

  final String apiValue;

  /// Nilai tak dikenal jatuh ke [pending] agar daftar tetap tampil. Server tetap
  /// memvalidasi setiap perubahan status, jadi ini tidak bisa merusak data.
  static LogStatus fromApi(String? value) => values.firstWhere(
        (s) => s.apiValue == value,
    orElse: () => pending,
  );
}