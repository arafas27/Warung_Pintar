import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:warungpandai/app/app.dart';
import 'package:warungpandai/app/app_state.dart';
import 'package:warungpandai/app/shop_state.dart';
import 'package:warungpandai/data/sales_models.dart';
import 'package:warungpandai/data/sales_store.dart';

DateTime _lalu(int n) {
  final DateTime t = SalesStore.today;
  return DateTime(t.year, t.month, t.day - n);
}

void main() {
  final SalesStore store = SalesStore.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    ShopState.instance.resetForTest();
    store.resetToSeed();
    AppTab.go(AppTab.dashboard);
  });

  test('libur bukan bolong, tersimpan, dan batal saat diisi', () async {
    await store.deleteSale(_lalu(2));
    expect(store.isUnrecorded(_lalu(2)), isTrue);
    expect(store.isUnrecorded(_lalu(40)), isFalse); // sebelum catatan pertama

    await store.setClosed(_lalu(2), true);
    expect(store.isUnrecorded(_lalu(2)), isFalse);
    await store.load();
    expect(store.isClosed(_lalu(2)), isTrue);

    await store.saveSale(DailySale(date: _lalu(2), quickTotal: 1000), replace: true);
    expect(store.isClosed(_lalu(2)), isFalse);
    await store.setClosed(_lalu(2), true); // sudah ada penjualan: ditolak
    expect(store.isClosed(_lalu(2)), isFalse);
  });

  test('hari ini libur: prediksi tetap 7 hari mulai besok', () async {
    await store.setClosed(SalesStore.today, true);
    expect(store.forecastNext7()!.dates.first, _lalu(-1));
    expect(store.forecastNext7()!.dates.length, 7);
  });

  testWidgets('tanggal kosong ditandai; saat libur tidak bisa diisi', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.reset);
    await store.deleteSale(_lalu(1));
    AppTab.go(AppTab.input);
    await tester.pumpWidget(const WarungPandaiApp());
    await tester.pumpAndSettle();

    expect(find.text('kosong'), findsNWidgets(2)); // kemarin dan hari ini
    await tester.tap(find.byKey(ValueKey<String>('tgl-${dateKey(_lalu(1))}')));
    await tester.pumpAndSettle();
    expect(find.text('Tandai tanggal ini libur'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('libur')));
    await tester.pumpAndSettle();
    expect(store.isClosed(_lalu(1)), isTrue);
    expect(find.text('libur'), findsOneWidget);
    expect(find.text('Simpan Penjualan'), findsNothing);
    expect(find.byType(TextFormField), findsNothing);

    await tester.tap(find.text('Batalkan libur'));
    await tester.pumpAndSettle();
    expect(find.text('Simpan Penjualan'), findsOneWidget);
  });
}
