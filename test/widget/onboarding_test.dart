import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:warungpandai/app/app.dart';
import 'package:warungpandai/app/app_state.dart';
import 'package:warungpandai/app/shop_state.dart';
import 'package:warungpandai/data/review_store.dart';
import 'package:warungpandai/data/sales_store.dart';

Future<void> _isiDanMulai(WidgetTester tester, String nama, String mode) async {
  await tester.pumpWidget(const WarungPandaiApp());
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), nama);
  await tester.ensureVisible(find.text(mode));
  await tester.tap(find.text(mode));
  await tester.ensureVisible(find.text('Mulai'));
  await tester.tap(find.text('Mulai'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    ShopState.instance.resetForTest(loggedIn: false);
    ReviewStore.instance.resetForTest();
    SalesStore.instance.resetToSeed();
    AppTab.go(AppTab.dashboard);
    AppTab.historyTab.value = AppTab.historySales;
  });

  testWidgets('data kosong: tidak ada contoh, dan semua tab tetap terbuka', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.reset);
    await _isiDanMulai(tester, 'Toko  Maju   Jaya', 'Data kosong');

    expect(find.text('Toko  Maju   Jaya'), findsOneWidget);
    expect(find.text('TM'), findsOneWidget);
    expect(SalesStore.instance.salesNewestFirst, isEmpty);
    expect(find.textContaining('Belum ada ulasan tersimpan'), findsOneWidget);

    for (final String tab in <String>['Input', 'Sentimen', 'Riwayat']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'tab $tab');
    }
    for (final String sub in <String>['Prediksi', 'Sentimen', 'Penjualan']) {
      await tester.tap(find.widgetWithText(Tab, sub));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'riwayat $sub');
    }
  });

  testWidgets('profil tersimpan: dimuat lagi tanpa layar perkenalan', (WidgetTester tester) async {
    await _isiDanMulai(tester, 'Warung Rina', 'Data contoh');
    expect(SalesStore.instance.salesNewestFirst, isNotEmpty);

    ShopState.instance.resetForTest(loggedIn: false); // simulasi aplikasi ditutup
    await ShopState.instance.load();
    expect(ShopState.instance.isLoggedIn, isTrue);
    expect(ShopState.instance.shopName, 'Warung Rina');
    expect(ShopState.instance.useSampleData, isTrue);
  });

  testWidgets('nama dikosongkan memakai "Warung Saya"', (WidgetTester tester) async {
    await _isiDanMulai(tester, '   ', 'Data contoh');
    expect(ShopState.instance.shopName, 'Warung Saya');
  });
}
