import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'review_models.dart';

class ReviewsApiException implements Exception {
  final String message;
  const ReviewsApiException(this.message);

  @override
  String toString() => message;
}

/// Klien ke backend WarungPandai (lihat folder backend/).
/// Alamat backend bawaan = server produksi. Bisa diganti saat build/run
/// (mis. ke backend lokal):
///   flutter run --dart-define=REVIEWS_API_URL=http://10.0.2.2:3000
/// API key SerpApi hanya ada di server, tidak pernah di aplikasi.
class ReviewsApi {
  static const String _envUrl = String.fromEnvironment(
    'REVIEWS_API_URL',
    defaultValue: 'https://warungpandai-api.vercel.app',
  );

  final String baseUrl;
  final http.Client? _injected;
  http.Client? _lazy;

  ReviewsApi({String? baseUrl, http.Client? client})
    : baseUrl = _trimSlash(baseUrl ?? _envUrl),
      _injected = client;

  static String _trimSlash(String s) =>
      s.endsWith('/') ? s.substring(0, s.length - 1) : s;

  // Dibuat saat dipakai, bukan saat konstruksi (singleton dibuat sangat awal).
  http.Client get _client => _injected ?? (_lazy ??= http.Client());

  bool get isConfigured => baseUrl.isNotEmpty;

  Future<List<PlaceInfo>> searchPlaces(String query) async {
    final Map<String, dynamic> j = await _get('/api/places', <String, String>{
      'q': query,
    });
    return (j['places'] as List<dynamic>? ?? <dynamic>[])
        .map((dynamic e) => PlaceInfo.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// [days] = hanya ulasan dalam N hari terakhir (null = sebanyak yang tersedia).
  /// Satu permintaan = beberapa halaman sekaligus; lanjutkan dengan [pageToken]
  /// dari hasil sebelumnya sampai `nextPageToken` bernilai null.
  Future<FetchedReviews> fetchReviews(
    PlaceInfo place, {
    int? days,
    String? pageToken,
  }) async {
    final Map<String, dynamic> j = await _get('/api/reviews', <String, String>{
      'data_id': place.dataId,
      'days': ?days?.toString(),
      'page_token': ?pageToken,
    });
    final Map<String, dynamic>? p = j['place'] as Map<String, dynamic>?;
    return FetchedReviews(
      pagesFetched: (j['pagesFetched'] as num?)?.toInt() ?? 1,
      nextPageToken: j['nextPageToken'] as String?,
      place: p == null
          ? null
          : PlaceInfo(
              name: (p['name'] as String?) ?? place.name,
              address: place.address,
              dataId: place.dataId,
              rating: (p['rating'] as num?)?.toDouble() ?? place.rating,
              reviewCount:
                  (p['reviewCount'] as num?)?.toInt() ?? place.reviewCount,
            ),
      reviews: (j['reviews'] as List<dynamic>? ?? <dynamic>[])
          .map((dynamic e) => RawReview.fromJson(e as Map<String, dynamic>))
          .where((RawReview r) => r.id.isNotEmpty && r.text.isNotEmpty)
          .toList(),
    );
  }

  /// Tanggal merah nasional tahun [year]: 'YYYY-MM-DD' -> nama.
  /// Kosong bila tahun itu belum diterbitkan oleh sumbernya.
  Future<Map<String, String>> fetchHolidays(int year) async {
    final Map<String, dynamic> j = await _get('/api/holidays', <String, String>{
      'year': '$year',
    });
    return <String, String>{
      for (final dynamic e in (j['holidays'] as List<dynamic>? ?? <dynamic>[]))
        if (e is Map<String, dynamic> && e['date'] is String && e['name'] is String)
          e['date'] as String: e['name'] as String,
    };
  }

  Future<Map<String, dynamic>> _get(
    String path,
    Map<String, String> query,
  ) async {
    if (!isConfigured) {
      throw const ReviewsApiException(
        'Alamat backend belum diatur (REVIEWS_API_URL).',
      );
    }
    final Uri uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    http.Response resp;
    try {
      resp = await _client.get(uri).timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const ReviewsApiException(
        'Server terlalu lama menjawab. Coba lagi.',
      );
    } catch (_) {
      throw const ReviewsApiException(
        'Tidak bisa menghubungi server. Periksa koneksi internet.',
      );
    }
    Map<String, dynamic>? body;
    try {
      body = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      body = null;
    }
    if (resp.statusCode != 200 || body == null) {
      final String? msg = body?['error'] as String?;
      throw ReviewsApiException(msg ?? 'Server membalas ${resp.statusCode}.');
    }
    return body;
  }
}
