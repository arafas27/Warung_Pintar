import 'package:flutter/foundation.dart';

class ShopState extends ChangeNotifier {
  ShopState._();
  static final ShopState instance = ShopState._();

  bool _isLoggedIn = false;
  bool get isLoggedIn => _isLoggedIn;

  String shopName = 'Warung Mbak Rina';
  String shopInitials = 'MR';
  String category = 'Makanan';
  String city = 'Malang';
  bool reminderEnabled = true;

  void login({required String name, required String cat, required bool useSampleData}) {
    shopName = name;
    category = cat;
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      shopInitials = '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (name.isNotEmpty) {
      shopInitials = name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
    }
    _isLoggedIn = true;
    notifyListeners();
  }

  void updateProfile({required String name, required String cat, required String address}) {
    shopName = name;
    category = cat;
    city = address;
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      shopInitials = '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (name.isNotEmpty) {
      shopInitials = name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
    }
    notifyListeners();
  }

  void toggleReminder(bool value) {
    reminderEnabled = value;
    notifyListeners();
  }

  void logout() {
    _isLoggedIn = false;
    notifyListeners();
  }
}
