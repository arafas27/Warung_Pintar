import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../app/shop_state.dart';
import 'sales_store.dart';

/// Jam pengingat (waktu HP).
const int kReminderHour = 20;

/// Banyaknya hari yang dijadwalkan di muka; diperbarui tiap aplikasi dibuka
/// atau penjualan berubah.
const int kReminderDays = 14;

/// Jadwal pengingat mulai [now]. Hari ini dilewati bila penjualan sudah
/// dicatat atau jamnya sudah lewat.
List<DateTime> reminderTimes(DateTime now, {required bool recordedToday}) {
  final List<DateTime> out = <DateTime>[];
  for (int i = 0; out.length < kReminderDays; i++) {
    final DateTime t = DateTime(now.year, now.month, now.day + i, kReminderHour);
    if (i == 0 && (recordedToday || !t.isAfter(now))) continue;
    out.add(t);
  }
  return out;
}

/// Bagian yang menyentuh sistem operasi (diganti tiruan saat tes).
abstract class ReminderBackend {
  bool get isSupported;
  Future<bool> requestPermission();
  Future<void> cancelAll();
  Future<void> schedule(int id, DateTime when);
}

class _AndroidReminderBackend implements ReminderBackend {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  @override
  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_reminder'),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    final bool? ok = await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    return ok ?? false;
  }

  @override
  Future<void> cancelAll() async {
    await _init();
    await _plugin.cancelAll();
  }

  @override
  Future<void> schedule(int id, DateTime when) async {
    await _init();
    await _plugin.zonedSchedule(
      id: id,
      // Disimpan sebagai saat yang sama dalam UTC; Indonesia tidak mengenal DST.
      scheduledDate: tz.TZDateTime.from(when, tz.UTC),
      title: 'Catat penjualan hari ini',
      body: 'Penjualan hari ini belum dicatat.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'catat_penjualan',
          'Pengingat catat penjualan',
          channelDescription: 'Pengingat harian pukul 20.00',
        ),
      ),
      // Tidak perlu izin alarm presisi; bisa terlambat beberapa menit.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}

/// Mengatur pengingat harian "penjualan belum dicatat".
class ReminderService {
  ReminderService._();
  static final ReminderService instance = ReminderService._();

  ReminderBackend backend = _AndroidReminderBackend();
  bool _listening = false;
  Future<void> _queue = Future<void>.value();

  bool get isSupported => backend.isSupported;

  /// Dipanggil sekali saat aplikasi dibuka.
  Future<void> start() async {
    if (!_listening) {
      _listening = true;
      SalesStore.instance.addListener(sync);
    }
    await sync();
  }

  /// Nyalakan/matikan. false = tidak bisa dinyalakan (izin ditolak atau
  /// perangkat tidak didukung).
  Future<bool> setEnabled(bool value) async {
    if (value) {
      if (!isSupported) return false;
      try {
        if (!await backend.requestPermission()) return false;
      } catch (e) {
        debugPrint('ReminderService: izin gagal ($e)');
        return false;
      }
    }
    await ShopState.instance.setReminder(value);
    await sync();
    return true;
  }

  /// Susun ulang jadwal sesuai keadaan sekarang (dijalankan berurutan).
  Future<void> sync() => _queue = _queue.then((_) => _sync());

  Future<void> _sync() async {
    if (!isSupported) return;
    try {
      await backend.cancelAll();
      if (!ShopState.instance.reminderEnabled) return;
      final List<DateTime> times = reminderTimes(
        DateTime.now(),
        recordedToday:
            SalesStore.instance.saleOn(SalesStore.today) != null ||
            SalesStore.instance.isClosed(SalesStore.today),
      );
      for (int i = 0; i < times.length; i++) {
        await backend.schedule(i + 1, times[i]);
      }
    } catch (e) {
      debugPrint('ReminderService: gagal menjadwalkan ($e)');
    }
  }
}
