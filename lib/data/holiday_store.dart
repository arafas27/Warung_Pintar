import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'reviews_api.dart';

/// Kalender tanggal merah nasional Indonesia.
///
/// Diambil dari backend (sumber: daftar libur resmi), disimpan di HP, dan
/// diperbarui otomatis di latar belakang. Tanpa internet atau untuk tahun yang
/// belum terbit, dipakai 5 tanggal merah tetap sebagai cadangan.
class HolidayStore extends ChangeNotifier {
  HolidayStore._();
  static final HolidayStore instance = HolidayStore._();

  static const String _prefsKey = 'holidays_v1';
  static const Duration _staleAfter = Duration(days: 7);
  static const Duration _emptyStaleAfter = Duration(days: 1);

  /// Cadangan: tanggal merah tetap (bulan*100 + tanggal) beserta namanya.
  static const Map<int, String> fixedFallback = <int, String>{
    101: 'Tahun Baru Masehi',
    501: 'Hari Buruh Internasional',
    601: 'Hari Lahir Pancasila',
    817: 'Hari Kemerdekaan RI',
    1225: 'Hari Raya Natal',
  };

  ReviewsApi api = ReviewsApi();

  /// tahun -> (tanggal 'YYYY-MM-DD' -> nama). Tahun dengan daftar kosong = belum terbit.
  final Map<int, Map<String, String>> _years = <int, Map<String, String>>{};
  final Map<int, DateTime> _fetchedAt = <int, DateTime>{};
  bool _refreshing = false;

  bool hasYear(int year) => (_years[year] ?? const <String, String>{}).isNotEmpty;

  static String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Nama hari libur pada [d], atau null bila bukan tanggal merah.
  String? nameOf(DateTime d) {
    if (hasYear(d.year)) return _years[d.year]![_key(d)];
    return fixedFallback[d.month * 100 + d.day];
  }

  bool isHoliday(DateTime d) => nameOf(d) != null;

  /// Apakah hari ini dihitung sebagai "libur" oleh model prediksi.
  /// Model dilatih dengan efek libur = penjualan naik. Idul Fitri (mudik, warung
  /// sepi) berlawanan dengan itu, jadi hanya ditampilkan sebagai label.
  bool affectsModel(DateTime d) {
    final String? n = nameOf(d);
    return n != null && !n.toLowerCase().contains('idul fitri');
  }

  /// Libur dalam rentang [from] sampai [to] (inklusif), urut tanggal.
  List<MapEntry<DateTime, String>> inRange(DateTime from, DateTime to) {
    final List<MapEntry<DateTime, String>> out = <MapEntry<DateTime, String>>[];
    for (
      DateTime d = DateTime(from.year, from.month, from.day);
      !d.isAfter(to);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      final String? n = nameOf(d);
      if (n != null) out.add(MapEntry<DateTime, String>(d, n));
    }
    return out;
  }

  Future<void> load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_prefsKey);
      if (raw == null) return;
      final Map<String, dynamic> j = jsonDecode(raw) as Map<String, dynamic>;
      (j['years'] as Map<String, dynamic>? ?? <String, dynamic>{}).forEach((
        String y,
        dynamic v,
      ) {
        final int? year = int.tryParse(y);
        final Map<String, dynamic>? m = v as Map<String, dynamic>?;
        if (year == null || m == null) return;
        _years[year] = <String, String>{
          for (final MapEntry<String, dynamic> e in (m['days'] as Map<String, dynamic>? ?? <String, dynamic>{}).entries)
            e.key: e.value as String,
        };
        final DateTime? at = DateTime.tryParse((m['at'] as String?) ?? '');
        if (at != null) _fetchedAt[year] = at;
      });
    } catch (e) {
      debugPrint('HolidayStore: cache tidak terbaca ($e)');
    }
  }

  /// Perbarui tahun ini dan tahun depan bila cache sudah usang. Tidak pernah
  /// melempar error: gagal = cache lama / cadangan tetap dipakai.
  Future<void> refresh({DateTime? now}) async {
    if (_refreshing) return;
    _refreshing = true;
    final DateTime t = now ?? DateTime.now();
    bool changed = false;
    try {
      for (final int year in <int>[t.year, t.year + 1]) {
        final DateTime? at = _fetchedAt[year];
        final Duration limit = hasYear(year) ? _staleAfter : _emptyStaleAfter;
        if (at != null && t.difference(at) < limit) continue;
        try {
          final Map<String, String> days = await api.fetchHolidays(year);
          // Jangan menimpa data bagus dengan daftar kosong.
          if (days.isNotEmpty || !hasYear(year)) _years[year] = days;
          _fetchedAt[year] = t;
          changed = true;
        } on ReviewsApiException catch (e) {
          debugPrint('HolidayStore: gagal memperbarui $year ($e)');
        }
      }
    } finally {
      _refreshing = false;
    }
    if (changed) {
      await _persist();
      notifyListeners();
    }
  }

  Future<void> _persist() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode(<String, dynamic>{
          'years': <String, dynamic>{
            for (final MapEntry<int, Map<String, String>> e in _years.entries)
              '${e.key}': <String, dynamic>{
                'at': _fetchedAt[e.key]?.toIso8601String(),
                'days': e.value,
              },
          },
        }),
      );
    } catch (e) {
      debugPrint('HolidayStore: gagal menyimpan ($e)');
    }
  }

  @visibleForTesting
  void resetForTest() {
    _years.clear();
    _fetchedAt.clear();
    _refreshing = false;
    api = ReviewsApi(baseUrl: '');
  }
}
