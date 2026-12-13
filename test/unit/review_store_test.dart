import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:warungpandai/data/review_models.dart';
import 'package:warungpandai/data/review_store.dart';
import 'package:warungpandai/data/reviews_api.dart';

const PlaceInfo kPlace = PlaceInfo(
  name: 'Warung A',
  address: 'Jl. 1',
  dataId: '0x1:0x2',
  rating: 4.5,
  reviewCount: 9,
);

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
);

ReviewsApi _api(http.Response Function(http.Request) handler) => ReviewsApi(
  baseUrl: 'http://backend.test/',
  client: MockClient((http.Request r) async => handler(r)),
);

Map<String, dynamic> _review(
  String id,
  String text, {
  int rating = 5,
  String date = '2026-12-01T00:00:00Z',
}) => <String, dynamic>{
  'id': id,
  'text': text,
  'rating': rating,
  'date': date,
  'author': 'Budi',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final ReviewStore store = ReviewStore.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    store.resetForTest();
  });

  group('ReviewsApi', () {
    test('tanpa alamat backend: galat yang jelas', () async {
      final ReviewsApi api = ReviewsApi(baseUrl: '');
      expect(api.isConfigured, isFalse);
      expect(api.searchPlaces('warung'), throwsA(isA<ReviewsApiException>()));
    });

    test('searchPlaces memanggil /api/places dan membaca hasilnya', () async {
      late Uri seen;
      final ReviewsApi api = _api((http.Request r) {
        seen = r.url;
        return _json(<String, dynamic>{
          'places': <dynamic>[
            <String, dynamic>{
              'name': 'Warung A',
              'address': 'Jl. 1',
              'rating': 4.5,
              'reviewCount': 9,
              'dataId': '0x1:0x2',
            },
          ],
        });
      });
      final List<PlaceInfo> out = await api.searchPlaces('warung a');
      expect(seen.toString(), 'http://backend.test/api/places?q=warung+a');
      expect(out.single.dataId, '0x1:0x2');
    });

    test('fetchReviews mengirim days dan membuang ulasan tanpa teks', () async {
      late Uri seen;
      final ReviewsApi api = _api((http.Request r) {
        seen = r.url;
        return _json(<String, dynamic>{
          'reviews': <dynamic>[_review('a', 'Enak'), _review('b', '  ')],
        });
      });
      final FetchedReviews out = await api.fetchReviews(kPlace, days: 30);
      expect(seen.queryParameters['days'], '30');
      expect(out.reviews.map((RawReview r) => r.id), <String>['a']);
    });

    test('pesan galat dari server diteruskan', () async {
      final ReviewsApi api = _api(
        (_) => _json(<String, String>{
          'error': 'SERPAPI_KEY belum diatur di server',
        }, 503),
      );
      await expectLater(
        api.fetchReviews(kPlace),
        throwsA(
          isA<ReviewsApiException>().having(
            (ReviewsApiException e) => e.message,
            'message',
            contains('SERPAPI_KEY'),
          ),
        ),
      );
    });
  });

  group('ReviewStore', () {
    ReviewsApi twoReviews() => _api(
      (_) => _json(<String, dynamic>{
        'place': <String, dynamic>{
          'name': 'Warung A',
          'rating': 4.6,
          'reviewCount': 10,
        },
        'reviews': <dynamic>[
          _review(
            'r1',
            'Ayam gepreknya enak, porsinya banyak dan pelayanannya cepat. Pasti beli lagi.',
          ),
          _review(
            'r2',
            'Pesanan datang terlambat dan nasinya sudah dingin. Cukup mengecewakan.',
            rating: 1,
            date: '2026-12-05T00:00:00Z',
          ),
        ],
      }),
    );

    test('fetch hanya mengisi pratinjau, belum masuk riwayat', () async {
      store.api = twoReviews();
      expect(await store.fetch(kPlace), isTrue);

      expect(store.fetched.length, 2);
      expect(store.fetched.first.id, 'r2'); // terbaru dulu
      expect(store.fetchSeconds, isNotNull);
      expect(store.place!.rating, 4.6);
      expect(store.hasData, isFalse);
      expect(store.history, isEmpty);
    });

    test(
      'rentang waktu dikirim ke server (bawaan Semua = tanpa days)',
      () async {
        final List<String?> days = <String?>[];
        store.api = _api((http.Request r) {
          days.add(r.url.queryParameters['days']);
          return _json(<String, dynamic>{'reviews': <dynamic>[]});
        });
        await store.fetch(kPlace);
        await store.setRange(90);
        await store.fetch(kPlace);
        expect(days, <String?>[null, '90']);
      },
    );

    test(
      'mengambil bertahap sampai nextPageToken habis (semua ulasan)',
      () async {
        final List<String?> tokens = <String?>[];
        store.api = _api((http.Request r) {
          final String? t = r.url.queryParameters['page_token'];
          tokens.add(t);
          final int n = t == null ? 0 : int.parse(t);
          return _json(<String, dynamic>{
            'pagesFetched': 8,
            'nextPageToken': n < 2 ? '${n + 1}' : null,
            'reviews': <dynamic>[
              for (int i = 0; i < 5; i++)
                _review('r$n-$i', 'Enak sekali $n $i'),
            ],
          });
        });

        expect(await store.fetch(kPlace), isTrue);
        expect(tokens, <String?>[null, '1', '2']);
        expect(store.fetched.length, 15);
        expect(store.busy, isFalse);
      },
    );

    test('berhenti di batas pengaman halaman', () async {
      int calls = 0;
      store.api = _api((http.Request r) {
        calls++;
        return _json(<String, dynamic>{
          'pagesFetched': 8,
          'nextPageToken': 'selalu-ada',
          'reviews': <dynamic>[_review('r$calls', 'ulasan $calls')],
        });
      });
      await store.fetch(kPlace);
      expect(calls, ReviewStore.maxPagesTotal ~/ 8); // 6 permintaan x 8 halaman
    });

    test(
      'terhenti di tengah jalan: ulasan yang sudah terambil tetap dipakai',
      () async {
        int calls = 0;
        store.api = _api((http.Request r) {
          calls++;
          if (calls == 2) {
            return _json(<String, String>{
              'error': 'Server terlalu lama menjawab.',
            }, 504);
          }
          return _json(<String, dynamic>{
            'pagesFetched': 8,
            'nextPageToken': 'lanjut',
            'reviews': <dynamic>[
              _review('a', 'Enak sekali'),
              _review('b', 'Murah dan enak'),
            ],
          });
        });

        expect(await store.fetch(kPlace), isFalse);
        expect(store.fetched.length, 2);
        expect(store.hasFetched, isTrue);
        expect(store.error, contains('2 ulasan sudah terambil'));
      },
    );

    test('analisis di HP: label benar dan belum disimpan', () async {
      store.api = twoReviews();
      await store.fetch(kPlace);
      final List<GoogleReview> hasil = await store.analyzeFetched();

      expect(
        hasil.firstWhere((GoogleReview r) => r.id == 'r2').label,
        'Negatif',
      );
      expect(
        hasil.firstWhere((GoogleReview r) => r.id == 'r1').label,
        'Positif',
      );
      expect(store.history, isEmpty);
    });

    test(
      'simpan ke riwayat: tanpa duplikat dan persentase berjumlah 100',
      () async {
        store.api = twoReviews();
        await store.fetch(kPlace);
        final List<GoogleReview> hasil = await store.analyzeFetched();

        expect(await store.saveToHistory(hasil), 2);
        expect(await store.saveToHistory(hasil), 0);
        expect(store.history.length, 2);
        expect(store.hasData, isTrue);
        expect(store.positifPct + store.netralPct + store.negatifPct, 100);
      },
    );

    test('hapus satu, urungkan, lalu hapus semua', () async {
      store.api = twoReviews();
      await store.fetch(kPlace);
      await store.saveToHistory(await store.analyzeFetched());

      final GoogleReview? removed = await store.deleteReview('r2');
      expect(removed, isNotNull);
      expect(store.history.map((GoogleReview r) => r.id), <String>['r1']);

      await store.saveToHistory(<GoogleReview>[removed!]); // Urungkan
      expect(store.history.length, 2);

      await store.clearHistory();
      expect(store.hasData, isFalse);
      expect(await store.deleteReview('tidak-ada'), isNull);
    });

    test('riwayat, tempat, dan rentang tersimpan; pratinjau tidak', () async {
      store.api = twoReviews();
      await store.fetch(kPlace);
      await store.saveToHistory(await store.analyzeFetched());
      await store.setRange(180);

      store.resetForTest();
      await store.load();
      expect(store.history.length, 2);
      expect(store.place!.name, 'Warung A');
      expect(store.rangeDays, 180);
      expect(store.fetched, isEmpty);
    });

    test('galat jaringan tidak menghapus riwayat', () async {
      store.api = twoReviews();
      await store.fetch(kPlace);
      await store.saveToHistory(await store.analyzeFetched());

      store.api = _api(
        (_) =>
            _json(<String, String>{'error': 'SerpApi: Invalid API key.'}, 502),
      );
      expect(await store.fetch(kPlace), isFalse);
      expect(store.error, contains('Invalid API key'));
      expect(store.history.length, 2);
      expect(store.hasFetched, isFalse);
    });
  });
}
