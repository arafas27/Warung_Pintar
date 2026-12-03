import 'package:flutter/material.dart';

/// Ikon per kategori produk.
IconData categoryIcon(String kategori) {
  switch (kategori) {
    case 'Makanan':
      return Icons.ramen_dining_rounded;
    case 'Minuman':
      return Icons.local_cafe_rounded;
    case 'Sembako':
      return Icons.shopping_basket_rounded;
    default:
      return Icons.inventory_2_rounded;
  }
}
