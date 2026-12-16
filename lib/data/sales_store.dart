import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../ml/sales_forecaster.dart';
import 'sales_models.dart';
import 'static_data.dart' show PredictionEntry;

/// Penyimpanan penjualan & katalog barang di perangkat (shared_preferences).
///
/// Saat pertama dibuka, diisi data contoh 20 hari terakhir supaya
/// grafik dan "Barang terlaris" langsung punya isi. Hari ini sengaja
/// dibiarkan kosong untuk dicatat sendiri.
///
/// Catatan: nanti bisa diganti Riverpod + database; antarmukanya tetap.
class SalesStore extends ChangeNotifier {
  SalesStore._() {
    _seed();
  }

  static final SalesStore instance = SalesStore._();

  static const String _kSales = 'sales_v1';
  static const String _kProducts = 'products_v1';
  static const String _kClosed = 'closed_v1';

  final Map<String, DailySale> _sales = <String, DailySale>{};
  final List<Product> _products = <Product>[];

  /// Tanggal warung libur (kunci [dateKey]). Libur bukan "lupa mencatat".
  final Set<String> _closed = <String>{};
  int _idCounter = 0;

  /// Permintaan dari layar lain untuk membuka catatan tanggal tertentu
  /// di layar Input (mis. tombol "Ubah" di Riwayat).
  final ValueNotifier<DateTime?> editRequest = ValueNotifier<DateTime?>(null);

  // ------------------------------------------------------------ tanggal

  /// Hari ini (tanpa jam).
  static DateTime get today => dateOnly(DateTime.now());

  // ------------------------------------------------------------ baca

  List<Product> get products => List<Product>.unmodifiable(_products);

  DailySale? saleOn(DateTime d) => _sales[dateKey(d)];

  bool isClosed(DateTime d) => _closed.contains(dateKey(d));

  /// true bila tanggal [d] mestinya sudah dicatat tapi belum (bukan libur).
  /// Tanggal sebelum catatan pertama tidak dianggap bolong.
  bool isUnrecorded(DateTime d) {
    if (_sales.isEmpty || saleOn(d) != null || isClosed(d)) return false;
    return _sales.values.any((DailySale x) => !x.date.isAfter(d));
  }

  /// Semua catatan, terbaru dulu.
  List<DailySale> get salesNewestFirst {
    final List<DailySale> list = _sales.values.toList()
      ..sort((DailySale a, DailySale b) => b.date.compareTo(a.date));
    return list;
  }

  /// Total per hari untuk [days] hari terakhir (lama → baru), hari kosong = 0.
  List<int> dailyTotals(int days, {DateTime? until}) {
    final DateTime end = dateOnly(until ?? today);
    return <int>[
      for (int i = days - 1; i >= 0; i--)
        saleOn(end.subtract(Duration(days: i)))?.total ?? 0,
    ];
  }

  int totalLastDays(int days, {int offsetDays = 0}) => dailyTotals(
    days,
    until: today.subtract(Duration(days: offsetDays)),
  ).fold<int>(0, (int a, int b) => a + b);

  /// Selama hari ini belum dicatat, "minggu ini" = 7 hari sampai kemarin,
  /// supaya perbandingan dengan minggu lalu adil (sama-sama 7 hari penuh).
  int get _weekOffset => saleOn(today) == null ? 1 : 0;

  int get weekTotal => totalLastDays(7, offsetDays: _weekOffset);
  int get previousWeekTotal => totalLastDays(7, offsetDays: 7 + _weekOffset);

  /// Perubahan minggu ini vs minggu lalu, dalam persen. Null jika minggu lalu kosong.
  double? get weekDeltaPct {
    final int prev = previousWeekTotal;
    if (prev == 0) return null;
    return (weekTotal - prev) / prev * 100;
  }

  /// Jumlah hari tercatat dalam 30 hari terakhir (dasar kesiapan prediksi).
  int get recordedDays {
    final DateTime from = today.subtract(const Duration(days: 29));
    return _sales.values
        .where((DailySale s) => !s.date.isBefore(from) && s.total > 0)
        .length;
  }

  bool get predictionReady => recordedDays >= kMinDaysForPrediction;
  bool get predictionGood => recordedDays >= kQualityDaysForPrediction;

  // ------------------------------------------------------------ prediksi

  Map<DateTime, int> get _history => <DateTime, int>{
    for (final DailySale s in _sales.values) dateOnly(s.date): s.total,
  };

