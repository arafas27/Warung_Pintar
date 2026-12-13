import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:warungpandai/ml/sales_forecaster.dart';

Map<DateTime, int> _loadStore(String storeId) {
  final List<String> lines = File('data/synthetic_sales.csv').readAsLinesSync();
  final List<String> header = lines.first.split(',');
  final int iStore = header.indexOf('store_id');
  final int iDate = header.indexOf('date');
  final int iSales = header.indexOf('total_sales');
  final Map<DateTime, int> out = <DateTime, int>{};
  for (final String line in lines.skip(1)) {
    final List<String> c = line.split(',');
    if (c[iStore] != storeId) continue;
    out[DateTime.parse(c[iDate])] = int.parse(c[iSales]);
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(SalesForecaster.load);

  test('hasil identik dengan model Python (W03, mulai 1 Jun 2026, ada 4 hari kosong)', () {
    // Nilai acuan dari ml/src/train_sales_forecast.py → forecast(), dibulatkan ke Rp 500.
    const List<int> python = <int>[
      996000,
      915000,
      874000,
      776000,
      753500,
      707500,
      766000,
    ];

    final SalesForecast? f = SalesForecaster.instance.forecast(
      history: _loadStore('W03'),
      start: DateTime(2026, 6, 1),
    );

    expect(f, isNotNull);
    for (int i = 0; i < python.length; i++) {
      // Toleransi satu langkah pembulatan (selisih floating point Dart vs NumPy).
      expect(
        (f!.values[i] - python[i]).abs(),
        lessThanOrEqualTo(500),
        reason: 'hari ke-${i + 1}',
      );
    }
  });

  test('null jika data kurang dari 7 hari', () {
    final DateTime start = DateTime(2026, 12, 3);
    final Map<DateTime, int> h = <DateTime, int>{
      for (int i = 1; i <= 6; i++) start.subtract(Duration(days: i)): 500000,
    };
    expect(SalesForecaster.instance.forecast(history: h, start: start), isNull);
  });

  test('omzet stabil menghasilkan prediksi di sekitar rata-ratanya', () {
    final DateTime start = DateTime(2026, 12, 3);
    final Map<DateTime, int> h = <DateTime, int>{
      for (int i = 1; i <= 21; i++) start.subtract(Duration(days: i)): 500000,
    };
    final SalesForecast f = SalesForecaster.instance.forecast(
      history: h,
      start: start,
    )!;
    expect(f.values.length, 7);
    expect(f.basisDays, 21);
    for (final int v in f.values) {
      expect(v, inInclusiveRange(350000, 650000));
    }
  });
}
