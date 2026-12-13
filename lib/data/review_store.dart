import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ml/sentiment_classifier.dart';
import 'review_models.dart';
import 'reviews_api.dart';

/// Ulasan Google di HP, dalam dua tahap:
///  1. [fetched]  — hasil ambil terakhir (pratinjau, hanya di memori)
///  2. [history]  — yang sudah dianalisis dan disimpan pengguna (tahan lama)
/// Analisis sentimen berjalan on-device; backend hanya mengambil teks ulasan.
class ReviewStore extends ChangeNotifier {
  ReviewStore._();

  static final ReviewStore instance = ReviewStore._();

  static const String _kKey = 'google_reviews_v2';
  static const int _maxKept = 5000;

  /// Batas pengaman total halaman per pengambilan (≈ 20 ulasan per halaman).
  /// Dibatasi agar permintaan beruntun tidak kena batas 10 permintaan/menit di server.
  static const int maxPagesTotal = 48;

  /// Pilihan rentang waktu pengambilan (hari). Null = sebanyak yang tersedia.
  static const List<int?> rangeOptions = <int?>[30, 90, 180, 365, null];

  ReviewsApi api = ReviewsApi();

  PlaceInfo? _place;
  int? _rangeDays; // bawaan: semua ulasan
  List<RawReview> _fetched = <RawReview>[];
  double? _fetchSeconds;
  List<GoogleReview> _history = <GoogleReview>[];
  bool _busy = false;
  String? _error;

  PlaceInfo? get place => _place;
  int? get rangeDays => _rangeDays;
  List<RawReview> get fetched => List<RawReview>.unmodifiable(_fetched);
  double? get fetchSeconds => _fetchSeconds;
  bool get hasFetched => _fetchSeconds != null;
  List<GoogleReview> get history => List<GoogleReview>.unmodifiable(_history);
  bool get busy => _busy;
  String? get error => _error;

  /// True bila ada ulasan tersimpan untuk menggantikan data contoh.
  bool get hasData => _history.isNotEmpty;

  int count(String label) =>
      _history.where((GoogleReview r) => r.label == label).length;

  int get positif => count('Positif');
  int get netral => count('Netral');
  int get negatif => count('Negatif');

  /// Persentase atas ulasan tersimpan (jumlahnya selalu 100 bila ada data).
  int get positifPct => _pct(positif);
  int get netralPct => _pct(netral);
  int get negatifPct => hasData ? 100 - positifPct - netralPct : 0;

  int _pct(int n) => _history.isEmpty ? 0 : (n * 100 / _history.length).round();

  // ------------------------------------------------------------ pengaturan

  Future<void> setRange(int? days) async {
    if (days == _rangeDays) return;
    _rangeDays = days;
    notifyListeners();
    await _persist();
  }

  // ------------------------------------------------------------ ambil

  /// Ambil ulasan [p] dalam rentang waktu terpilih → pratinjau (belum dianalisis).
  /// Berlanjut bertahap sampai semua ulasan terambil (atau batas pengaman).
  /// Bila terhenti di tengah jalan, ulasan yang sudah terambil tetap dipakai.
  Future<bool> fetch(PlaceInfo p) async {
    if (_busy) return false;
    _busy = true;
    _error = null;
    _place = p;
    _fetched = <RawReview>[];
    _fetchSeconds = null;
    notifyListeners();

    final Stopwatch sw = Stopwatch()..start();
    final Map<String, RawReview> acc = <String, RawReview>{};
    String? token;
    int pages = 0;
    bool ok = true;
    try {
      do {
        final FetchedReviews got = await api.fetchReviews(
          p,
          days: _rangeDays,
          pageToken: token,
        );
        for (final RawReview r in got.reviews) {
          acc[r.id] = r;
        }
        pages += got.pagesFetched;
        token = got.nextPageToken;
        if (got.place != null) _place = got.place;
        _fetched = _sortedNewestFirst(acc.values);
        notifyListeners(); // progres: jumlah terambil bertambah
      } while (token != null && pages < maxPagesTotal);
    } on ReviewsApiException catch (e) {
      ok = false;
      _error = acc.isEmpty
          ? e.message
          : '${e.message} (${acc.length} ulasan sudah terambil)';
    } finally {
      if (ok || acc.isNotEmpty) _fetchSeconds = sw.elapsedMilliseconds / 1000;
      _busy = false;
      notifyListeners();
    }
    if (ok) await _persist();
    return ok;
  }

