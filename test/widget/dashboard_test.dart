import 'package:flutter_test/flutter_test.dart';
import 'package:warungpandai/core/formatters.dart';
import 'package:warungpandai/app/shop_state.dart';
import 'package:warungpandai/app/app.dart';
import 'package:warungpandai/app/app_state.dart';
import 'package:warungpandai/data/sales_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    ShopState.instance.resetForTest();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    SalesStore.instance.resetToSeed();
    AppTab.go(AppTab.dashboard);
  });

  testWidgets('Dashboard menampilkan kartu utama', (WidgetTester tester) async {
    await tester.pumpWidget(const WarungPandaiApp());
    await tester.pumpAndSettle();

    expect(find.text(sapaan(DateTime.now())), findsOneWidget);
    expect(find.text('Warung Bu Sari'), findsOneWidget);
    expect(find.text('Total penjualan minggu ini'), findsOneWidget);
    expect(
      find.text(formatRupiah(SalesStore.instance.weekTotal)),
      findsOneWidget,
    );
    expect(find.text('Hari ini belum dicatat'), findsOneWidget);
    expect(find.text('Terlaris minggu ini'), findsOneWidget);
    expect(find.text('Prediksi 7 hari ke depan'), findsOneWidget);
    expect(find.text('Sentimen ulasan'), findsOneWidget);
  });

  testWidgets('Bottom nav punya 4 tujuan', (WidgetTester tester) async {
    await tester.pumpWidget(const WarungPandaiApp());
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Input'), findsOneWidget);
    expect(find.text('Sentimen'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
  });

  testWidgets('Aksi Cepat memindahkan tab ke Input', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const WarungPandaiApp());
    await tester.pumpAndSettle();

    // Tombol Aksi Cepat ada di bawah lipatan viewport uji 800x600.
    await tester.ensureVisible(find.text('Input Penjualan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Input Penjualan'));
    await tester.pumpAndSettle();

    expect(AppTab.index.value, AppTab.input);
    expect(
      find.text('Catat penjualan harian untuk memperbarui prediksi.'),
      findsOneWidget,
    );
  });

  testWidgets('Tautan "Lihat riwayat" pindah ke tab Riwayat', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const WarungPandaiApp());
    await tester.pumpAndSettle();

    // Kartu sentimen ada di bawah lipatan viewport uji 800x600.
    await tester.ensureVisible(find.text('Lihat riwayat'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lihat riwayat'));
    await tester.pumpAndSettle();

    expect(AppTab.index.value, AppTab.history);
  });
}
