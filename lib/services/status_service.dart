import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../l10n/ug.dart';
import '../models/prayer_day.dart';
import '../models/settings.dart';

/// Üst bildirim çubuğundaki sabit vakit satırı ve ana ekran widget'ı (yalnızca Android).
/// Dart yalnızca verileri (önümüzdeki günlerin vakitleri) native tarafa verir;
/// gösterme ve her vakitte yenileme Kotlin'de yapılır (StatusScheduler).
class StatusService {
  static const _ch = MethodChannel('ezan/status');
  static const _daysAhead = 14;

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> rebuild(List<PrayerDay> month, AppSettings s) async {
    if (!supported) return;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: _daysAhead));
    final days = <Map<String, dynamic>>[];
    for (final d in month) {
      if (d.date.isBefore(start) || !d.date.isBefore(end)) continue;
      days.add({
        'ymd': d.date.year * 10000 + d.date.month * 100 + d.date.day,
        'fri': d.date.weekday == DateTime.friday,
        'date': Ug.gregorianWithDay(d.date),
        'hijri': d.hijriUg,
        't': [
          for (final k in PrayerDay.prayerKeys)
            d.times[k]!.millisecondsSinceEpoch,
        ],
      });
    }
    final payload = {
      'on': s.statusNotif,
      'names': [for (final k in PrayerDay.prayerKeys) Ug.prayerNames[k]],
      'friday': Ug.fridayShort,
      'next': Ug.nextPrayer,
      'openApp': Ug.statusOpenApp,
      'days': days,
    };
    try {
      await _ch.invokeMethod('update', jsonEncode(payload));
    } catch (e) {
      debugPrint('Durum çubuğu güncellenemedi: $e');
    }
  }

  /// Launcher destekliyorsa ana ekrana widget ekleme penceresini açar.
  /// false: elle eklemek gerekir (uzun bas → Widget).
  static Future<bool> pinWidget() async {
    if (!supported) return false;
    try {
      return await _ch.invokeMethod<bool>('pinWidget') ?? false;
    } catch (_) {
      return false;
    }
  }
}
