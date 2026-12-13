/// Tempat (warung) di Google Maps.
class PlaceInfo {
  final String name;
  final String address;
  final double? rating;
  final int? reviewCount;
  final String dataId;

  const PlaceInfo({
    required this.name,
    required this.address,
    required this.dataId,
    this.rating,
    this.reviewCount,
  });

  factory PlaceInfo.fromJson(Map<String, dynamic> j) => PlaceInfo(
    name: (j['name'] as String?) ?? '',
    address: (j['address'] as String?) ?? '',
    dataId: (j['dataId'] as String?) ?? '',
    rating: (j['rating'] as num?)?.toDouble(),
    reviewCount: (j['reviewCount'] as num?)?.toInt(),
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': name,
    'address': address,
    'dataId': dataId,
    'rating': rating,
    'reviewCount': reviewCount,
  };
}

/// Ulasan mentah dari backend (belum dianalisis).
class RawReview {
  final String id;
  final String text;
  final int? stars;
  final DateTime? date;
  final String author;

  const RawReview({
    required this.id,
    required this.text,
    this.stars,
    this.date,
    this.author = '',
  });

  factory RawReview.fromJson(Map<String, dynamic> j) => RawReview(
    id: (j['id'] as String?) ?? '',
    text: ((j['text'] as String?) ?? '').trim(),
    stars: (j['rating'] as num?)?.round(),
    date: j['date'] == null
        ? null
        : DateTime.tryParse(j['date'] as String)?.toLocal(),
    author: (j['author'] as String?) ?? '',
  );
}

/// Ulasan Google beserta hasil analisis sentimennya (dihitung di HP).
class GoogleReview {
  final String id;
  final String text;
  final int? stars;
  final DateTime? date;
  final String author;

  /// 'Positif' | 'Netral' | 'Negatif'
  final String label;
  final int positifPct;
  final int netralPct;
  final int negatifPct;

  const GoogleReview({
    required this.id,
    required this.text,
    required this.label,
    required this.positifPct,
    required this.netralPct,
    required this.negatifPct,
    this.stars,
    this.date,
    this.author = '',
  });

  factory GoogleReview.fromJson(Map<String, dynamic> j) => GoogleReview(
    id: (j['id'] as String?) ?? '',
    text: (j['text'] as String?) ?? '',
    stars: (j['rating'] as num?)?.round(),
    date: j['date'] == null
        ? null
        : DateTime.tryParse(j['date'] as String)?.toLocal(),
    author: (j['author'] as String?) ?? '',
    label: (j['label'] as String?) ?? '',
    positifPct: (j['pos'] as num?)?.toInt() ?? 0,
    netralPct: (j['net'] as num?)?.toInt() ?? 0,
    negatifPct: (j['neg'] as num?)?.toInt() ?? 0,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'text': text,
    'rating': stars,
    'date': date?.toUtc().toIso8601String(),
    'author': author,
    'label': label,
    'pos': positifPct,
    'net': netralPct,
    'neg': negatifPct,
  };
}

/// Hasil mentah dari backend: ulasan belum dianalisis.
class FetchedReviews {
  final PlaceInfo? place;
  final List<RawReview> reviews;
  final int pagesFetched;

  /// Tidak null = masih ada halaman; panggil lagi dengan token ini.
  final String? nextPageToken;

  const FetchedReviews({
    this.place,
    required this.reviews,
    this.pagesFetched = 1,
    this.nextPageToken,
  });
}
