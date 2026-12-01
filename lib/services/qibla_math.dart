import 'dart:math' as math;

/// Kabe'nin koordinatları ve büyük daire hesapları.
class QiblaMath {
  static const kaabaLat = 21.4225;
  static const kaabaLon = 39.8262;

  static double _rad(double d) => d * math.pi / 180;
  static double _deg(double r) => r * 180 / math.pi;

  /// Kuzeyden saat yönünde derece (0-360): konumdan Kabe'ye başlangıç yönü.
  static double bearing(double lat, double lon) {
    final p1 = _rad(lat), p2 = _rad(kaabaLat);
    final dl = _rad(kaabaLon - lon);
    final y = math.sin(dl) * math.cos(p2);
    final x = math.cos(p1) * math.sin(p2) - math.sin(p1) * math.cos(p2) * math.cos(dl);
    return (_deg(math.atan2(y, x)) + 360) % 360;
  }

  static double distanceKm(double lat, double lon) {
    const r = 6371.0;
    final p1 = _rad(lat), p2 = _rad(kaabaLat);
    final dp = p2 - p1, dl = _rad(kaabaLon - lon);
    final a = math.pow(math.sin(dp / 2), 2) +
        math.cos(p1) * math.cos(p2) * math.pow(math.sin(dl / 2), 2);
    return 2 * r * math.asin(math.sqrt(a.toDouble()));
  }

  /// Telefonun baktığı yön ile kıble arasındaki işaretli fark (-180..180).
  static double delta(double qibla, double heading) =>
      ((qibla - heading + 540) % 360) - 180;
}
