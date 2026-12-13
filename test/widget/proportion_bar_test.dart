import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:warungpandai/shared/widgets/proportion_bar.dart';

void main() {
  Future<List<Size>> segments(WidgetTester t, List<int> values) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(width: 300, child: ProportionBar(values: values)),
            ],
          ),
        ),
      ),
    );
    return find
        .descendant(
          of: find.byType(ProportionBar),
          matching: find.byType(DecoratedBox),
        )
        .evaluate()
        .map((Element e) => (e.renderObject! as RenderBox).size)
        .toList();
  }

  testWidgets(
    'segmen punya tinggi 8 dan lebar sebanding (bar benar-benar terlihat)',
    (WidgetTester tester) async {
      final List<Size> s = await segments(tester, <int>[60, 30, 10]);
      expect(s.length, 3);
      expect(s.every((Size z) => z.height == 8), isTrue);
      expect(s[0].width, greaterThan(s[1].width));
      expect(s[1].width, greaterThan(s[2].width));
    },
  );

  testWidgets('segmen bernilai 0 dilewati, sisanya tetap terlihat', (
    WidgetTester tester,
  ) async {
    final List<Size> s = await segments(tester, <int>[18, 0, 7]);
    expect(s.length, 2);
    expect(s.every((Size z) => z.height == 8 && z.width > 0), isTrue);
  });

  testWidgets('semua nol menggambar bar kosong tanpa galat', (
    WidgetTester tester,
  ) async {
    final List<Size> s = await segments(tester, <int>[0, 0, 0]);
    expect(tester.takeException(), isNull);
    expect(s.length, 3);
    expect(s.every((Size z) => z.height == 8), isTrue);
  });
}
