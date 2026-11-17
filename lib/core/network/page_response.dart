/// Halaman data dari backend: `{items, page, size, totalItems, totalPages}`.
/// `page` mulai dari 0.
class PageResponse<T> {
  const PageResponse({
    required this.items,
    required this.page,
    required this.size,
    required this.totalItems,
    required this.totalPages,
  });

  /// [json] adalah `data` dari amplop. Ditulis manual (tanpa freezed) karena
  /// kelas generik kecil ini lebih aman tanpa build_runner.
  factory PageResponse.fromJson(
      Object? json,
      T Function(Object? item) parseItem,
      ) {
    final map = json as Map<String, dynamic>;
    return PageResponse(
      items: (map['items'] as List<dynamic>).map(parseItem).toList(),
      page: (map['page'] as num).toInt(),
      size: (map['size'] as num).toInt(),
      totalItems: (map['totalItems'] as num).toInt(),
      totalPages: (map['totalPages'] as num).toInt(),
    );
  }

  final List<T> items;
  final int page;
  final int size;
  final int totalItems;
  final int totalPages;

  /// `totalPages` bernilai 0 untuk hasil kosong, jadi hasilnya tetap false.
  bool get hasNext => page + 1 < totalPages;
}