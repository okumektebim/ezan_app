import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/prayer_day.dart';

/// Seçilen konum: GPS koordinatı veya şehir + ülke adı.
class SavedLocation {
  final double? lat;
  final double? lon;
  final String? city;
  final String? country;
  final String name; // ekranda gösterilen ad

  const SavedLocation.gps(double this.lat, double this.lon, this.name)
      : city = null,
        country = null;
  const SavedLocation.city(String this.city, String this.country)
      : lat = null,
        lon = null,
        name = city;

  bool get isGps => lat != null;
  String get cacheKey => isGps
      ? 'g:${lat!.toStringAsFixed(2)},${lon!.toStringAsFixed(2)}'
      : 'c:${city!.toLowerCase()},${country!.toLowerCase()}';

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      'location_v1',
      jsonEncode({'lat': lat, 'lon': lon, 'city': city, 'country': country, 'name': name}),
    );
  }

  static Future<SavedLocation?> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('location_v1');
    if (raw == null) return null;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    if (j['lat'] != null) {
      return SavedLocation.gps(
          (j['lat'] as num).toDouble(), (j['lon'] as num).toDouble(), j['name'] ?? '');
    }
    if (j['city'] != null) return SavedLocation.city(j['city'], j['country'] ?? '');
    return null;
  }
}

/// Namaz vakitlerini Aladhan servisinden alır (anahtar/giriş gerekmez).
/// method=13: Diyanet İşleri Başkanlığı hesaplama yöntemi.
/// calendarMethod=DIYANET: Hicri tarih için Diyanet takvimi (beyaz günler için).
/// Not: Bu, Diyanet'in yayınladığı tabloyu değil, onun hesaplama yöntemini
/// kullanan bir servistir; Diyanet tablosundan 1-2 dk fark olabilir.
class PrayerApi {
  static const _host = 'api.aladhan.com';

  Uri _uri(SavedLocation loc, int year, int month) {
    final q = <String, String>{'method': '13', 'calendarMethod': 'DIYANET'};
    if (loc.isGps) {
      q['latitude'] = '${loc.lat}';
      q['longitude'] = '${loc.lon}';
      return Uri.https(_host, '/v1/calendar/$year/$month', q);
    }
    q['city'] = loc.city!;
    q['country'] = loc.country!;
    return Uri.https(_host, '/v1/calendarByCity/$year/$month', q);
  }

  Future<List<dynamic>> _fetchMonth(SavedLocation loc, int year, int month) async {
    final r = await http.get(_uri(loc, year, month)).timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) {
      throw Exception('Servis yanıtı: ${r.statusCode}');
    }
    final body = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    final data = body['data'];
    if (data is! List || data.isEmpty) throw Exception('Boş yanıt');
    return data;
  }

  /// Bu ay + gelecek ay (ay sonunda kesinti olmasın diye). Önbellek 7 gün.
  Future<List<PrayerDay>> months(SavedLocation loc, {bool force = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final key = 'cache_v2_${loc.cacheKey}_${now.year}-${now.month}';
    final raw = prefs.getString(key);
    final at = prefs.getInt('$key|t') ?? 0;
    final fresh = DateTime.now().millisecondsSinceEpoch - at <
        const Duration(days: 7).inMilliseconds;

    if (!force && raw != null && fresh) return _parse(raw);

    try {
      final next = DateTime(now.year, now.month + 1, 1);
      final cur = await _fetchMonth(loc, now.year, now.month);
      List<dynamic> nxt = [];
      try {
        nxt = await _fetchMonth(loc, next.year, next.month);
      } catch (_) {
        // gelecek ay alınamazsa bu ayla devam
      }
      final encoded = jsonEncode([...cur, ...nxt]);
      await prefs.setString(key, encoded);
      await prefs.setInt('$key|t', DateTime.now().millisecondsSinceEpoch);
      return _parse(encoded);
    } catch (_) {
      if (raw != null) return _parse(raw); // çevrimdışı: eski veriyi kullan
      rethrow;
    }
  }

  List<PrayerDay> _parse(String raw) => (jsonDecode(raw) as List)
      .map((e) => PrayerDay.fromAladhan(e as Map<String, dynamic>))
      .toList();
}
