import 'package:flutter_test/flutter_test.dart';
import 'package:warungpandai/app/app.dart';

void main() {
  testWidgets('Dashboard tampil saat aplikasi dibuka', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const WarungPandaiApp());
    await tester.pumpAndSettle();

    expect(find.text('Selamat pagi'), findsOneWidget);
    expect(find.text('Total penjualan minggu ini'), findsOneWidget);
    expect(find.text('Prediksi 7 hari ke depan'), findsOneWidget);
  });
}
