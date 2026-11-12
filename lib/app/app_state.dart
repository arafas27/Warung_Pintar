import 'package:flutter/foundation.dart';

/// Navigasi tab sederhana untuk aplikasi statis.
///
/// Catatan: nanti diganti Riverpod (`StateProvider`) + go_router.
/// Untuk sekarang cukup satu notifier global supaya layar lain bisa
/// memindahkan tab (mis. tombol "Aksi Cepat" di Dashboard).
class AppTab {
  const AppTab._();

  static const int dashboard = 0;
  static const int input = 1;
  static const int sentiment = 2;
  static const int history = 3;

  static final ValueNotifier<int> index = ValueNotifier<int>(dashboard);

  static void go(int i) => index.value = i;
}
