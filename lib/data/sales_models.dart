/// Model data penjualan yang disimpan di perangkat.
library;

/// Barang yang dijual warung, beserta harga yang biasa dipakai.
class Product {
  final String id;
  final String name;
  final String category;
  final int price;

  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
  });

  Product copyWith({String? name, String? category, int? price}) => Product(
    id: id,
    name: name ?? this.name,
    category: category ?? this.category,
    price: price ?? this.price,
  );

  Map<String, Object> toJson() => <String, Object>{
    'id': id,
    'name': name,
    'category': category,
    'price': price,
  };

  factory Product.fromJson(Map<String, dynamic> j) => Product(
    id: j['id'] as String,
    name: j['name'] as String,
    category: j['category'] as String,
    price: (j['price'] as num).toInt(),
  );
}

/// Satu baris barang dalam catatan harian (mode Rinci).
/// Nama & harga disalin supaya catatan lama tidak berubah
/// ketika harga barang di katalog diubah.
class SaleItem {
  final String productId;
  final String name;
  final String category;
  final int price;
  final int qty;

  const SaleItem({
    required this.productId,
    required this.name,
    required this.category,
    required this.price,
    required this.qty,
  });

  int get subtotal => price * qty;

  SaleItem withQty(int q) => SaleItem(
    productId: productId,
    name: name,
    category: category,
    price: price,
    qty: q,
  );

  Map<String, Object> toJson() => <String, Object>{
    'productId': productId,
    'name': name,
    'category': category,
    'price': price,
    'qty': qty,
  };

  factory SaleItem.fromJson(Map<String, dynamic> j) => SaleItem(
    productId: j['productId'] as String,
    name: j['name'] as String,
    category: j['category'] as String,
    price: (j['price'] as num).toInt(),
    qty: (j['qty'] as num).toInt(),
  );
}

/// Catatan penjualan satu hari. Satu tanggal = satu catatan.
///
/// [quickTotal] = omzet yang diketik langsung (mode Cepat).
/// [items] = barang yang dirinci (mode Rinci).
/// Total harian = quickTotal + jumlah subtotal barang, jadi kedua mode
/// bisa digabung (mis. pagi dicatat cepat, sore dirinci).
class DailySale {
  final DateTime date;
  final int quickTotal;
  final List<SaleItem> items;

  const DailySale({
    required this.date,
    this.quickTotal = 0,
    this.items = const <SaleItem>[],
  });

  int get itemsTotal =>
      items.fold<int>(0, (int a, SaleItem i) => a + i.subtotal);
  int get total => quickTotal + itemsTotal;
  int get itemCount => items.fold<int>(0, (int a, SaleItem i) => a + i.qty);

  /// Gabungkan catatan lain ke catatan ini (dipakai saat "Tambahkan").
  DailySale merge(DailySale other) {
    final Map<String, SaleItem> map = <String, SaleItem>{
      for (final SaleItem i in items) _key(i): i,
    };
    for (final SaleItem i in other.items) {
      final SaleItem? old = map[_key(i)];
      map[_key(i)] = old == null ? i : old.withQty(old.qty + i.qty);
    }
    return DailySale(
      date: date,
      quickTotal: quickTotal + other.quickTotal,
      items: map.values.toList(),
    );
  }

  static String _key(SaleItem i) => '${i.productId}@${i.price}';

  Map<String, Object> toJson() => <String, Object>{
    'date': dateKey(date),
    'quickTotal': quickTotal,
    'items': items.map((SaleItem i) => i.toJson()).toList(),
  };

  factory DailySale.fromJson(Map<String, dynamic> j) => DailySale(
    date: DateTime.parse(j['date'] as String),
    quickTotal: (j['quickTotal'] as num? ?? 0).toInt(),
    items: (j['items'] as List<dynamic>? ?? <dynamic>[])
        .map((dynamic e) => SaleItem.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

/// Ringkasan penjualan satu barang dalam suatu periode.
class ProductRank {
  final String name;
  final String category;
  final int qty;
  final int revenue;

  const ProductRank(this.name, this.category, this.qty, this.revenue);
}

/// "2026-12-03" — kunci tanggal tanpa jam.
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
