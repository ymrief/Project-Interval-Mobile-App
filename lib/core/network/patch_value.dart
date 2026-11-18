/// Tiga keadaan sebuah field nullable pada PATCH (Bagian 5.1 dokumen):
/// [Keep] = tidak dikirim (tidak berubah), [Assign] = dikirim nilainya,
/// [Clear] = dikirim `null` eksplisit (dikosongkan). Membedakan "tidak diubah"
/// dari "dikosongkan" mustahil dengan `String?` biasa.
sealed class PatchValue<T> {
  const PatchValue();

  /// Menulis keadaan ini ke [json] di bawah [key]. [Keep] tidak menulis apa pun.
  void writeTo(Map<String, Object?> json, String key) {
    switch (this) {
      case Keep<T>():
        break;
      case Assign<T>(:final value):
        json[key] = value;
      case Clear<T>():
        json[key] = null;
    }
  }
}

final class Keep<T> extends PatchValue<T> {
  const Keep();
}

final class Assign<T> extends PatchValue<T> {
  const Assign(this.value);
  final T value;
}

final class Clear<T> extends PatchValue<T> {
  const Clear();
}