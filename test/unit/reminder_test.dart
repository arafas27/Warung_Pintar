import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:warungpandai/app/shop_state.dart';
import 'package:warungpandai/data/reminder_service.dart';
import 'package:warungpandai/data/sales_models.dart';
import 'package:warungpandai/data/sales_store.dart';

class _Fake implements ReminderBackend {
  bool allow = true;
  int asked = 0;
  final Map<int, DateTime> scheduled = <int, DateTime>{};

  @override
  bool get isSupported => true;
  @override
  Future<bool> requestPermission() async {
    asked++;
    return allow;
  }

  @override
  Future<void> cancelAll() async => scheduled.clear();
  @override
  Future<void> schedule(int id, DateTime when) async => scheduled[id] = when;
}

void main() {
  late _Fake fake;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    ShopState.instance.resetForTest();
    SalesStore.instance.resetToSeed(); // hari ini belum dicatat
    fake = _Fake();
    ReminderService.instance.backend = fake;
  });

  test('jadwal: hari ini ikut hanya bila belum dicatat dan belum lewat jam 20', () {
    final DateTime pagi = DateTime(2026, 12, 16, 8);
    final DateTime malam = DateTime(2026, 12, 16, 21);
    expect(reminderTimes(pagi, recordedToday: false).first, DateTime(2026, 12, 16, 20));
    expect(reminderTimes(pagi, recordedToday: true).first, DateTime(2026, 12, 17, 20));
    expect(reminderTimes(malam, recordedToday: false).first, DateTime(2026, 12, 17, 20));
    expect(reminderTimes(pagi, recordedToday: false).length, kReminderDays);
  });

  test('menyalakan: minta izin, tersimpan, dan terjadwal', () async {
    expect(await ReminderService.instance.setEnabled(true), isTrue);
    expect(fake.asked, 1);
    expect(ShopState.instance.reminderEnabled, isTrue);
    expect(fake.scheduled.length, kReminderDays);
  });

  test('izin ditolak: tetap mati dan tidak ada jadwal', () async {
    fake.allow = false;
    expect(await ReminderService.instance.setEnabled(true), isFalse);
    expect(ShopState.instance.reminderEnabled, isFalse);
    expect(fake.scheduled, isEmpty);
  });

  test('mematikan menghapus jadwal; mencatat penjualan melewati hari ini', () async {
    await ReminderService.instance.setEnabled(true);
    await SalesStore.instance.saveSale(
      DailySale(date: SalesStore.today, quickTotal: 50000),
      replace: true,
    );
    await ReminderService.instance.sync();
    expect(fake.scheduled[1]!.day, isNot(SalesStore.today.day));

    await ReminderService.instance.setEnabled(false);
    expect(fake.scheduled, isEmpty);
  });
}
