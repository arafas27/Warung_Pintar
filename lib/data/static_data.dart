/// Data contoh untuk APLIKASI STATIS.
///
/// Semua angka di sini hardcoded. Belum ada database, belum ada model ML.
/// Nanti diganti oleh repository + DAO (lihat dokumen Struktur Kode).
library;

/// "Hari ini" dipatok supaya tampilan konsisten.
final DateTime kToday = DateTime(2026, 10, 20);

class SalesEntry {
  final DateTime date;
  final String category;
  final int qty;
  final int total;

  const SalesEntry(this.date, this.category, this.qty, this.total);
}

class ReviewEntry {
  final String label;
  final DateTime date;
  final String text;

  const ReviewEntry(this.label, this.date, this.text);
}

class PredictionEntry {
  final DateTime date;
  final int predicted;
  final int actual;

  const PredictionEntry(this.date, this.predicted, this.actual);
}

class StaticData {
  const StaticData._();

  // ---------- Dashboard ----------
  static const int salesThisWeek = 4280000;
  static const String weekDelta = '+8,4%';
  static const int forecastTotal = 4650000;

  /// 7 hari prediksi (Sen..Min). Totalnya = forecastTotal.
  static const List<int> forecastValues = <int>[
    560000, 610000, 545000, 640000, 720000, 830000, 745000,
  ];

  static const int sentimentPositifPct = 68;
  static const int sentimentNetralPct = 20;
  static const int sentimentNegatifPct = 12;

  // ---------- Riwayat Sentimen (counter) ----------
  static const int countPositif = 34;
  static const int countNetral = 10;
  static const int countNegatif = 6;

  // ---------- Tren penjualan 14 hari ----------
  static const List<int> trend14 = <int>[
    210000, 245000, 198000, 262000, 288000, 310000, 355000,
    402000, 265000, 233000, 249000, 291000, 336000, 354000,
  ];

  // ---------- Daftar penjualan terbaru ----------
  static final List<SalesEntry> recentSales = <SalesEntry>[
    SalesEntry(DateTime(2026, 10, 20), 'Makanan', 24, 288000),
    SalesEntry(DateTime(2026, 10, 19), 'Minuman', 31, 217000),
    SalesEntry(DateTime(2026, 10, 18), 'Sembako', 12, 354000),
    SalesEntry(DateTime(2026, 10, 17), 'Makanan', 28, 336000),
    SalesEntry(DateTime(2026, 10, 16), 'Minuman', 22, 198000),
  ];

  // ---------- Riwayat prediksi vs aktual ----------
  static final List<PredictionEntry> predictions = <PredictionEntry>[
    PredictionEntry(DateTime(2026, 10, 18), 350000, 354000),
    PredictionEntry(DateTime(2026, 10, 17), 320000, 336000),
    PredictionEntry(DateTime(2026, 10, 16), 205000, 198000),
    PredictionEntry(DateTime(2026, 10, 15), 240000, 249000),
  ];

  // ---------- Riwayat sentimen ----------
  static final List<ReviewEntry> recentReviews = <ReviewEntry>[
    ReviewEntry('Positif', DateTime(2026, 10, 20),
        'Ayam gepreknya enak, porsinya banyak dan pelayanannya cepat. Pasti beli lagi.'),
    ReviewEntry('Negatif', DateTime(2026, 10, 19),
        'Pesanan datang terlambat dan nasinya sudah dingin. Cukup mengecewakan.'),
    ReviewEntry('Positif', DateTime(2026, 10, 18), 'Kopinya mantap, harganya terjangkau.'),
    ReviewEntry('Netral', DateTime(2026, 10, 17), 'Biasa saja, tidak ada yang istimewa.'),
  ];

  // ---------- Contoh ulasan untuk chip ----------
  static const String contohPositif =
      'Ayam gepreknya enak, porsinya banyak dan pelayanannya cepat. Pasti beli lagi.';
  static const String contohNegatif =
      'Pesanan datang terlambat dan nasinya sudah dingin. Cukup mengecewakan.';

  // ---------- Data input penjualan (form) ----------
  static const int formJumlah = 24;
  static const int formHarga = 12000;
}
