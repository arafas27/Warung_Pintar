import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;

/// Hasil inferensi model sentimen (label + probabilitas tiap kelas 0..100).
class SentimentPrediction {
  final String label;
  final int positifPct;
  final int netralPct;
  final int negatifPct;

  const SentimentPrediction({
    required this.label,
    required this.positifPct,
    required this.netralPct,
    required this.negatifPct,
  });

  int get confidencePct =>
      math.max(positifPct, math.max(netralPct, negatifPct));
}

/// Klasifier sentimen on-device yang identik dengan pipeline Python
/// (TF-IDF 1-2 gram + Logistic Regression / Softmax dari assets/models/).
class SentimentClassifier {
  static const String _assetPath = 'assets/models/sentiment_model.json';
  static SentimentClassifier? _cached;
  static SentimentClassifier? get cached => _cached;

  final List<String> classes;
  final Map<String, List<double>> vocab;
  final List<List<double>> weights;
  final List<double> bias;

  SentimentClassifier._({
    required this.classes,
    required this.vocab,
    required this.weights,
    required this.bias,
  });

  /// Memuat model dari assets/models/sentiment_model.json (di-cache di memori).
  static Future<SentimentClassifier> load() async {
    if (_cached != null) return _cached!;

    final String raw = await rootBundle.loadString(_assetPath);
    final Map<String, dynamic> data = jsonDecode(raw) as Map<String, dynamic>;

    final List<String> classes = (data['classes'] as List<dynamic>)
        .map((dynamic e) => e.toString())
        .toList();

    final Map<String, dynamic> rawVocab = data['vocab'] as Map<String, dynamic>;
    final Map<String, List<double>> vocab = <String, List<double>>{};
    rawVocab.forEach((String k, dynamic v) {
      final List<dynamic> pair = v as List<dynamic>;
      vocab[k] = <double>[
        (pair[0] as num).toDouble(),
        (pair[1] as num).toDouble(),
      ];
    });

    final List<List<double>> weights = (data['weights'] as List<dynamic>)
        .map(
          (dynamic row) => (row as List<dynamic>)
              .map((dynamic x) => (x as num).toDouble())
              .toList(),
        )
        .toList();

    final List<double> bias = (data['bias'] as List<dynamic>)
        .map((dynamic x) => (x as num).toDouble())
        .toList();

    _cached = SentimentClassifier._(
      classes: classes,
      vocab: vocab,
      weights: weights,
      bias: bias,
    );
    return _cached!;
  }

  /// Normalisasi teks — identik dengan `clean_text` di Python.
  static String cleanText(String text) {
    String t = text.toLowerCase();
    t = t.replaceAll(RegExp(r'http\S+|www\.\S+'), ' ');
    t = t.replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
    t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
    return t;
  }

  /// Tokenisasi 1-2 gram mengikuti `token_pattern=r"(?u)\b\w\w+\b"` scikit-learn.
  static List<String> tokenizeNgrams(String cleaned) {
    final List<String> unigrams = RegExp(r'\b[a-z0-9]{2,}\b')
        .allMatches(cleaned)
        .map((RegExpMatch m) => m.group(0)!)
        .toList();

    if (unigrams.length <= 1) return unigrams;

    final List<String> ngrams = List<String>.from(unigrams);
    for (int i = 0; i < unigrams.length - 1; i++) {
      ngrams.add('${unigrams[i]} ${unigrams[i + 1]}');
    }
    return ngrams;
  }

  /// Menjalankan prediksi sentimen dan mengembalikan persentase per kelas.
  SentimentPrediction predict(String reviewText) {
    final String cleaned = cleanText(reviewText);
    final List<String> ngrams = tokenizeNgrams(cleaned);

    // Hitung TF untuk term yang ada di vocab
    final Map<int, int> tfCounts = <int, int>{};
    final Map<int, double> idfMap = <int, double>{};
    for (final String term in ngrams) {
      final List<double>? entry = vocab[term];
      if (entry != null) {
        final int idx = entry[0].toInt();
        tfCounts[idx] = (tfCounts[idx] ?? 0) + 1;
        idfMap[idx] = entry[1];
      }
    }

    // Sublinear TF-IDF + L2 norm
    final Map<int, double> tfidf = <int, double>{};
    double sqSum = 0.0;
    tfCounts.forEach((int idx, int count) {
      final double tf = 1.0 + math.log(count.toDouble());
      final double val = tf * idfMap[idx]!;
      tfidf[idx] = val;
      sqSum += val * val;
    });

    final double norm = sqSum > 0 ? math.sqrt(sqSum) : 1.0;

    // Linear layer (Dense)
    final List<double> logits = List<double>.from(bias);
    tfidf.forEach((int idx, double val) {
      final double x = val / norm;
      final List<double> wRow = weights[idx];
      for (int c = 0; c < classes.length; c++) {
        logits[c] += x * wRow[c];
      }
    });

    // Softmax
    final double maxLogit = logits.reduce(math.max);
    final List<double> exps = logits
        .map((double l) => math.exp(l - maxLogit))
        .toList();
    final double sumExp = exps.reduce((double a, double b) => a + b);
    final List<double> probs = exps.map((double e) => e / sumExp).toList();

    int bestIdx = 0;
    for (int i = 1; i < probs.length; i++) {
      if (probs[i] > probs[bestIdx]) bestIdx = i;
    }

    int pctFor(String name) {
      final int idx = classes.indexOf(name);
      if (idx < 0) return 0;
      return (probs[idx] * 100).round();
    }

    final int pos = pctFor('Positif');
    final int net = pctFor('Netral');
    final int neg = pctFor('Negatif');

    return SentimentPrediction(
      label: classes[bestIdx],
      positifPct: pos,
      netralPct: net,
      negatifPct: neg,
    );
  }

  /// Fallback sinkron jika aset JSON belum selesai dimuat (misal di testWidgets).
  static SentimentPrediction fallbackPredict(String reviewText) {
    const List<String> kataNegatif = <String>[
      'terlambat',
      'telat',
      'dingin',
      'basi',
      'jelek',
      'kecewa',
      'mahal',
      'kotor',
      'buruk',
      'lama',
      'mengecewakan',
    ];
    final String lower = reviewText.toLowerCase();
    final bool isNeg = kataNegatif.any(lower.contains);
    return isNeg
        ? const SentimentPrediction(
            label: 'Negatif',
            positifPct: 4,
            netralPct: 9,
            negatifPct: 87,
          )
        : const SentimentPrediction(
            label: 'Positif',
            positifPct: 91,
            netralPct: 6,
            negatifPct: 3,
          );
  }
}
