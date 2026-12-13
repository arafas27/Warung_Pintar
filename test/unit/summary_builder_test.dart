import 'package:flutter_test/flutter_test.dart';
import 'package:warungpandai/core/summary_builder.dart';

void main() {
  group('buildSummary — rule based', () {
    test('positif + kata "enak" menyebut rasa makanan', () {
      final String hasil = buildSummary(
        'Positif',
        'Ayam gepreknya enak sekali',
      );
      expect(hasil.toLowerCase(), contains('rasa makanan'));
      expect(hasil, startsWith('Pelanggan puas'));
    });

    test('positif + kata "cepat" menyebut kecepatan layanan', () {
      final String hasil = buildSummary('Positif', 'Pelayanannya cepat sekali');
      expect(hasil.toLowerCase(), contains('kecepatan layanan'));
    });

    test('negatif + kata "terlambat" menyebut keterlambatan', () {
      final String hasil = buildSummary('Negatif', 'Pesanan datang terlambat');
      expect(hasil.toLowerCase(), contains('keterlambatan'));
      expect(hasil, startsWith('Pelanggan kecewa'));
    });

    test('netral selalu memakai kalimat tetap', () {
      final String hasil = buildSummary('Netral', 'Biasa saja');
      expect(hasil, contains('biasa saja'));
    });

    test('positif tanpa kata kunci memakai kalimat default', () {
      expect(
        buildSummary('Positif', 'lumayan'),
        'Pelanggan puas dengan pelayanan ini.',
      );
    });

    test('negatif tanpa kata kunci memakai kalimat default', () {
      expect(
        buildSummary('Negatif', 'hmm'),
        'Pelanggan kecewa dengan pengalaman ini.',
      );
    });

    test('maksimal dua frasa digabung', () {
      final String hasil = buildSummary(
        'Negatif',
        'Pesanan terlambat dan nasinya sudah dingin, saya kecewa',
      );
      expect(hasil, contains('keterlambatan'));
      expect(hasil, contains('suhu dan kualitas makanan'));
    });
  });
}
