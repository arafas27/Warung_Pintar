import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/review_store.dart';
import '../data/sales_store.dart';

/// Profil warung & pilihan pengguna, disimpan di perangkat.
class ShopState extends ChangeNotifier {
  ShopState._();
  static final ShopState instance = ShopState._();

  static const String _prefsKey = 'shop_v1';
  static const String defaultName = 'Warung Saya';

  bool _isLoggedIn = false;
  bool get isLoggedIn => _isLoggedIn;

  String shopName = defaultName;
  String category = 'Makanan';
  String city = '';

  /// true = pengguna memilih "Data contoh" (contoh sentimen boleh tampil).
  bool useSampleData = true;
  bool reminderEnabled = false;

  String get shopInitials {
    final List<String> parts = shopName
        .trim()
        .split(RegExp(r'\s+'))
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'WS';
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    final String one = parts.first;
    return one.substring(0, one.length >= 2 ? 2 : 1).toUpperCase();
  }

  /// Selesai dari layar perkenalan.
  Future<void> login({
    required String name,
    required String cat,
    required bool useSampleData,
  }) async {
    shopName = name.trim().isEmpty ? defaultName : name.trim();
    category = cat;
    this.useSampleData = useSampleData;
    // Data disiapkan dulu supaya layar utama langsung tampil benar.
    if (useSampleData) {
      await SalesStore.instance.fillWithSample();
    } else {
      await SalesStore.instance.clearAll();
      await ReviewStore.instance.clearHistory();
    }
    _isLoggedIn = true;
    notifyListeners();
    await _persist();
  }

  Future<void> updateProfile({
    required String name,
    required String cat,
    required String address,
  }) async {
    if (name.trim().isNotEmpty) shopName = name.trim();
    category = cat;
    city = address.trim();
    notifyListeners();
    await _persist();
  }

  Future<void> setReminder(bool value) async {
    reminderEnabled = value;
    notifyListeners();
    await _persist();
  }

  /// Setelah "Hapus semua data": contoh tidak boleh muncul lagi.
  Future<void> markDataCleared() async {
    useSampleData = false;
    notifyListeners();
    await _persist();
  }

  Future<void> load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_prefsKey);
      if (raw == null) return;
      final Map<String, dynamic> j = jsonDecode(raw) as Map<String, dynamic>;
      _isLoggedIn = j['loggedIn'] as bool? ?? false;
      shopName = j['name'] as String? ?? defaultName;
      category = j['category'] as String? ?? 'Makanan';
      city = j['city'] as String? ?? '';
      useSampleData = j['sample'] as bool? ?? true;
      reminderEnabled = j['reminder'] as bool? ?? false;
      notifyListeners();
    } catch (e) {
      debugPrint('ShopState: profil tidak terbaca ($e)');
    }
  }

  Future<void> _persist() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode(<String, dynamic>{
          'loggedIn': _isLoggedIn,
          'name': shopName,
          'category': category,
          'city': city,
          'sample': useSampleData,
          'reminder': reminderEnabled,
        }),
      );
    } catch (e) {
      debugPrint('ShopState: gagal menyimpan ($e)');
    }
  }

  @visibleForTesting
  void resetForTest({bool loggedIn = true}) {
    _isLoggedIn = loggedIn;
    shopName = 'Warung Bu Sari';
    category = 'Makanan';
    city = 'Malang';
    useSampleData = true;
    reminderEnabled = false;
  }
}
