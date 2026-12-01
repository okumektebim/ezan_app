import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/prayer_day.dart';
import '../models/settings.dart';

/// Vakit girince telefonu sessize alma (yalnızca Android).
/// Native taraf: android_native/ klasöründeki Kotlin dosyaları.
/// iOS, uygulamaların telefonu otomatik sessize almasına izin vermez.
class SilentService {
  static const _ch = MethodChannel('ezan/silent');
  static const _daysAhead = 14; // alarmlar ucuz, iOS gibi 64 sınırı yok

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// "Rahatsız Etmeyin" erişimi verilmiş mi?
  static Future<bool> hasAccess() async {
    if (!supported) return false;
    try {
      return await _ch.invokeMethod<bool>('hasAccess') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openAccessSettings() async {
    if (!supported) return;
    try {
      await _ch.invokeMethod('openAccessSettings');
    } catch (_) {}
  }

  /// Ayarlara göre sessiz pencerelerini hesaplar ve native tarafa verir.
  static Future<void> rebuild(List<PrayerDay> month, AppSettings s) async {
    if (!supported) return;
    final now = DateTime.now();
    final startDay = DateTime(now.year, now.month, now.day);
    final endDay = startDay.add(const Duration(days: _daysAhead));
    final windows = <Map<String, int>>[];

    for (final day in month) {
      if (day.date.isBefore(startDay) || !day.date.isBefore(endDay)) continue;
      for (final key in const ['imsak', 'ogle', 'ikindi', 'aksam', 'yatsi']) {
        final friday = key == 'ogle' && day.date.weekday == DateTime.friday;
        final pref = s.pref(key);
        final on = friday ? s.fridaySilent : pref.silent;
        if (!on) continue;
        final mins = friday ? s.fridaySilentMinutes : pref.silentMinutes;
        final from = day.times[key]!;
        final to = from.add(Duration(minutes: mins));
        if (!to.isAfter(now)) continue;
        windows.add({
          's': from.millisecondsSinceEpoch,
          'e': to.millisecondsSinceEpoch,
        });
      }
    }
    try {
      await _ch.invokeMethod('schedule', {'windows': windows});
    } catch (e) {
      debugPrint('Sessiz mod zamanlanamadı: $e');
    }
  }
}
