import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:warungpandai/app/shop_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:warungpandai/app/app.dart';
import 'package:warungpandai/app/app_state.dart';
import 'package:warungpandai/data/sales_models.dart';
import 'package:warungpandai/data/sales_store.dart';

Future<void> _bukaInput(WidgetTester tester) async {
  await tester.pumpWidget(const WarungPandaiApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('Input'));
  await tester.pumpAndSettle();
}

Future<void> _simpan(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Simpan Penjualan'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Simpan Penjualan'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    ShopState.instance.resetForTest();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    SalesStore.instance.resetToSeed();
    AppTab.go(AppTab.dashboard);
    AppTab.historyTab.value = AppTab.historySales;
  });

  group('Input Penjualan', () {
    testWidgets('mode Cepat: tombol nominal menambah total', (
      WidgetTester tester,
    ) async {
      await _bukaInput(tester);

      expect(find.text('Cepat'), findsOneWidget);
      expect(find.text('Rp 0'), findsOneWidget);

      await tester.ensureVisible(find.text('+5rb'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+10rb'));
      await tester.tap(find.text('+5rb'));
      await tester.pump();

      expect(find.text('Rp 15.000'), findsOneWidget);
    });

    testWidgets('total 0 ditolak dengan pesan validasi', (
      WidgetTester tester,
    ) async {
      await _bukaInput(tester);
      await _simpan(tester);

      expect(find.text('Total penjualan harus lebih dari 0'), findsOneWidget);
      expect(SalesStore.instance.saleOn(SalesStore.today), isNull);
    });

    testWidgets('mode Cepat tersimpan ke catatan hari ini', (
      WidgetTester tester,
    ) async {
      await _bukaInput(tester);

      await tester.enterText(find.byType(TextFormField).first, '450000');
      await tester.pump();
      expect(find.text('Rp 450.000'), findsOneWidget);

      await _simpan(tester);

      expect(AppTab.index.value, AppTab.dashboard);
      expect(SalesStore.instance.saleOn(SalesStore.today)?.total, 450000);
    });

    testWidgets('mode Rinci mencatat barang dan jumlahnya', (
      WidgetTester tester,
    ) async {
      await _bukaInput(tester);

      await tester.tap(find.text('Rinci per barang'));
      await tester.pumpAndSettle();

      final Finder plusNasi = find.byKey(const ValueKey<String>('plus-p1'));
      await tester.ensureVisible(plusNasi);
      await tester.tap(plusNasi);
      await tester.tap(plusNasi);
      await tester.pump();

      // 2 x Nasi goreng Rp 12.000
      expect(find.text('Rp 24.000'), findsWidgets);

      await _simpan(tester);

      final DailySale? s = SalesStore.instance.saleOn(SalesStore.today);
      expect(s?.items.single.name, 'Nasi goreng');
      expect(s?.items.single.qty, 2);
      expect(s?.total, 24000);
    });

    testWidgets('tanggal yang sudah tercatat menawarkan Tambahkan / Ganti', (
      WidgetTester tester,
    ) async {
      await SalesStore.instance.saveSale(
        DailySale(date: SalesStore.today, quickTotal: 100000),
        replace: true,
      );
      await _bukaInput(tester);

      expect(find.textContaining('Sudah tercatat Rp 100.000'), findsOneWidget);

      await tester.ensureVisible(find.text('+50rb'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+50rb'));
      await tester.pump();
      await _simpan(tester);

      expect(find.text('Tanggal ini sudah dicatat'), findsOneWidget);
      await tester.tap(find.text('Tambahkan'));
      await tester.pumpAndSettle();

      expect(SalesStore.instance.saleOn(SalesStore.today)?.total, 150000);
    });
  });

  group('Alur Analisis Sentimen', () {
    testWidgets('tombol Analisis nonaktif saat teks kosong', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const WarungPandaiApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sentimen'));
      await tester.pumpAndSettle();

      final FilledButton tombol = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Analisis'),
      );
      expect(tombol.onPressed, isNull);
    });

    testWidgets('chip contoh positif mengisi teks lalu membuka layar hasil', (
      WidgetTester tester,
    ) async {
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
      expect(find.text('Ringkasan'), findsOneWidget);
      expect(find.textContaining('Pelanggan puas'), findsOneWidget);
    });

    testWidgets('contoh negatif menghasilkan label Negatif', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const WarungPandaiApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sentimen'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Contoh negatif'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Analisis'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Pelanggan kecewa'), findsOneWidget);
    });
  });

  group('Riwayat', () {
    testWidgets('punya 3 tab sesuai dokumen', (WidgetTester tester) async {
      await tester.pumpWidget(const WarungPandaiApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();

      expect(find.text('Penjualan'), findsOneWidget);
      expect(find.text('Prediksi'), findsOneWidget);
      expect(find.text('Sentimen'), findsWidgets);
    });

    testWidgets('tab Penjualan menampilkan tren 14 hari', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const WarungPandaiApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();

      expect(find.text('Tren 14 hari terakhir'), findsOneWidget);
      expect(find.text('Catatan terbaru'), findsOneWidget);
    });

    testWidgets('tab Sentimen menampilkan counter', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const WarungPandaiApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();

      // 'Sentimen' juga ada di bottom nav; pilih tab di dalam TabBar riwayat.
      await tester.tap(find.widgetWithText(Tab, 'Sentimen'));
      await tester.pumpAndSettle();

      expect(find.text('34'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(find.text('6'), findsOneWidget);
    });

    testWidgets('"Lihat riwayat" di kartu sentimen Beranda membuka sub-tab Sentimen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const WarungPandaiApp());
      await tester.pumpAndSettle();

      // Buka Riwayat dulu (default: Penjualan), lalu kembali ke Beranda.
      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();
      expect(AppTab.historyTab.value, AppTab.historySales);
      AppTab.go(AppTab.dashboard);
      await tester.pumpAndSettle();

      Future<void> lihatRiwayat() async {
        await tester.scrollUntilVisible(
          find.text('Lihat riwayat'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Lihat riwayat'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lihat riwayat'));
        await tester.pumpAndSettle();
      }

      await lihatRiwayat();
      expect(AppTab.index.value, AppTab.history);
      expect(find.text('Analisis terbaru'), findsOneWidget);

      // Pindah sendiri ke Penjualan, lalu pakai tombol itu lagi: tetap ke Sentimen.
      await tester.tap(find.widgetWithText(Tab, 'Penjualan'));
      await tester.pumpAndSettle();
      AppTab.go(AppTab.dashboard);
      await tester.pumpAndSettle();
      await lihatRiwayat();
      expect(find.text('Analisis terbaru'), findsOneWidget);
    });
  });
}
