import 'package:flutter_test/flutter_test.dart';
import 'package:warungpandai/core/review_summary.dart';
import 'package:warungpandai/data/review_models.dart';

GoogleReview _r(String label, String text) => GoogleReview(
  id: text,
  text: text,
  label: label,
  positifPct: 0,
  netralPct: 0,
  negatifPct: 0,
);

void main() {
  test('mayoritas positif dengan keluhan kecepatan layanan', () {
    final List<GoogleReview> rs = <GoogleReview>[
      for (int i = 0; i < 8; i++) _r('Positif', 'enak $i'),
      _r('Negatif', 'Antreannya lama banget'),
      _r('Negatif', 'pesanan datang terlambat'),
    ];
    final String s = ReviewSummary.build(rs);
    expect(s, contains('Mayoritas pelanggan puas (80% positif)'));
    expect(s, contains('kecepatan layanan (2 ulasan)'));
  });

  test('tanpa ulasan negatif', () {
    expect(
      ReviewSummary.build(<GoogleReview>[_r('Positif', 'mantap')]),
      contains('Tidak ada ulasan negatif'),
    );
  });

  test('banyak negatif tanpa topik dikenali', () {
    final String s = ReviewSummary.build(<GoogleReview>[
      _r('Negatif', 'zzz'),
      _r('Negatif', 'yyy'),
      _r('Positif', 'ok'),
    ]);
    expect(s, contains('perlu perhatian'));
    expect(s, contains('tanpa topik yang menonjol'));
  });

  test('daftar kosong', () {
    expect(ReviewSummary.build(<GoogleReview>[]), contains('Belum ada ulasan'));
  });
}
