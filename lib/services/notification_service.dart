import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../l10n/ug.dart';
import '../models/prayer_day.dart';
import '../models/settings.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  // iOS aynı anda en fazla 64 bekleyen bildirime izin verir.
  static const _daysAhead = 7;

  /// Yerel bildirimler yalnızca Android, iOS ve macOS'ta kurulur.
  /// Web ve Windows/Linux'ta uygulama çalışır ama bildirim zamanlanmaz.
  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  static Future<void> init() async {
    if (!supported) return;
    tzdata.initializeTimeZones();
    final timezone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timezone.identifier));

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
        const InitializationSettings(android: android, iOS: darwin, macOS: darwin));
  }

  static Future<void> requestPermissions() async {
    if (!supported) return;
    final a = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await a?.requestNotificationsPermission();
    await a?.requestExactAlarmsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    await _plugin
        .resolvePlatformSpecificImplementation<MacOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  /// Vakit bildirimi: seçilen sese göre kanal. Android'de kanal sesi sonradan
  /// değişmez, bu yüzden her ses için ayrı kanal kimliği kullanılır.
  static NotificationDetails _prayerDetails(PrayerPref pref) {
    AndroidNotificationSound? sound;
    var channel = 'prayer';
    if (pref.soundType == 'raw' && pref.soundValue.isNotEmpty) {
      sound = RawResourceAndroidNotificationSound(pref.soundValue);
      channel = 'prayer_raw_${pref.soundValue}';
    } else if (pref.soundType == 'uri' && pref.soundValue.isNotEmpty) {
      sound = UriAndroidNotificationSound(pref.soundValue);
      channel = 'prayer_uri_${pref.soundValue.hashCode.abs().toRadixString(16)}';
    }
    return _details(channel, Ug.chPrayer, sound: sound);
  }

  static NotificationDetails _details(String channel, String channelName,
          {AndroidNotificationSound? sound}) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          channel,
          channelName,
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          sound: sound,
        ),
        iOS: const DarwinNotificationDetails(presentSound: true),
        macOS: const DarwinNotificationDetails(presentSound: true),
      );

  static Future<void> _schedule(
      int id, String title, String body, DateTime when, NotificationDetails d) async {
    if (!when.isAfter(DateTime.now())) return;
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(when, tz.local),
      d,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Önümüzdeki [_daysAhead] gün için bildirimleri yeniden kurar.
  /// Uygulama açıldığında ve ayarlar kaydedildiğinde çağrılır.
  /// Bildirim kimliği: gün sırası * 20 + tür (0-5 vakitler, 10 akşam öncesi,
  /// 11 sahur, 12 Cuma hatırlatma, 13 iftar).
  static Future<void> rebuild(List<PrayerDay> month, AppSettings s) async {
    if (!supported) return;
    await _plugin.cancelAll();

    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = start.add(const Duration(days: _daysAhead));
    final upcoming =
        month.where((d) => !d.date.isBefore(start) && d.date.isBefore(end)).toList();

    for (final day in upcoming) {
      final base = day.date.difference(start).inDays * 20;
      final isFriday = day.date.weekday == DateTime.friday;

      // 1) Her vakit için ayrı bildirim
      for (var k = 0; k < PrayerDay.prayerKeys.length; k++) {
        final key = PrayerDay.prayerKeys[k];
        final pref = s.pref(key);
        if (!pref.notify) continue;
        final t = day.times[key]!.subtract(Duration(minutes: pref.lead));
        final friday = key == 'ogle' && isFriday;
        final title = friday ? Ug.fridayTitle : Ug.notifPrayerTitle;
        final body = friday
            ? (pref.lead == 0 ? Ug.fridayNow : Ug.fridayBefore(pref.lead))
            : Ug.notifPrayerBody(Ug.prayerNames[key]!, pref.lead);
        await _schedule(base + k, title, body, t, _prayerDetails(pref));
      }

      // 2) Cuma ek hatırlatma
      if (isFriday && s.fridayReminder) {
        await _schedule(
          base + 12,
          Ug.fridayTitle,
          Ug.fridayBefore(s.fridayLead),
          day.times['ogle']!.subtract(Duration(minutes: s.fridayLead)),
          _details('prayer', Ug.chPrayer),
        );
      }

      // 3) Ramazan: sahur + iftar
      final ramadan = day.hijriMonth == 9 && s.ramadanAlerts;
      if (ramadan) {
        await _schedule(
          base + 11,
          Ug.notifSahurTitle,
          Ug.notifSahurBody(Ug.ramadanFast, s.sahurLead),
          day.times['imsak']!.subtract(Duration(minutes: s.sahurLead)),
          _details('fasting', Ug.chFasting),
        );
        await _schedule(
          base + 13,
          Ug.notifIftarTitle,
          Ug.notifIftarBody(s.iftarLead),
          day.times['aksam']!.subtract(Duration(minutes: s.iftarLead)),
          _details('fasting', Ug.chFasting),
        );
        continue; // Ramazanda ayrıca Pazartesi/Perşembe/beyaz gün uyarısı gerekmez
      }

      // 4) Beyaz gün ve Pazartesi/Perşembe orucu
      final white = day.isWhiteDay && s.whiteDays;
      final monThu = day.isMonThu && s.monThu;
      if (white || monThu) {
        final label = white && monThu
            ? day.fastingLabel
            : (white ? Ug.whiteDayFast : Ug.monThuFast(day.date));
        final eve = DateTime(day.date.year, day.date.month, day.date.day)
            .subtract(const Duration(days: 1))
            .add(Duration(hours: s.eveningHour));
        await _schedule(base + 10, Ug.notifTomorrowFastTitle,
            Ug.notifTomorrowFastBody(label), eve, _details('fasting', Ug.chFasting));
        await _schedule(
          base + 11,
          Ug.notifSahurTitle,
          Ug.notifSahurBody(label, s.sahurLead),
          day.times['imsak']!.subtract(Duration(minutes: s.sahurLead)),
          _details('fasting', Ug.chFasting),
        );
      }
    }
  }
}