  /// Prediksi 7 hari mulai BESOK, dari model regresi on-device.
  /// Selama hari ini belum dicatat, hari ini ikut diprediksi lebih dulu
  /// (rekursif) lalu dibuang dari tampilan. Null bila data belum cukup.
  SalesForecast? forecastNext7() {
    // Hari ini libur = sudah pasti, prediksi mulai besok.
    final bool todayDone = saleOn(today) != null || isClosed(today);
    final SalesForecast? f = SalesForecaster.instance.forecast(
      history: _history,
      start: todayDone ? today.add(const Duration(days: 1)) : today,
      horizon: todayDone ? 7 : 8,
      minDays: kMinDaysForPrediction,
    );
    if (f == null || todayDone) return f;
    return SalesForecast(
      dates: f.dates.sublist(1),
      values: f.values.sublist(1),
      basisDays: f.basisDays,
    );
  }

  /// Uji mundur: untuk tiap hari tercatat terbaru, apa prediksi model
  /// seandainya dibuat sehari sebelumnya? (terbaru dulu)
  List<PredictionEntry> backtest({int days = 7}) {
    final Map<DateTime, int> hist = _history;
    final List<PredictionEntry> out = <PredictionEntry>[];
    for (final DailySale s in salesNewestFirst) {
      if (out.length >= days) break;
      final SalesForecast? f = SalesForecaster.instance.forecast(
        history: hist,
        start: dateOnly(s.date),
        horizon: 1,
        minDays: kMinDaysForPrediction,
      );
      if (f == null || f.values.first <= 0) continue;
      out.add(PredictionEntry(s.date, f.values.first, s.total));
    }
    return out;
  }

  /// Akurasi uji mundur = 100 - MAPE (persen). Null bila belum ada data.
  double? backtestAccuracy({int days = 7}) {
    final List<PredictionEntry> list = backtest(days: days);
    if (list.isEmpty) return null;
    final double mape =
        list
            .map(
              (PredictionEntry p) =>
                  (p.actual - p.predicted).abs() / p.actual * 100,
            )
            .reduce((double a, double b) => a + b) /
        list.length;
    return 100 - mape;
  }

  /// Barang terlaris dalam [days] hari terakhir, diurutkan dari qty terbanyak.
  /// Jika qty sama, yang omzetnya lebih besar di atas.
  List<ProductRank> topProducts({int days = 30, int limit = 5}) {
    final DateTime from = today.subtract(Duration(days: days - 1));
    final Map<String, ProductRank> agg = <String, ProductRank>{};
    for (final DailySale s in _sales.values) {
      if (s.date.isBefore(from)) continue;
      for (final SaleItem i in s.items) {
        final String key = i.name.toLowerCase();
        final ProductRank? old = agg[key];
        agg[key] = ProductRank(
          i.name,
          i.category,
          (old?.qty ?? 0) + i.qty,
          (old?.revenue ?? 0) + i.subtotal,
        );
      }
    }
    final List<ProductRank> list = agg.values.toList()
      ..sort((ProductRank a, ProductRank b) {
        final int byQty = b.qty.compareTo(a.qty);
        return byQty != 0 ? byQty : b.revenue.compareTo(a.revenue);
      });
    return list.take(limit).toList();
  }

  // ------------------------------------------------------------ tulis

  /// Simpan catatan untuk tanggal [sale.date].
  /// [replace] = true menimpa catatan lama, false menambahkan ke catatan lama.
  Future<void> saveSale(DailySale sale, {required bool replace}) async {
    final String key = dateKey(sale.date);
    final DailySale? old = _sales[key];
    final DailySale result = (old == null || replace) ? sale : old.merge(sale);
    if (result.total <= 0) {
      _sales.remove(key);
    } else {
      _sales[key] = result;
      _closed.remove(key);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> deleteSale(DateTime date) async {
    _sales.remove(dateKey(date));
    notifyListeners();
    await _persist();
  }

  /// Tandai/batalkan libur. Tanggal yang sudah ada penjualannya tidak bisa.
  Future<void> setClosed(DateTime date, bool closed) async {
    final String key = dateKey(date);
    if (closed) {
      if (_sales.containsKey(key)) return;
      _closed.add(key);
    } else {
      _closed.remove(key);
    }
    notifyListeners();
    await _persist();
  }

  Future<Product> addProduct({
    required String name,
    required String category,
    required int price,
  }) async {
    final Product p = Product(
      id: 'p${DateTime.now().microsecondsSinceEpoch}_${_idCounter++}',
      name: name.trim(),
      category: category,
      price: price,
    );
    _products.add(p);
    notifyListeners();
    await _persist();
    return p;
  }

  Future<void> updateProduct(Product p) async {
    final int i = _products.indexWhere((Product x) => x.id == p.id);
    if (i < 0) return;
    _products[i] = p;
    notifyListeners();
    await _persist();
  }

  Future<void> deleteProduct(String id) async {
    _products.removeWhere((Product p) => p.id == id);
    notifyListeners();
    await _persist();
  }

  void requestEdit(DateTime date) => editRequest.value = dateOnly(date);

  // ------------------------------------------------------------ persistensi

  /// Muat dari perangkat. Jika belum ada data tersimpan, data contoh dipakai.
  Future<void> load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? rawSales = prefs.getString(_kSales);
      final String? rawProducts = prefs.getString(_kProducts);
      if (rawSales == null || rawProducts == null) {
        await _persist();
        return;
      }
      _sales
        ..clear()
        ..addEntries(
          (jsonDecode(rawSales) as List<dynamic>).map((dynamic e) {
            final DailySale s = DailySale.fromJson(e as Map<String, dynamic>);
            return MapEntry<String, DailySale>(dateKey(s.date), s);
          }),
        );
      _products
        ..clear()
        ..addAll(
          (jsonDecode(rawProducts) as List<dynamic>).map(
            (dynamic e) => Product.fromJson(e as Map<String, dynamic>),
          ),
        );
      _closed
        ..clear()
        ..addAll(prefs.getStringList(_kClosed) ?? <String>[]);
      notifyListeners();
    } catch (e) {
      debugPrint('SalesStore.load gagal, memakai data contoh: $e');
    }
  }

