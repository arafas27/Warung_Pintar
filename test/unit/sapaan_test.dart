import 'package:flutter_test/flutter_test.dart';
import 'package:warungpandai/core/formatters.dart';

void main() {
  test('sapaan sesuai jam', () {
    String jam(int h) => sapaan(DateTime(2026, 12, 16, h));
    expect(jam(3), 'Selamat malam');
    expect(jam(4), 'Selamat pagi');
    expect(jam(11), 'Selamat siang');
    expect(jam(15), 'Selamat sore');
    expect(jam(18), 'Selamat malam');
  });
}
