/// Ringkasan hasil sentimen — disusun dengan ATURAN, bukan model generatif.
///
/// ⚠️ Model sentimen kita hanya mengeluarkan label + skor keyakinan.
/// Kalimat di bawah ini disusun dari kata kunci yang terdeteksi di teks ulasan.
/// Di laporan, sebut apa adanya: "ringkasan berbasis aturan kata kunci".
library;

class KeywordRule {
  final List<String> keywords;
  final String phrase;

  const KeywordRule(this.keywords, this.phrase);
}

const Map<String, List<KeywordRule>> _rules = <String, List<KeywordRule>>{
  'negatif': <KeywordRule>[
    KeywordRule(<String>[
      'terlambat',
      'telat',
      'lama',
    ], 'keterlambatan pesanan'),
    KeywordRule(<String>[
      'dingin',
      'basi',
      'mentah',
    ], 'suhu dan kualitas makanan'),
    KeywordRule(<String>['mahal', 'kemahalan'], 'harga yang dirasa mahal'),
    KeywordRule(<String>['kotor', 'jorok'], 'kebersihan tempat'),
    KeywordRule(<String>[
      'jelek',
      'buruk',
      'kecewa',
      'mengecewakan',
    ], 'pengalaman yang mengecewakan'),
  ],
  'positif': <KeywordRule>[
    KeywordRule(<String>['cepat', 'sigap'], 'kecepatan layanan'),
    KeywordRule(<String>['murah', 'terjangkau'], 'harga yang terjangkau'),
    KeywordRule(<String>['enak', 'lezat', 'mantap'], 'rasa makanan'),
    KeywordRule(<String>['ramah', 'sopan'], 'keramahan pelayanan'),
    KeywordRule(<String>['porsi', 'banyak'], 'ukuran porsi'),
  ],
};

/// Menyusun satu kalimat ringkasan dari label + isi ulasan.
String buildSummary(String label, String reviewText) {
  final String key = label.toLowerCase();
  final String text = reviewText.toLowerCase();

  if (key == 'netral') {
    return 'Pelanggan menilai biasa saja, tanpa keluhan berarti.';
  }

  final List<String> matched = <String>[];
  for (final KeywordRule rule in _rules[key] ?? const <KeywordRule>[]) {
    if (rule.keywords.any(text.contains)) {
      matched.add(rule.phrase);
    }
    if (matched.length == 2) break;
  }

  if (matched.isEmpty) {
    return key == 'positif'
        ? 'Pelanggan puas dengan pelayanan ini.'
        : 'Pelanggan kecewa dengan pengalaman ini.';
  }

  final String joined = matched.length == 1
      ? matched.first
      : '${matched[0]} dan ${matched[1]}';

  return key == 'positif'
      ? 'Pelanggan puas dengan $joined.'
      : 'Pelanggan kecewa karena $joined.';
}
