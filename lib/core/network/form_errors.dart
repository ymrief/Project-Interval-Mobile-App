class FormErrors {
  const FormErrors({this.fields = const {}, this.general});

  /// Pesan per field untuk ditampilkan di bawah field yang bersangkutan.
  final Map<String, String> fields;

  /// Pesan umum bila tidak ada yang bisa dikaitkan ke field.
  final String? general;
}