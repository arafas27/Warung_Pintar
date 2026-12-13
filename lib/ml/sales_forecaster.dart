import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/holiday_store.dart';

/// Hasil prediksi beberapa hari ke depan.
class SalesForecast {
  final List<DateTime> dates;
  final List<int> values;

  /// Jumlah hari yang benar-benar tercatat dan dipakai sebagai dasar.
  final int basisDays;

  const SalesForecast({
    required this.dates,
    required this.values,
    required this.basisDays,
  });

  int get total => values.fold<int>(0, (int a, int b) => a + b);
}

/// Prediksi penjualan harian on-device.
///
/// Identik dengan ml/src/train_sales_forecast.py:
///   y / ma7 = coef · [1, lag1/ma7, lag7/ma7, dow/6, weekend, holiday, month/12]
/// dijalankan rekursif hari demi hari. Bobot dibaca dari
/// assets/models/sales_forecast.json; sebelum termuat dipakai bobot bawaan
/// (salinan hasil training terakhir) supaya layar tidak menunggu.
class SalesForecaster {
  SalesForecaster._(this.coef, this.holidays, this.metrics);

  static const String _assetPath = 'assets/models/sales_forecast.json';

  // Salinan dari sales_forecast.json (training 2026-12-03).
  static const List<double> _defaultCoef = <double>[
    0.20037,
    0.45018,
    0.34549,
    0.07783,
    -0.05395,
    0.32348,
    -0.06201,
  ];
  static const Set<int> _defaultHolidays = <int>{101, 501, 601, 817, 1225};

  static SalesForecaster instance = SalesForecaster._(
    _defaultCoef,
    _defaultHolidays,
    const <String, double>{'mape_daily': 18.48, 'error_weekly_total': 13.29},
  );

  final List<double> coef;

  /// Hari libur tetap dalam format bulan*100 + tanggal.
  final Set<int> holidays;

  /// Metrik evaluasi dari training (persen).
  final Map<String, double> metrics;

  /// Muat bobot dari aset. Aman dipanggil berkali-kali; bila gagal, bobot bawaan tetap dipakai.
  static Future<void> load() async {
    try {
      final Map<String, dynamic> j = jsonDecode(
        await rootBundle.loadString(_assetPath),
      ) as Map<String, dynamic>;
      instance = SalesForecaster._(
        (j['coef'] as List<dynamic>)
            .map((dynamic e) => (e as num).toDouble())
            .toList(),
        <int>{
          for (final dynamic e in j['fixed_holidays'] as List<dynamic>)
            ((e as List<dynamic>)[0] as int) * 100 + (e[1] as int),
        },
        ((j['metrics'] as Map<String, dynamic>?) ?? <String, dynamic>{}).map(
          (String k, dynamic v) =>
              MapEntry<String, double>(k, (v as num).toDouble()),
        ),
      );
    } catch (e) {
      debugPrint('SalesForecaster: memakai bobot bawaan ($e)');
    }
  }

  /// Prediksi [horizon] hari mulai [start], memakai catatan sebelum [start].
  ///
  /// [history]: total harian yang tercatat (kunci = tanggal tanpa jam).
  /// Hari kosong diisi seperti saat training: rata-rata hari yang sama
  /// 1–2 minggu sebelumnya, atau rata-rata 7 hari sebelumnya.
  /// Mengembalikan null bila data sebelum [start] kurang dari [minDays] hari.
  SalesForecast? forecast({
    required Map<DateTime, int> history,
    required DateTime start,
    int horizon = 7,
    int minDays = 7,
  }) {
    final Map<DateTime, double> h = <DateTime, double>{
      for (final MapEntry<DateTime, int> e in history.entries)
        if (e.key.isBefore(start) && e.value > 0) _d(e.key): e.value.toDouble(),
    };
    if (h.length < minDays) return null;

    // Isi celah dari catatan pertama sampai sehari sebelum start.
    final DateTime first = h.keys.reduce(
      (DateTime a, DateTime b) => a.isBefore(b) ? a : b,
    );
    for (DateTime d = first; d.isBefore(start); d = _add(d, 1)) {
      if (h.containsKey(d)) continue;
      final List<double> same = <double>[
        for (final int k in const <int>[7, 14])
          if (h[_add(d, -k)] != null) h[_add(d, -k)]!,
      ];
      if (same.isNotEmpty) {
        h[d] = same.reduce((double a, double b) => a + b) / same.length;
      } else {
        final List<double> prev = <double>[
          for (int k = 1; k <= 7; k++)
            if (h[_add(d, -k)] != null) h[_add(d, -k)]!,
        ];
        h[d] = prev.isEmpty
            ? 0
            : prev.reduce((double a, double b) => a + b) / prev.length;
      }
    }
    // Perlu 7 hari penuh tepat sebelum start.
    for (int k = 1; k <= 7; k++) {
      if (h[_add(start, -k)] == null) return null;
    }

    final List<DateTime> dates = <DateTime>[];
    final List<int> values = <int>[];
    for (int i = 0; i < horizon; i++) {
      final DateTime d = _add(start, i);
      final List<double> w = <double>[
        for (int k = 1; k <= 7; k++) h[_add(d, -k)]!,
      ];
      final double ma7 = w.reduce((double a, double b) => a + b) / 7;
      double pred = 0;
      if (ma7 > 0) {
        final List<double> x = _features(d, w[0], w[6], ma7);
        double ratio = 0;
        for (int j = 0; j < coef.length; j++) {
          ratio += coef[j] * x[j];
        }
        pred = ratio * ma7;
      }
      if (pred < 0) pred = 0;
      h[d] = pred;
      dates.add(d);
      values.add(_roundTo500(pred));
    }

    final int basis = history.entries
        .where(
          (MapEntry<DateTime, int> e) => e.key.isBefore(start) && e.value > 0,
        )
        .length;
    return SalesForecast(dates: dates, values: values, basisDays: basis);
  }

  List<double> _features(DateTime d, double lag1, double lag7, double ma7) {
    final int dow = d.weekday - 1; // Senin = 0, sama dengan Python
    return <double>[
      1,
      lag1 / ma7,
      lag7 / ma7,
      dow / 6,
      dow >= 5 ? 1 : 0,
      _isHoliday(d) ? 1 : 0,
      d.month / 12,
    ];
  }

  /// Kalender resmi (HolidayStore) bila tahunnya tersedia; bila tidak, 5 tanggal
  /// merah tetap dari bobot model.
  bool _isHoliday(DateTime d) {
    final HolidayStore hs = HolidayStore.instance;
    return hs.hasYear(d.year)
        ? hs.affectsModel(d)
        : holidays.contains(d.month * 100 + d.day);
  }

  static int _roundTo500(double v) => (v / 500).round() * 500;
  static DateTime _d(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime _add(DateTime d, int days) =>
      DateTime(d.year, d.month, d.day + days);
}
