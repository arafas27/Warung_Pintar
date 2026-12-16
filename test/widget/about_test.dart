import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:warungpandai/app/theme.dart';
import 'package:warungpandai/features/profile/profile_screen.dart';

void main() {
  testWidgets('Tentang aplikasi memuat keempat anggota', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: const ProfileScreen()));
    await tester.ensureVisible(find.text('Tentang aplikasi'));
    await tester.tap(find.text('Tentang aplikasi'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Kelompok 3, TI-3A'), findsOneWidget);
    for (final String nim in <String>['244107020130', '244107020084', '244107020165', '244107020101']) {
      expect(find.text(nim), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
