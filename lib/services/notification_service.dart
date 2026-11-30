import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../models/day_record.dart';
import '../models/reminder.dart';
import 'prayer_times_service.dart';
import 'storage_service.dart';

/// جدولة إشعارات محلية حقيقية (بتشتغل والتطبيق مقفول)
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _channelId = 'meds_channel';
  static const _prayerChannelId = 'prayer_channel';
  static const _prayerBase = 9000000;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(const InitializationSettings(android: android));
      _ready = true;
    } catch (e) {
      debugPrint('Notification init failed: $e');
    }
  }

  /// بيطلب إذن الإشعارات (أندرويد 13+) وإذن المنبهات الدقيقة
  Future<void> requestPermissions() async {
    try {
      await _android?.requestNotificationsPermission();
      final canExact = await _android?.canScheduleExactNotifications() ?? false;
      if (!canExact) {
        await _android?.requestExactAlarmsPermission();
      }
    } catch (e) {
      debugPrint('Permission request failed: $e');
    }
  }

  NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'تذكير الأدوية والمكملات',
          channelDescription: 'تذكيرات مواعيد الأدوية والفيتامينات والكرياتين',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );

  NotificationDetails get _prayerDetails => const NotificationDetails(
        android: AndroidNotificationDetails(
          _prayerChannelId,
          'مواقيت الصلاة',
          channelDescription: 'تنبيه عند دخول وقت كل صلاة',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );

  Future<AndroidScheduleMode> _mode() async {
    final canExact = await _android?.canScheduleExactNotifications() ?? false;
    return canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  tz.TZDateTime _nextInstance(int hour, int minute, int? weekday) {
    final now = tz.TZDateTime.now(tz.local);
    var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (weekday == null) {
      if (!t.isAfter(now)) {
        t = tz.TZDateTime(tz.local, t.year, t.month, t.day + 1, hour, minute);
      }
    } else {
      while (t.weekday != weekday || !t.isAfter(now)) {
        t = tz.TZDateTime(tz.local, t.year, t.month, t.day + 1, hour, minute);
      }
    }
    return t;
  }

  // ---------------- أدوية / فيتامينات / كرياتين ----------------
  Future<void> schedule(Reminder r) async {
    if (!_ready) return;
    await cancel(r.id);
    if (!r.enabled) return;
    final mode = await _mode();
    final title = '${r.type.emoji} ${r.name}';
    final body = r.note.isEmpty ? 'حان موعدك' : r.note;

    if (r.days.isEmpty || r.days.length == 7) {
      await _plugin.zonedSchedule(
        r.id * 10,
        title,
        body,
        _nextInstance(r.hour, r.minute, null),
        _details,
        androidScheduleMode: mode,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } else {
      for (final wd in r.days) {
        await _plugin.zonedSchedule(
          r.id * 10 + wd,
          title,
          body,
          _nextInstance(r.hour, r.minute, wd),
          _details,
          androidScheduleMode: mode,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      }
    }
  }

  Future<void> cancel(int reminderId) async {
    if (!_ready) return;
    for (int k = 0; k <= 7; k++) {
      await _plugin.cancel(reminderId * 10 + k);
    }
  }

  /// بيعيد جدولة كل التذكيرات (بيتنده عند فتح التطبيق)
  Future<void> rescheduleAll(List<Reminder> reminders) async {
    for (final r in reminders) {
      await schedule(r);
    }
  }

  // ---------------- مواقيت الصلاة ----------------
  /// بيجدول إشعارات الصلوات لـ 7 أيام جاية (بيتجدد كل ما التطبيق يتفتح)
  Future<void> schedulePrayerTimes(SelectedLocation? loc, bool enabled) async {
    if (!_ready) return;
    for (int d = 0; d < 8; d++) {
      for (int p = 0; p < 5; p++) {
        await _plugin.cancel(_prayerBase + d * 10 + p);
      }
    }
    if (!enabled || loc == null) return;
    final mode = await _mode();
    final now = tz.TZDateTime.now(tz.local);
    for (int d = 0; d < 7; d++) {
      final date = DateTime(now.year, now.month, now.day + d);
      final times = PrayerTimesService.compute(date, loc.lat, loc.lng, loc.tzFor(date));
      final map = times.asMap;
      for (int p = 0; p < kPrayers.length; p++) {
        final t = map[kPrayers[p].key];
        if (t == null) continue;
        final when = tz.TZDateTime(tz.local, date.year, date.month, date.day, t.hour, t.minute);
        if (!when.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          _prayerBase + d * 10 + p,
          'حان الآن وقت صلاة ${kPrayers[p].name}',
          'حيّ على الصلاة 🕌',
          when,
          _prayerDetails,
          androidScheduleMode: mode,
        );
      }
    }
  }

  Future<void> showTest() async {
    if (!_ready) return;
    await _plugin.show(0, '🕌 مساري', 'الإشعارات شغالة تمام ✅', _details);
  }
}
