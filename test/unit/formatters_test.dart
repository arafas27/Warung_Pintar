import 'package:flutter_test/flutter_test.dart';
import 'package:warungpandai/core/formatters.dart';

void main() {
  group('formatRupiah', () {
    test('memberi pemisah ribuan dengan titik', () {
      expect(formatRupiah(4280000), 'Rp 4.280.000');
    });

    test('nol tetap diformat', () {
      expect(formatRupiah(0), 'Rp 0');
    });

    test('di bawah seribu tanpa pemisah', () {
      expect(formatRupiah(999), 'Rp 999');
    });

    test('nilai negatif diberi tanda minus', () {
      expect(formatRupiah(-1500), '-Rp 1.500');
    });

    test('dibulatkan ke rupiah terdekat', () {
      expect(formatRupiah(1500.7), 'Rp 1.501');
    });
  });

  group('formatRupiahRingkas', () {
    test('juta memakai satuan jt dengan koma', () {
      expect(formatRupiahRingkas(9100000), 'Rp 9,1 jt');
    });

    test('ribuan memakai satuan rb', () {
      expect(formatRupiahRingkas(15000), 'Rp 15 rb');
    });
  });

  group('format tanggal', () {
    test('format panjang Bahasa Indonesia', () {
      expect(formatTanggalPanjang(DateTime(2026, 10, 20)), '20 Oktober 2026');
    });

    test('format pendek', () {
      expect(formatTanggalPendek(DateTime(2026, 10, 20)), '20 Okt');
    });

    test('nama hari pendek tersedia', () {
      expect(namaHariPendek(DateTime(2026, 10, 20)), isNotEmpty);
    });
  });

  test('format counter karakter', () {
    expect(formatCounter(77, 280), '77 / 280');
  });
}
