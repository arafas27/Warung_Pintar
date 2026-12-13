import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:warungpandai/app/app.dart';
import 'package:warungpandai/app/app_state.dart';
import 'package:warungpandai/core/formatters.dart';
import 'package:warungpandai/data/sales_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// E2E test — menjalankan alur nyata di aplikasi.
///
/// Jalankan dengan device:
///   flutter test integration_test -d chrome
///   flutter test integration_test -d `<device-id>`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    SalesStore.instance.resetToSeed();
    AppTab.go(AppTab.dashboard);
  });

  testWidgets('E2E-1: Dashboard tampil lengkap', (WidgetTester tester) async {
    await tester.pumpWidget(const WarungPandaiApp());
    await tester.pumpAndSettle();

    expect(find.text('Warung Bu Sari'), findsOneWidget);
    expect(find.text(formatRupiah(SalesStore.instance.weekTotal)), findsOneWidget);
    expect(find.text('Aksi Cepat'), findsOneWidget);
  });

  testWidgets('E2E-2: catat penjualan lalu kembali ke Dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(const WarungPandaiApp());
    await tester.pumpAndSettle();

    // 1. Masuk ke Input lewat Aksi Cepat
    await tester.tap(find.text('Input Penjualan'));
    await tester.pumpAndSettle();
    expect(find.text('Catat penjualan harian untuk memperbarui prediksi.'), findsOneWidget);

    // 2. Mode Cepat: isi omzet hari ini
    await tester.enterText(find.byType(TextFormField).first, '50000');
    await tester.pumpAndSettle();

    // 3. Total harus terhitung otomatis
    expect(find.text('Rp 50.000'), findsOneWidget);

    // 4. Simpan
    await tester.ensureVisible(find.text('Simpan Penjualan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Penjualan'));
    await tester.pumpAndSettle();

    // 5. Kembali ke Dashboard, hari ini sudah tercatat
    expect(AppTab.index.value, AppTab.dashboard);
    expect(find.text('Total penjualan minggu ini'), findsOneWidget);
    expect(SalesStore.instance.saleOn(SalesStore.today)?.total, 50000);
  });

  testWidgets('E2E-3: validasi menolak total 0', (WidgetTester tester) async {
    await tester.pumpWidget(const WarungPandaiApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Input'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Simpan Penjualan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Penjualan'));
    await tester.pumpAndSettle();

    expect(find.text('Total penjualan harus lebih dari 0'), findsOneWidget);
  });

  testWidgets('E2E-4: analisis ulasan positif sampai simpan', (WidgetTester tester) async {
    await tester.pumpWidget(const WarungPandaiApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sentimen'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Contoh positif'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Analisis'));
    await tester.pumpAndSettle();

    expect(find.text('Hasil Analisis'), findsOneWidget);
    expect(find.text('Sentimen terdeteksi'), findsOneWidget);
    expect(find.textContaining('Pelanggan puas'), findsOneWidget);

    await tester.tap(find.text('Simpan ke Riwayat'));
    await tester.pumpAndSettle();

    expect(find.text('Analisis terakhir'), findsOneWidget);
  });

  testWidgets('E2E-5: analisis ulasan negatif menghasilkan ringkasan kecewa',
      (WidgetTester tester) async {
    await tester.pumpWidget(const WarungPandaiApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sentimen'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Contoh negatif'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Analisis'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Pelanggan kecewa'), findsOneWidget);

    await tester.tap(find.text('Analisis ulasan lain'));
    await tester.pumpAndSettle();

    expect(find.text('Analisis Sentimen'), findsOneWidget);
  });

  testWidgets('E2E-6: jelajah 4 tab tanpa error', (WidgetTester tester) async {
    await tester.pumpWidget(const WarungPandaiApp());
    await tester.pumpAndSettle();

    for (final String tab in <String>['Input', 'Sentimen', 'Riwayat', 'Beranda']) {
      await tester.tap(find.text(tab).first);
      await tester.pumpAndSettle();
    }

    expect(find.text('Warung Bu Sari'), findsOneWidget);
  });

  testWidgets('E2E-7: tab Riwayat menampilkan 3 tab', (WidgetTester tester) async {
    await tester.pumpWidget(const WarungPandaiApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();

    expect(find.text('Penjualan'), findsOneWidget);
    expect(find.text('Prediksi'), findsOneWidget);
    expect(find.text('Tren 14 hari terakhir'), findsOneWidget);
  });
}
