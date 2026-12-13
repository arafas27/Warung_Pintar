import '../data/review_models.dart';

/// Ringkasan otomatis berbasis aturan (bukan model bahasa): membaca proporsi
/// sentimen dan mencari topik keluhan yang paling sering di ulasan negatif.
class ReviewSummary {
  const ReviewSummary._();

  static const Map<String, String> _topics = <String, String>{
    'kecepatan layanan':
        r'lama|lambat|antre|antri|telat|terlambat|menunggu|nunggu',
    'rasa makanan':
        r'hambar|asin|pahit|tidak enak|kurang enak|basi|dingin|amis',
    'harga': r'mahal|kemahalan',
    'kebersihan': r'kotor|jorok|bau|lalat|kecoa',
    'keramahan pelayan': r'judes|kasar|ketus|tidak ramah|cuek',
    'porsi': r'sedikit|kecil banget|porsi kecil',
  };

  /// Topik keluhan terbanyak: (nama, jumlah ulasan) atau null.
  static MapEntry<String, int>? topComplaint(List<GoogleReview> reviews) {
    final Map<String, int> count = <String, int>{};
    for (final GoogleReview r in reviews.where(
      (GoogleReview r) => r.label == 'Negatif',
    )) {
      final String t = r.text.toLowerCase();
      _topics.forEach((String name, String pattern) {
        if (RegExp(pattern).hasMatch(t)) count[name] = (count[name] ?? 0) + 1;
      });
    }
    if (count.isEmpty) return null;
    return count.entries.reduce(
      (MapEntry<String, int> a, MapEntry<String, int> b) =>
          b.value > a.value ? b : a,
    );
  }

  static String build(List<GoogleReview> reviews) {
    if (reviews.isEmpty) return 'Belum ada ulasan untuk diringkas.';
    final int total = reviews.length;
    final int pos = reviews
        .where((GoogleReview r) => r.label == 'Positif')
        .length;
    final int neg = reviews
        .where((GoogleReview r) => r.label == 'Negatif')
        .length;
    final int posPct = (pos * 100 / total).round();
    final int negPct = (neg * 100 / total).round();

    final String opening;
    if (posPct >= 60) {
      opening = 'Mayoritas pelanggan puas ($posPct% positif).';
    } else if (negPct >= 40) {
      opening = 'Cukup banyak keluhan ($negPct% negatif); perlu perhatian.';
    } else {
      opening =
          'Tanggapan pelanggan beragam ($posPct% positif, $negPct% negatif).';
    }

    final MapEntry<String, int>? top = topComplaint(reviews);
    if (neg == 0) return '$opening Tidak ada ulasan negatif.';
    if (top == null) {
      return '$opening Ada $neg ulasan negatif tanpa topik yang menonjol.';
    }
    return '$opening Keluhan paling sering: ${top.key} (${top.value} ulasan).';
  }
}
