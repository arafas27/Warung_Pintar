/// Data contoh untuk bagian aplikasi yang BELUM memakai data sungguhan
/// (ringkasan & riwayat sentimen).
///
/// Penjualan & prediksi sudah memakai data tersimpan: lihat sales_store.dart.
library;

class ReviewEntry {
  final String label;
  final DateTime date;
  final String text;

  const ReviewEntry(this.label, this.date, this.text);
}

/// Satu titik "prediksi vs aktual" (dipakai uji mundur di SalesStore).
class PredictionEntry {
  final DateTime date;
  final int predicted;
  final int actual;

  const PredictionEntry(this.date, this.predicted, this.actual);
}

class StaticData {
  const StaticData._();

  // ---------- Ringkasan sentimen di Beranda ----------
  static const int sentimentPositifPct = 68;
  static const int sentimentNetralPct = 20;
  static const int sentimentNegatifPct = 12;

  // ---------- Riwayat Sentimen (counter) ----------
  static const int countPositif = 34;
  static const int countNetral = 10;
  static const int countNegatif = 6;

  // ---------- Riwayat sentimen ----------
  static final List<ReviewEntry> recentReviews = <ReviewEntry>[
    ReviewEntry(
      'Positif',
      DateTime(2026, 10, 20),
      'Ayam gepreknya enak, porsinya banyak dan pelayanannya cepat. Pasti beli lagi.',
    ),
    ReviewEntry(
      'Negatif',
      DateTime(2026, 10, 19),
      'Pesanan datang terlambat dan nasinya sudah dingin. Cukup mengecewakan.',
    ),
    ReviewEntry(
      'Positif',
      DateTime(2026, 10, 18),
      'Kopinya mantap, harganya terjangkau.',
    ),
    ReviewEntry(
      'Netral',
      DateTime(2026, 10, 17),
      'Biasa saja, tidak ada yang istimewa.',
    ),
  ];

  // ---------- Contoh ulasan untuk chip ----------
  static const String contohPositif =
      'Ayam gepreknya enak, porsinya banyak dan pelayanannya cepat. Pasti beli lagi.';
  static const String contohNegatif =
      'Pesanan datang terlambat dan nasinya sudah dingin. Cukup mengecewakan.';
}
