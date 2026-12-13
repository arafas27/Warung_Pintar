import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:warungpandai/data/holiday_store.dart';
import 'package:warungpandai/data/reviews_api.dart';
import 'package:warungpandai/ml/sales_forecaster.dart';

http.Response _json(Object body, [int code = 200]) => http.Response(
  jsonEncode(body),
  code,
  headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
);

ReviewsApi _api(http.Response Function(http.Request) h, List<String> log) =>
    ReviewsApi(
      baseUrl: 'http://backend.test',
      client: MockClient((http.Request r) async {
        log.add(r.url.queryParameters['year'] ?? '');
        return h(r);
      }),
    );

Map<String, dynamic> _data(String year) => <String, dynamic>{
  'year': int.parse(year),
  'holidays': year == '2026'
      ? <dynamic>[
          <String, String>{'date': '2026-03-20', 'name': 'Hari Raya Idul Fitri 1447 Hijriyah'},
          <String, String>{'date': '2026-05-27', 'name': 'Hari Raya Idul Adha 1447 Hijriyah'},
          <String, String>{'date': '2026-12-25', 'name': 'Hari Raya Natal'},
        ]
      : <dynamic>[],
};

void main() {
  final HolidayStore store = HolidayStore.instance;
  final DateTime now = DateTime(2026, 12, 13);

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    store.resetForTest();
  });

  test('tanpa data: memakai 5 tanggal merah tetap sebagai cadangan', () {
    expect(store.nameOf(DateTime(2026, 8, 17)), 'Hari Kemerdekaan RI');
    expect(store.isHoliday(DateTime(2026, 5, 27)), isFalse); // Idul Adha belum diketahui
  });

  test('refresh mengisi kalender dari server: hari raya berpindah ikut dikenali', () async {
    final List<String> log = <String>[];
    store.api = _api((http.Request r) => _json(_data(r.url.queryParameters['year']!)), log);
    await store.refresh(now: now);

    expect(log, <String>['2026', '2027']);
    expect(store.nameOf(DateTime(2026, 5, 27)), contains('Idul Adha'));
    expect(store.isHoliday(DateTime(2026, 8, 17)), isFalse, reason: 'tahun 2026 sudah ada: hanya daftar resmi');
    // 2027 belum terbit (kosong) -> tetap cadangan tetap.
    expect(store.hasYear(2027), isFalse);
    expect(store.nameOf(DateTime(2027, 12, 25)), 'Hari Raya Natal');
  });

  test('Idul Fitri tampil sebagai libur tapi tidak dihitung sebagai efek naik di model', () async {
    store.api = _api((http.Request r) => _json(_data(r.url.queryParameters['year']!)), <String>[]);
    await store.refresh(now: now);
    final DateTime fitri = DateTime(2026, 3, 20);
    expect(store.isHoliday(fitri), isTrue);
    expect(store.affectsModel(fitri), isFalse);
    expect(store.affectsModel(DateTime(2026, 5, 27)), isTrue);
  });

  test('cache tersimpan di HP dan tidak diunduh ulang sebelum usang', () async {
    final List<String> log = <String>[];
    store.api = _api((http.Request r) => _json(_data(r.url.queryParameters['year']!)), log);
    await store.refresh(now: now);

    store.resetForTest(); // simulasi aplikasi dibuka lagi
    final List<String> log2 = <String>[];
    store.api = _api((http.Request r) => _json(_data(r.url.queryParameters['year']!)), log2);
    await store.load();
    expect(store.nameOf(DateTime(2026, 5, 27)), contains('Idul Adha'));

    await store.refresh(now: now.add(const Duration(hours: 2)));
    expect(log2, isEmpty, reason: '2026 masih baru; 2027 kosong tapi baru dicek (<1 hari)');

    await store.refresh(now: now.add(const Duration(days: 8)));
    expect(log2, <String>['2026', '2027']);
  });

  test('gagal terhubung: tidak error, cache lama tidak hilang', () async {
    store.api = _api((http.Request r) => _json(_data(r.url.queryParameters['year']!)), <String>[]);
    await store.refresh(now: now);

    store.api = _api((http.Request r) => _json(<String, String>{'error': 'rusak'}, 502), <String>[]);
    await store.refresh(now: now.add(const Duration(days: 30)));
    expect(store.nameOf(DateTime(2026, 5, 27)), contains('Idul Adha'));
  });

  test('inRange mengembalikan libur dalam rentang prediksi', () async {
    store.api = _api((http.Request r) => _json(_data(r.url.queryParameters['year']!)), <String>[]);
    await store.refresh(now: now);
    final List<MapEntry<DateTime, String>> r = store.inRange(DateTime(2026, 12, 20), DateTime(2026, 12, 27));
    expect(r.map((MapEntry<DateTime, String> e) => e.value), <String>['Hari Raya Natal']);
  });

  test('prediksi memakai kalender: hari raya berpindah mengubah hasil, Idul Fitri tidak', () async {
    final Map<DateTime, int> hist = <DateTime, int>{
      for (int i = 1; i <= 21; i++) DateTime(2026, 5, 27 - i): 700000,
    };
    List<int> run(DateTime start) =>
        SalesForecaster.instance.forecast(history: hist, start: start, horizon: 1)!.values;

    final DateTime adha = DateTime(2026, 5, 27);
    final int tanpa = run(adha).first; // belum ada data tahun 2026 -> cadangan
    store.api = _api((http.Request r) => _json(_data(r.url.queryParameters['year']!)), <String>[]);
    await store.refresh(now: now);
    final int dengan = run(adha).first;
    expect(dengan, greaterThan(tanpa), reason: 'Idul Adha dihitung libur -> prediksi naik');

    final Map<DateTime, int> hist2 = <DateTime, int>{
      for (int i = 1; i <= 21; i++) DateTime(2026, 3, 20 - i): 700000,
    };
    store.resetForTest();
    final int fitriTanpa = SalesForecaster.instance
        .forecast(history: hist2, start: DateTime(2026, 3, 20), horizon: 1)!.values.first;
    store.api = _api((http.Request r) => _json(_data(r.url.queryParameters['year']!)), <String>[]);
    await store.refresh(now: now);
    final int fitriDengan = SalesForecaster.instance
        .forecast(history: hist2, start: DateTime(2026, 3, 20), horizon: 1)!.values.first;
    expect(fitriDengan, fitriTanpa, reason: 'Idul Fitri hanya label, bukan efek naik');
  });
}
