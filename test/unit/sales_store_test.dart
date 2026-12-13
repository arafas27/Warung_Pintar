import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:warungpandai/data/sales_models.dart';
import 'package:warungpandai/data/sales_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final SalesStore store = SalesStore.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    store.resetToSeed();
  });

  test('data contoh: 20 hari tercatat, hari ini kosong', () {
    expect(store.recordedDays, 20);
    expect(store.saleOn(SalesStore.today), isNull);
    expect(store.predictionReady, isTrue);
    expect(store.predictionGood, isTrue);
  });

  test('minggu ini dihitung sampai kemarin selama hari ini kosong', () async {
    final int sebelum = store.weekTotal;
    expect(sebelum, store.totalLastDays(7, offsetDays: 1));
    await store.saveSale(
      DailySale(date: SalesStore.today, quickTotal: 100000),
      replace: true,
    );
    expect(store.weekTotal, store.totalLastDays(7));
  });

  test('dailyTotals mengisi 0 untuk hari kosong dan urut lama → baru', () {
    final List<int> t = store.dailyTotals(14);
    expect(t.length, 14);
    expect(t.last, 0); // hari ini
    expect(t.first, greaterThan(0));
  });

  test('Tambahkan menggabungkan omzet cepat dan barang yang sama', () async {
    const SaleItem nasi = SaleItem(
      productId: 'p1',
      name: 'Nasi goreng',
      category: 'Makanan',
      price: 12000,
      qty: 2,
    );
    final DateTime d = SalesStore.today;

    await store.saveSale(
      DailySale(date: d, quickTotal: 50000, items: const <SaleItem>[nasi]),
      replace: true,
    );
    await store.saveSale(
      DailySale(date: d, quickTotal: 10000, items: <SaleItem>[nasi.withQty(3)]),
      replace: false,
    );

    final DailySale s = store.saleOn(d)!;
    expect(s.quickTotal, 60000);
    expect(s.items.single.qty, 5);
    expect(s.total, 60000 + 5 * 12000);
  });

  test('Ganti menimpa catatan lama', () async {
    final DateTime d = SalesStore.today;
    await store.saveSale(DailySale(date: d, quickTotal: 50000), replace: true);
    await store.saveSale(DailySale(date: d, quickTotal: 20000), replace: true);
    expect(store.saleOn(d)!.total, 20000);
  });

  test('hapus catatan', () async {
    final DateTime kemarin = SalesStore.today.subtract(const Duration(days: 1));
    expect(store.saleOn(kemarin), isNotNull);
    await store.deleteSale(kemarin);
    expect(store.saleOn(kemarin), isNull);
    expect(store.recordedDays, 19);
  });

  test('barang terlaris diurutkan dari jumlah terjual', () {
    final List<ProductRank> top = store.topProducts();
    expect(top, isNotEmpty);
    expect(top.first.name, 'Es teh manis');
    for (int i = 1; i < top.length; i++) {
      expect(top[i - 1].qty, greaterThanOrEqualTo(top[i].qty));
    }
  });

  test('jumlah terjual sama: omzet lebih besar di atas', () async {
    const SaleItem murah = SaleItem(
      productId: 'p3',
      name: 'Mie ayam',
      category: 'Makanan',
      price: 10000,
      qty: 4,
    );
    const SaleItem mahal = SaleItem(
      productId: 'p2',
      name: 'Ayam geprek',
      category: 'Makanan',
      price: 15000,
      qty: 4,
    );
    // Yang murah sengaja dimasukkan lebih dulu.
    await store.saveSale(
      DailySale(date: SalesStore.today, items: const <SaleItem>[murah, mahal]),
      replace: true,
    );

    final List<ProductRank> top = store.topProducts(days: 1);
    expect(top.map((ProductRank r) => r.name), <String>[
      'Ayam geprek',
      'Mie ayam',
    ]);
  });

  test('data tersimpan dan bisa dimuat ulang', () async {
    final DateTime d = SalesStore.today;
    await store.saveSale(DailySale(date: d, quickTotal: 77000), replace: true);
    store.resetToSeed();
    expect(store.saleOn(d), isNull);

    await store.load();
    expect(store.saleOn(d)?.total, 77000);
  });

  test('prediksi 7 hari dimulai besok dari data tersimpan', () {
    final forecast = store.forecastNext7()!;
    expect(forecast.dates.length, 7);
    expect(forecast.dates.first, SalesStore.today.add(const Duration(days: 1)));
    expect(forecast.values.every((int v) => v > 0), isTrue);
  });

  test('prediksi kosong bila data kurang dari 7 hari', () async {
    for (int d = 1; d <= 20; d++) {
      if (d > 5) {
        await store.deleteSale(SalesStore.today.subtract(Duration(days: d)));
      }
    }
    expect(store.recordedDays, 5);
    expect(store.forecastNext7(), isNull);
  });

  test('uji mundur membandingkan prediksi dengan penjualan aktual', () {
    final list = store.backtest();
    expect(list.length, 7);
    expect(store.backtestAccuracy(), isNotNull);
    expect(store.backtestAccuracy()!, greaterThan(50));
  });
}
