import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/page_response.dart';

void main() {
  PageResponse<String> parse(Map<String, Object?> json) =>
      PageResponse.fromJson(json, (item) => item as String);

  test('membaca semua field', () {
    final page = parse({
      'items': ['a', 'b'],
      'page': 0,
      'size': 10,
      'totalItems': 2,
      'totalPages': 1,
    });

    expect(page.items, ['a', 'b']);
    expect(page.totalItems, 2);
    expect(page.hasNext, isFalse);
  });

  test('hasNext true selama masih ada halaman berikutnya', () {
    final page = parse({
      'items': ['a'],
      'page': 0,
      'size': 1,
      'totalItems': 3,
      'totalPages': 3,
    });

    expect(page.hasNext, isTrue);
  });

  test('hasil kosong: totalPages 0 dan hasNext false', () {
    final page = parse({
      'items': <Object?>[],
      'page': 0,
      'size': 20,
      'totalItems': 0,
      'totalPages': 0,
    });

    expect(page.items, isEmpty);
    expect(page.hasNext, isFalse);
  });
}