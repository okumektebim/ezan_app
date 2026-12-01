import '../l10n/ug.dart';

/// Diyanet'in aylık vakit verisindeki tek bir gün.
class PrayerDay {
  final DateTime date; // yerel gün (00:00)
  final int hijriDay;
  final int hijriMonth;
  final int hijriYear;
  final String hijriLong;
  final Map<String, DateTime> times; // imsak, gunes, ogle, ikindi, aksam, yatsi

  PrayerDay({
    required this.date,
    required this.hijriDay,
    required this.hijriMonth,
    required this.hijriYear,
    required this.hijriLong,
    required this.times,
  });

  static const prayerKeys = ['imsak', 'gunes', 'ogle', 'ikindi', 'aksam', 'yatsi'];
  static const prayerNames = Ug.prayerNames;

  /// Beyaz günler: her Hicri ayın 13, 14, 15. günleri.
  bool get isWhiteDay => hijriDay >= 13 && hijriDay <= 15;

  /// Pazartesi veya Perşembe.
  bool get isMonThu =>
      date.weekday == DateTime.monday || date.weekday == DateTime.thursday;

  bool get isFastingDay => isWhiteDay || isMonThu;

  String get fastingLabel {
    if (isWhiteDay && isMonThu) return Ug.whiteAndMonThu(date);
    if (isWhiteDay) return Ug.whiteDayFast;
    if (isMonThu) return Ug.monThuFast(date);
    return '';
  }

  /// Hicri tarih, Uygurca ay adıyla.
  String get hijriUg => Ug.hijri(hijriDay, hijriMonth, hijriYear);

  /// Aladhan takvim yanıtındaki tek bir gün.
  /// timings: "06:25 (+03)" gibi, sondaki saat dilimi eki atılır.
  /// date.gregorian.date "dd-MM-yyyy"; date.hijri: day, month.number, year.
  factory PrayerDay.fromAladhan(Map<String, dynamic> j) {
    final d = j['date'] as Map<String, dynamic>;
    final g = (d['gregorian']['date'] as String).split('-');
    final date = DateTime(int.parse(g[2]), int.parse(g[1]), int.parse(g[0]));

    final hijri = d['hijri'] as Map<String, dynamic>;
    final hd = int.parse('${hijri['day']}');
    final hm = int.parse('${hijri['month']['number']}');
    final hy = int.parse('${hijri['year']}');

    final t = j['timings'] as Map<String, dynamic>;
    DateTime at(String key) {
      final hhmm = ('${t[key]}').trim().split(' ').first;
      final p = hhmm.split(':');
      return DateTime(date.year, date.month, date.day, int.parse(p[0]), int.parse(p[1]));
    }

    return PrayerDay(
      date: date,
      hijriDay: hd,
      hijriMonth: hm,
      hijriYear: hy,
      hijriLong: '',
      times: {
        'imsak': at('Fajr'),
        'gunes': at('Sunrise'),
        'ogle': at('Dhuhr'),
        'ikindi': at('Asr'),
        'aksam': at('Maghrib'),
        'yatsi': at('Isha'),
      },
    );
  }
}
