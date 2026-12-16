import 'package:flutter_test/flutter_test.dart';
import 'package:warungpandai/core/formatters.dart';
import 'package:warungpandai/app/shop_state.dart';
import 'package:warungpandai/app/app.dart';

void main() {
  setUp(() => ShopState.instance.resetForTest());

  testWidgets('Dashboard tampil saat aplikasi dibuka', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const WarungPandaiApp());
    await tester.pumpAndSettle();

    expect(find.text(sapaan(DateTime.now())), findsOneWidget);
    expect(find.text('Total penjualan minggu ini'), findsOneWidget);
    expect(find.text('Prediksi 7 hari ke depan'), findsOneWidget);
  });
}
