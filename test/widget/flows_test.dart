import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:warungpandai/app/app.dart';
import 'package:warungpandai/app/app_state.dart';

void main() {
  setUp(() => AppTab.go(AppTab.dashboard));

  group('Input Penjualan', () {
    testWidgets('menampilkan form dan total otomatis', (WidgetTester tester) async {
      await tester.pumpWidget(const WarungPandaiApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Input'));
      await tester.pumpAndSettle();

      // 24 item x Rp 12.000 = Rp 288.000 (data contoh)
      expect(find.text('Rp 288.000'), findsOneWidget);
      expect(find.text('Makanan'), findsOneWidget);
    });

    testWidgets('jumlah 0 ditolak dengan pesan validasi', (WidgetTester tester) async {
      await tester.pumpWidget(const WarungPandaiApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Input'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, '0');
      await tester.pump();

      // Tombol simpan ada di bawah lipatan viewport uji 800x600.
      await tester.ensureVisible(find.text('Simpan Penjualan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Penjualan'));
      await tester.pump();

      expect(find.text('Jumlah harus lebih dari 0'), findsOneWidget);
    });
  });

  group('Alur Analisis Sentimen', () {
    testWidgets('tombol Analisis nonaktif saat teks kosong', (WidgetTester tester) async {
      await tester.pumpWidget(const WarungPandaiApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sentimen'));
      await tester.pumpAndSettle();

      final FilledButton tombol = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Analisis'),
      );
      expect(tombol.onPressed, isNull);
    });

    testWidgets('chip contoh positif mengisi teks lalu membuka layar hasil',
        (WidgetTester tester) async {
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

    testWidgets('contoh negatif menghasilkan label Negatif', (WidgetTester tester) async {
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

    testWidgets('tab Penjualan menampilkan tren 14 hari', (WidgetTester tester) async {
      await tester.pumpWidget(const WarungPandaiApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();

      expect(find.text('Tren 14 hari terakhir'), findsOneWidget);
      expect(find.text('Catatan terbaru'), findsOneWidget);
    });

    testWidgets('tab Sentimen menampilkan counter', (WidgetTester tester) async {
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
  });
}