  List<RawReview> _sortedNewestFirst(Iterable<RawReview> rs) =>
      rs.toList()..sort(
        (RawReview a, RawReview b) =>
            (b.date ?? DateTime(1970)).compareTo(a.date ?? DateTime(1970)),
      );

  // ------------------------------------------------------------ analisis

  /// Analisis semua ulasan pratinjau di HP. Tidak menyimpan apa pun.
  Future<List<GoogleReview>> analyzeFetched() async {
    try {
      await SentimentClassifier.load();
    } catch (_) {
      // Bila gagal, analisis memakai fallback sederhana.
    }
    final SentimentClassifier? model = SentimentClassifier.cached;
    return <GoogleReview>[
      for (final RawReview r in _fetched)
        _withPrediction(
          r,
          model?.predict(r.text) ?? SentimentClassifier.fallbackPredict(r.text),
        ),
    ];
  }

  GoogleReview _withPrediction(RawReview r, SentimentPrediction s) =>
      GoogleReview(
        id: r.id,
        text: r.text,
        stars: r.stars,
        date: r.date,
        author: r.author,
        label: s.label,
        positifPct: s.positifPct,
        netralPct: s.netralPct,
        negatifPct: s.negatifPct,
      );

  // ------------------------------------------------------------ riwayat

  /// Simpan ke riwayat; ulasan yang sudah ada (id sama) dilewati.
  /// Mengembalikan jumlah ulasan yang benar-benar baru.
  Future<int> saveToHistory(List<GoogleReview> reviews) async {
    final Map<String, GoogleReview> byId = <String, GoogleReview>{
      for (final GoogleReview r in _history) r.id: r,
    };
    int added = 0;
    for (final GoogleReview r in reviews) {
      if (r.id.isEmpty || byId.containsKey(r.id)) continue;
      byId[r.id] = r;
      added++;
    }
    _history = byId.values.toList()
      ..sort(
        (GoogleReview a, GoogleReview b) =>
            (b.date ?? DateTime(1970)).compareTo(a.date ?? DateTime(1970)),
      );
    if (_history.length > _maxKept) _history = _history.sublist(0, _maxKept);
    notifyListeners();
    await _persist();
    return added;
  }

  /// Hapus satu ulasan dari riwayat; mengembalikannya (untuk "Urungkan").
  Future<GoogleReview?> deleteReview(String id) async {
    final int i = _history.indexWhere((GoogleReview r) => r.id == id);
    if (i < 0) return null;
    final GoogleReview removed = _history.removeAt(i);
    notifyListeners();
    await _persist();
    return removed;
  }

  Future<void> clearHistory() async {
    _history = <GoogleReview>[];
    notifyListeners();
    await _persist();
  }

  /// Lepas tempat terpilih beserta pratinjaunya (riwayat tersimpan tidak disentuh).
  void clearPlace() {
    _place = null;
    _fetched = <RawReview>[];
    _fetchSeconds = null;
    _error = null;
    notifyListeners();
    _persist();
  }

  // ------------------------------------------------------------ persistensi

  Future<void> load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_kKey);
      if (raw == null) return;
      final Map<String, dynamic> j = jsonDecode(raw) as Map<String, dynamic>;
      _place = j['place'] == null
          ? null
          : PlaceInfo.fromJson(j['place'] as Map<String, dynamic>);
      final int? saved = (j['rangeDays'] as num?)?.toInt();
      _rangeDays = saved == null || saved == 0 ? null : saved;
      _history = (j['history'] as List<dynamic>? ?? <dynamic>[])
          .map((dynamic e) => GoogleReview.fromJson(e as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      debugPrint('ReviewStore.load gagal: $e');
    }
  }

  Future<void> _persist() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kKey,
        jsonEncode(<String, dynamic>{
          'place': _place?.toJson(),
          'rangeDays': _rangeDays ?? 0, // 0 = semua
          'history': _history.map((GoogleReview r) => r.toJson()).toList(),
        }),
      );
    } catch (e) {
      debugPrint('ReviewStore: gagal menyimpan ($e)');
    }
  }

  @visibleForTesting
  void resetForTest() {
    _place = null;
    _rangeDays = null;
    _fetched = <RawReview>[];
    _fetchSeconds = null;
    _history = <GoogleReview>[];
    _busy = false;
    _error = null;
    api = ReviewsApi(baseUrl: ''); // tes tidak boleh menyentuh server sungguhan
    notifyListeners();
  }
}