  Future<void> _persist() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kSales,
        jsonEncode(_sales.values.map((DailySale s) => s.toJson()).toList()),
      );
      await prefs.setString(
        _kProducts,
        jsonEncode(_products.map((Product p) => p.toJson()).toList()),
      );
      await prefs.setStringList(_kClosed, _closed.toList());
    } catch (e) {
      debugPrint('SalesStore: gagal menyimpan ($e)');
    }
  }

  /// Kembalikan ke data contoh (dipakai test).
  @visibleForTesting
  void resetToSeed() {
    _seed();
    editRequest.value = null;
    notifyListeners();
  }

  /// Kosongkan penjualan dan katalog (warung sungguhan / "Hapus semua data").
  Future<void> clearAll() async {
    _sales.clear();
    _products.clear();
    _closed.clear();
    editRequest.value = null;
    notifyListeners();
    await _persist();
  }

  /// Pastikan data contoh ada. Catatan yang sudah ada tidak ditimpa.
  Future<void> fillWithSample() async {
    if (_sales.isEmpty) {
      _seed();
      notifyListeners();
    }
    await _persist();
  }

  // ------------------------------------------------------------ data contoh

  void _seed() {
    _closed.clear();
    _products
      ..clear()
      ..addAll(const <Product>[
        Product(
          id: 'p1',
          name: 'Nasi goreng',
          category: 'Makanan',
          price: 12000,
        ),
        Product(
          id: 'p2',
          name: 'Ayam geprek',
          category: 'Makanan',
          price: 15000,
        ),
        Product(id: 'p3', name: 'Mie ayam', category: 'Makanan', price: 10000),
        Product(
          id: 'p4',
          name: 'Es teh manis',
          category: 'Minuman',
          price: 4000,
        ),
        Product(id: 'p5', name: 'Kopi susu', category: 'Minuman', price: 6000),
        Product(
          id: 'p6',
          name: 'Beras 5 kg',
          category: 'Sembako',
          price: 68000,
        ),
        Product(
          id: 'p7',
          name: 'Minyak goreng 1 L',
          category: 'Sembako',
          price: 18000,
        ),
        Product(
          id: 'p8',
          name: 'Telur 1 kg',
          category: 'Sembako',
          price: 28000,
        ),
      ]);

    // Jumlah dasar per barang per hari.
    const List<int> base = <int>[11, 6, 6, 20, 8, 1, 2, 2];

    _sales.clear();
    final DateTime t = today;
    for (int d = 1; d <= 20; d++) {
      final DateTime date = t.subtract(Duration(days: d));
      final bool weekend = date.weekday >= DateTime.saturday;
      final List<SaleItem> items = <SaleItem>[];
      for (int p = 0; p < _products.length; p++) {
        // Variasi deterministik ±2, akhir pekan +30%, tren naik pelan ~1%/hari.
        int q = base[p] + ((d * 7 + p * 3) % 5) - 2;
        if (weekend) q = (q * 1.3).round();
        q = (q * (1 + (20 - d) * 0.01)).round();
        if (q <= 0) continue;
        final Product pr = _products[p];
        items.add(
          SaleItem(
            productId: pr.id,
            name: pr.name,
            category: pr.category,
            price: pr.price,
            qty: q,
          ),
        );
      }
      _sales[dateKey(date)] = DailySale(date: date, items: items);
    }
  }
}
