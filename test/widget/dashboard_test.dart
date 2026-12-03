import 'package:flutter_test/flutter_test.dart';
import 'package:warungpandai/app/app.dart';
import 'package:warungpandai/app/app_state.dart';

void main() {
  setUp(() => AppTab.go(AppTab.dashboard));

  testWidgets('Dashboard menampilkan kartu utama', (WidgetTester tester) async {
    await tester.pumpWidget(const WarungPandaiApp());
    await tester.pumpAndSettle();

    expect(find.text('Selamat pagi'), findsOneWidget);
    expect(find.text('Warung Bu Sari'), findsOneWidget);
    expect(find.text('Total penjualan minggu ini'), findsOneWidget);
    expect(find.text('Rp 4.280.000'), findsOneWidget);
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

  testWidgets('Aksi Cepat memindahkan tab ke Input', (WidgetTester tester) async {
    await tester.pumpWidget(const WarungPandaiApp());
    await tester.pumpAndSettle();

    // Tombol Aksi Cepat ada di bawah lipatan viewport uji 800x600.
    await tester.ensureVisible(find.text('Input Penjualan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Input Penjualan'));
    await tester.pumpAndSettle();

    expect(AppTab.index.value, AppTab.input);
    expect(find.text('Catat penjualan harian untuk memperbarui prediksi.'), findsOneWidget);
  });

  testWidgets('Tautan "Lihat riwayat" pindah ke tab Riwayat', (WidgetTester tester) async {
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
