import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/ug.dart';
import '../models/prayer_day.dart';
import '../models/settings.dart';
import '../services/prayer_api.dart';
import '../services/notification_service.dart';
import '../services/silent_service.dart';
import '../services/status_service.dart';

/// Tüm ekranların paylaştığı durum: vakitler, ayarlar, takip.
class AppState extends ChangeNotifier {
  AppState._();
  static final instance = AppState._();

  final api = PrayerApi();
  List<PrayerDay> month = [];
  AppSettings settings = AppSettings();
  String? error;
  bool loading = false;
  String cityName = '';
  bool silentAccess = false;
  Set<String> _done = {};

  Future<void> init() async {
    settings = await AppSettings.load();
    final p = await SharedPreferences.getInstance();
    _done = (p.getStringList('done_v1') ?? []).toSet();
    await load();
  }

  Future<void> load({bool force = false}) async {
    loading = true;
    error = null;
    notifyListeners();
    final loc = await SavedLocation.load();
    cityName = loc?.name ?? '';
    silentAccess = await SilentService.hasAccess();

    if (loc == null) {
      loading = false;
      error = Ug.needSetup;
      notifyListeners();
      return;
    }
    try {
      month = await api.months(loc, force: force);
      await NotificationService.requestPermissions();
      await reschedule();
    } catch (e) {
      error = Ug.loadFailed(e);
    }
    loading = false;
    notifyListeners();
  }

  Future<void> saveSettings() async {
    await settings.save();
    await reschedule();
    notifyListeners();
  }

  Future<void> reschedule() async {
    if (month.isEmpty) return;
    await NotificationService.rebuild(month, settings);
    await SilentService.rebuild(month, settings);
    await StatusService.rebuild(month, settings);
  }

  Future<void> refreshSilentAccess() async {
    silentAccess = await SilentService.hasAccess();
    notifyListeners();
  }

  // ---- Türetilmiş veri ----
  PrayerDay? get today {
    final n = DateTime.now();
    for (final d in month) {
      if (d.date.year == n.year && d.date.month == n.month && d.date.day == n.day) return d;
    }
    return null;
  }

  /// Sıradaki vakit (bugün bittiyse yarının ilk vakti).
  (String, DateTime)? get next {
    final now = DateTime.now();
    final from = DateTime(now.year, now.month, now.day);
    for (final d in month.where((d) => !d.date.isBefore(from))) {
      for (final k in PrayerDay.prayerKeys) {
        if (d.times[k]!.isAfter(now)) return (PrayerDay.prayerNames[k]!, d.times[k]!);
      }
    }
    return null;
  }

  List<PrayerDay> get upcomingFasts =>
      month.where((d) => d.date.isAfter(DateTime.now()) && d.isFastingDay).take(8).toList();

  // ---- Günlük namaz takibi ----
  String _key(DateTime d, String prayer) => '${d.year}-${d.month}-${d.day}|$prayer';
  bool isPrayed(DateTime d, String prayer) => _done.contains(_key(d, prayer));

  Future<void> togglePrayed(DateTime d, String prayer) async {
    final k = _key(d, prayer);
    _done.contains(k) ? _done.remove(k) : _done.add(k);
    final p = await SharedPreferences.getInstance();
    await p.setStringList('done_v1', _done.toList());
    notifyListeners();
  }
}
