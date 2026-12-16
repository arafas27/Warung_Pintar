import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:warungpandai/app/shop_state.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:warungpandai/app/theme.dart';
import 'package:warungpandai/data/review_models.dart';
import 'package:warungpandai/data/review_store.dart';
import 'package:warungpandai/data/reviews_api.dart';
import 'package:warungpandai/features/history/history_screen.dart';
import 'package:warungpandai/features/sentiment/google_result_screen.dart';
import 'package:warungpandai/features/sentiment/sentiment_screen.dart';
import 'package:warungpandai/ml/sentiment_classifier.dart';

http.Response _json(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
);

Widget _host(Widget child) => MaterialApp(
  theme: buildAppTheme(),
  home: Scaffold(body: child),
);

GoogleReview _saved(String id, String label, String text) => GoogleReview(
  id: id,
  text: text,
  label: label,
  positifPct: 0,
  netralPct: 0,
  negatifPct: 0,
  stars: 4,
  date: DateTime(2026, 12, 1),
);

void main() {
  setUp(() {
    ShopState.instance.resetForTest();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    ReviewStore.instance.resetForTest();
  });

  testWidgets('mode Google Review tanpa backend menampilkan petunjuk', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_host(const SentimentScreen()));
    await tester.tap(find.text('Google Review'));
    await tester.pump();
    expect(find.text('Backend belum terhubung'), findsOneWidget);
    expect(find.text('Ambil'), findsNothing);
  });

  testWidgets('ambil → pratinjau → Analisis Semua → Simpan ke Riwayat', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(
      SentimentClassifier.load,
    ); // I/O asli di luar waktu palsu

    ReviewStore.instance.api = ReviewsApi(
      baseUrl: 'http://backend.test',
      client: MockClient((http.Request r) async {
        if (r.url.path == '/api/places') {
          return _json(<String, dynamic>{
            'places': <dynamic>[
              <String, dynamic>{
                'name': 'Warung Contoh',
                'address': 'Malang',
                'rating': 4.4,
                'reviewCount': 12,
                'dataId': '0x1:0x2',
              },
            ],
          });
        }
        return _json(<String, dynamic>{
          'place': <String, dynamic>{
            'name': 'Warung Contoh',
            'rating': 4.4,
            'reviewCount': 12,
          },
          'reviews': <dynamic>[
            <String, dynamic>{
              'id': 'a',
              'text': 'Kopinya mantap, harganya terjangkau.',
              'rating': 5,
              'date': '2026-12-01T00:00:00Z',
              'author': 'Rudi',
            },
            <String, dynamic>{
              'id': 'b',
              'text': 'Pesanan datang terlambat dan nasinya sudah dingin. Cukup mengecewakan.',
              'rating': 2,
              'date': '2026-11-30T00:00:00Z',
              'author': 'Dina',
            },
          ],
        });
      }),
    );

    await tester.pumpWidget(_host(const SentimentScreen()));
    await tester.tap(find.text('Google Review'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'warung contoh');
    await tester.pump();
    await tester.tap(find.text('Ambil'));
    await tester.pumpAndSettle();

    expect(find.textContaining('2 ulasan diambil via SerpApi'), findsOneWidget);
    expect(find.text('Pratinjau Ulasan Terambil'), findsOneWidget);
    expect(find.text('Rudi'), findsOneWidget);
    expect(ReviewStore.instance.history, isEmpty); // belum disimpan

    await tester.tap(find.text('Analisis Semua (2 Ulasan)'));
    await tester.pumpAndSettle();

    expect(find.text('Hasil Google Review'), findsOneWidget);
    expect(find.text('Skor Positif'), findsOneWidget);
    expect(find.text('Distribusi 2 Ulasan'), findsOneWidget);
    expect(find.text('Ringkasan Otomatis'), findsOneWidget);

    // Kotak pilihan muncul otomatis begitu hasil tampil.
    expect(find.text('Simpan hasil ke Riwayat?'), findsOneWidget);
    expect(ReviewStore.instance.history, isEmpty);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(ReviewStore.instance.history.length, 2);
    expect(find.text('2 ulasan disimpan ke Riwayat.'), findsOneWidget);
    expect(find.text('Tersimpan di Riwayat'), findsOneWidget);
  });

  testWidgets(
    'kotak pilihan: Tidak = tidak disimpan, tombol bawah tetap bisa menyimpan',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(SentimentClassifier.load);
      ReviewStore.instance.api = ReviewsApi(
        baseUrl: 'http://backend.test',
        client: MockClient(
          (http.Request r) async => _json(<String, dynamic>{
            'reviews': <dynamic>[
              <String, dynamic>{
                'id': 'a',
                'text': 'Kopinya mantap, harganya terjangkau.',
                'rating': 5,
                'date': '2026-12-01T00:00:00Z',
                'author': 'Rudi',
              },
            ],
          }),
        ),
      );
      await ReviewStore.instance.fetch(
        const PlaceInfo(name: 'Warung Contoh', address: '', dataId: '0x1:0x2'),
      );
      final List<GoogleReview> hasil = await ReviewStore.instance
          .analyzeFetched();

      await tester.pumpWidget(
        _host(GoogleResultScreen(reviews: hasil, placeName: 'Warung Contoh')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Simpan hasil ke Riwayat?'), findsOneWidget);

      await tester.tap(find.text('Tidak'));
      await tester.pumpAndSettle();
      expect(find.text('Simpan hasil ke Riwayat?'), findsNothing);
      expect(ReviewStore.instance.history, isEmpty);

      await tester.tap(find.text('Simpan Semua ke Riwayat'));
      await tester.pumpAndSettle();
      expect(ReviewStore.instance.history.length, 1);
    },
  );

  testWidgets('hasil menampilkan SEMUA ulasan, bukan hanya sebagian', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 12000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final List<GoogleReview> banyak = <GoogleReview>[
      for (int i = 0; i < 40; i++)
        _saved('id$i', i.isEven ? 'Positif' : 'Negatif', 'ulasan nomor $i'),
    ];
    await tester.pumpWidget(_host(GoogleResultScreen(reviews: banyak)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tidak'));
    await tester.pumpAndSettle();

    expect(find.text('Distribusi 40 Ulasan'), findsOneWidget);
    expect(
      find.text('"ulasan nomor 39"'),
      findsOneWidget,
    ); // ulasan terakhir ikut tampil
  });

  testWidgets(
    'Riwayat Sentimen: hapus satu (bisa diurungkan) dan hapus semua',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await ReviewStore.instance.saveToHistory(<GoogleReview>[
        _saved('x1', 'Positif', 'Enak sekali'),
        _saved('x2', 'Negatif', 'Pelayanan lambat'),
      ]);

      await tester.pumpWidget(_host(const HistoryScreen()));
      await tester.tap(find.text('Sentimen'));
      await tester.pumpAndSettle();
      expect(find.text('Enak sekali'), findsOneWidget);
      expect(find.text('Pelayanan lambat'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('hapus-x2')));
      await tester.pumpAndSettle();
      expect(find.text('Pelayanan lambat'), findsNothing);
      expect(ReviewStore.instance.history.length, 1);

      await tester.tap(find.text('Urungkan'));
      await tester.pumpAndSettle();
      expect(find.text('Pelayanan lambat'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('hapus-semua')));
      await tester.pumpAndSettle();
      expect(find.text('Hapus semua ulasan?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Hapus semua').last);
      await tester.pumpAndSettle();

      expect(ReviewStore.instance.hasData, isFalse);
      expect(find.text('Enak sekali'), findsNothing);
    },
  );
}
