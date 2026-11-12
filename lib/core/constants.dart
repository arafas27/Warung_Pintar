/// Aturan bisnis yang dipakai di seluruh aplikasi.
/// Acuan: vault "WarungPandai — Wireframe UI" & "Kontrak Model ML".
library;

/// Batas karakter ulasan.
const int kMaxReviewChars = 280;

/// Ambang minimum data sebelum prediksi bisa dihitung.
/// Model butuh fitur lag_7 dan rolling_mean_7 → minimal 7 hari riwayat.
const int kMinDaysForPrediction = 7;

/// Ambang kualitas — di bawah ini prediksi tetap tampil, tapi diberi peringatan.
const int kQualityDaysForPrediction = 14;

/// Rentang tren di layar Riwayat (mengikuti desain).
const int kTrendDays = 14;

/// Kategori produk. Mengikuti desain (chip), bukan dropdown.
const List<String> kCategories = <String>[
  'Makanan',
  'Minuman',
  'Sembako',
  'Lainnya',
];

/// Nama warung contoh untuk aplikasi statis.
const String kShopName = 'Warung Bu Sari';
const String kShopInitials = 'BS';

/// Label sentimen — urutan ini HARUS sama dengan urutan output model.
const List<String> kSentimentLabels = <String>['Positif', 'Netral', 'Negatif'];
