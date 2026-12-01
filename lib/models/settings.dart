import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Tek bir vakit için ayar.
class PrayerPref {
  bool notify; // vakit bildirimi
  int lead; // vakitten kaç dk önce (0 = tam vaktinde)
  bool silent; // vakit girince telefonu sessize al (Android)
  int silentMinutes; // ne kadar süre sessiz kalsın

  // Bildirim sesi (Android): 'default' | 'raw' (uygulamaya gömülü) | 'uri' (telefondan seçilen)
  String soundType;
  String soundValue; // raw için kaynak adı, uri için içerik adresi
  String soundLabel; // ekranda gösterilen ad

  PrayerPref({
    this.notify = true,
    this.lead = 0,
    this.silent = false,
    this.silentMinutes = 20,
    this.soundType = 'default',
    this.soundValue = '',
    this.soundLabel = '',
  });

  void setSound(String type, String value, String label) {
    soundType = type;
    soundValue = value;
    soundLabel = label;
  }

  Map<String, dynamic> toJson() => {
        'n': notify,
        'l': lead,
        's': silent,
        'm': silentMinutes,
        'st': soundType,
        'sv': soundValue,
        'sl': soundLabel,
      };

  factory PrayerPref.fromJson(Map<String, dynamic> j) => PrayerPref(
        notify: j['n'] ?? true,
        lead: j['l'] ?? 0,
        silent: j['s'] ?? false,
        silentMinutes: j['m'] ?? 20,
        soundType: j['st'] ?? 'default',
        soundValue: j['sv'] ?? '',
        soundLabel: j['sl'] ?? '',
      );
}

class AppSettings {
  static const keys = ['imsak', 'gunes', 'ogle', 'ikindi', 'aksam', 'yatsi'];

  final Map<String, PrayerPref> prayers;

  // Cuma
  bool fridayReminder;
  int fridayLead; // Cuma öğle vaktinden kaç dk önce hatırlat
  bool fridaySilent;
  int fridaySilentMinutes;

  // Oruç
  bool whiteDays;
  bool monThu;
  int sahurLead; // imsaktan kaç dk önce sahur uyarısı
  int eveningHour; // bir gün önce akşam hatırlatma saati

  // Ramazan (Hicri 9. ay)
  bool ramadanAlerts; // sahur + iftar uyarısı
  int iftarLead; // akşamdan kaç dk önce iftar uyarısı

  // Üst bildirim çubuğunda sabit vakit satırı (Android)
  bool statusNotif;

  AppSettings({
    Map<String, PrayerPref>? prayers,
    this.fridayReminder = true,
    this.fridayLead = 60,
    this.fridaySilent = true,
    this.fridaySilentMinutes = 60,
    this.whiteDays = true,
    this.monThu = true,
    this.sahurLead = 45,
    this.eveningHour = 21,
    this.ramadanAlerts = true,
    this.iftarLead = 10,
    this.statusNotif = true,
  }) : prayers = prayers ??
            {for (final k in keys) k: PrayerPref(notify: k != 'gunes')};

  PrayerPref pref(String key) => prayers[key]!;

  Map<String, dynamic> toJson() => {
        'prayers': {for (final e in prayers.entries) e.key: e.value.toJson()},
        'fr': fridayReminder,
        'fl': fridayLead,
        'fs': fridaySilent,
        'fm': fridaySilentMinutes,
        'wd': whiteDays,
        'mt': monThu,
        'sl': sahurLead,
        'eh': eveningHour,
        'ra': ramadanAlerts,
        'il': iftarLead,
        'sn': statusNotif,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) {
    final base = AppSettings();
    final p = (j['prayers'] as Map?)?.cast<String, dynamic>() ?? {};
    for (final k in keys) {
      if (p[k] != null) {
        base.prayers[k] = PrayerPref.fromJson((p[k] as Map).cast<String, dynamic>());
      }
    }
    base
      ..fridayReminder = j['fr'] ?? true
      ..fridayLead = j['fl'] ?? 60
      ..fridaySilent = j['fs'] ?? true
      ..fridaySilentMinutes = j['fm'] ?? 60
      ..whiteDays = j['wd'] ?? true
      ..monThu = j['mt'] ?? true
      ..sahurLead = j['sl'] ?? 45
      ..eveningHour = j['eh'] ?? 21
      ..ramadanAlerts = j['ra'] ?? true
      ..iftarLead = j['il'] ?? 10
      ..statusNotif = j['sn'] ?? true;
    return base;
  }

  static Future<AppSettings> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('settings_v2');
    if (raw == null) return AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return AppSettings();
    }
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('settings_v2', jsonEncode(toJson()));
  }
}
