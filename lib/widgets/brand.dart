import 'package:flutter/material.dart';

/// Marka renkleri: Id Kah tipi sarı tuğla (koyu sarı) + turkuaz/yeşil çini.
class Brand {
  static const teal = Color(0xFF0E6B63);
  static const tealDark = Color(0xFF094A45);
  static const ochre = Color(0xFFC28A2C);
  static const sand = Color(0xFFF7F1E4);
  static const ink = Color(0xFF2B2118);
}

/// Pointed (ogival) arch path inside a unit box, used by the logo and skyline.
Path _arch(double l, double r, double bottom, double apex, double shoulder) {
  final cx = (l + r) / 2;
  return Path()
    ..moveTo(l, bottom)
    ..lineTo(l, shoulder)
    ..quadraticBezierTo(l, (shoulder + apex) / 2 - 0.02, cx, apex)
    ..quadraticBezierTo(r, (shoulder + apex) / 2 - 0.02, r, shoulder)
    ..lineTo(r, bottom)
    ..close();
}

Path _crescent(Offset c, double r) {
  final outer = Path()..addOval(Rect.fromCircle(center: c, radius: r));
  final cut = Path()
    ..addOval(Rect.fromCircle(center: c.translate(r * 0.45, -r * 0.1), radius: r * 0.82));
  return Path.combine(PathOperation.difference, outer, cut);
}

/// Uygulama logosu: kapı kemeri + iki minare + hilal.
class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'مۇئەززىن',
        child: CustomPaint(size: Size.square(size), painter: _LogoPainter()),
      );
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, s, s), Radius.circular(s * 0.22)),
      Paint()..color = Brand.teal,
    );
    canvas.save();
    canvas.scale(s);
    final gold = Paint()..color = Brand.ochre;
    final dark = Paint()..color = Brand.tealDark;

    // minareler
    for (final cx in [0.17, 0.83]) {
      canvas.drawRect(Rect.fromLTRB(cx - 0.03, 0.40, cx + 0.03, 0.80), gold);
      canvas.drawRect(Rect.fromLTRB(cx - 0.05, 0.36, cx + 0.05, 0.40), gold);
      canvas.drawCircle(Offset(cx, 0.32), 0.04, gold);
    }
    // ana kapı kemeri
    canvas.drawPath(_arch(0.27, 0.73, 0.80, 0.20, 0.50), gold);
    canvas.drawPath(_arch(0.38, 0.62, 0.80, 0.38, 0.58), dark);
    // hilal
    canvas.drawPath(_crescent(const Offset(0.5, 0.13), 0.065), gold);
    // zemin çizgisi
    canvas.drawRect(const Rect.fromLTRB(0.10, 0.80, 0.90, 0.83), gold);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Sekiz köşeli yıldız (çini/geometrik motif) tekrarı olan ince süsleme bandı.
class OrnamentBand extends StatelessWidget {
  final double height;
  final Color color;
  const OrnamentBand({super.key, this.height = 20, this.color = Brand.ochre});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(
          size: Size(double.infinity, height),
          painter: _BandPainter(color),
        ),
      );
}

class _BandPainter extends CustomPainter {
  final Color color;
  _BandPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final h = size.height;
    canvas.drawLine(Offset(0, 1), Offset(size.width, 1), p);
    canvas.drawLine(Offset(0, h - 1), Offset(size.width, h - 1), p);
    final step = h * 1.1;
    final r = h * 0.36;
    for (double x = step / 2; x < size.width; x += step) {
      final c = Offset(x, h / 2);
      // iki döndürülmüş kare = 8 köşeli yıldız
      for (final a in [0.0, 0.7853981634]) {
        final path = Path();
        for (var i = 0; i < 4; i++) {
          final ang = a + i * 1.5707963268;
          final pt = c + Offset.fromDirection(ang, r * 1.4);
          i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
        }
        path.close();
        canvas.drawPath(path, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BandPainter old) => old.color != color;
}

/// Her ekranın üst çubuğu: logo + başlık + süsleme bandı.
class BrandAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget> actions;
  const BrandAppBar({super.key, required this.title, this.actions = const []});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 20);

  @override
  Widget build(BuildContext context) => AppBar(
        backgroundColor: Brand.sand,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 16,
        title: Row(children: [
          const AppLogo(size: 34),
          const SizedBox(width: 10),
          Flexible(
            child: Text(title,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700, color: Brand.ink)),
          ),
        ]),
        actions: actions,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(20),
          child: OrnamentBand(height: 20),
        ),
      );
}

/// Üst görsel. `assets/images/header.jpg` varsa onu (örn. Id Kah Camii
/// fotoğrafı; telif hakkı size ait olmalı) gösterir, yoksa çizilmiş siluet.
class HeaderPhoto extends StatelessWidget {
  final double height;
  const HeaderPhoto({super.key, this.height = 150});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Stack(fit: StackFit.expand, children: [
            Image.asset(
              'assets/images/header.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  CustomPaint(painter: _SkylinePainter()),
            ),
            Container(color: Brand.tealDark.withOpacity(0.28)),
          ]),
        ),
      );
}

class _SkylinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Brand.sand);
    final w = size.width, h = size.height;
    canvas.save();
    canvas.scale(w, h);
    final gold = Paint()..color = Brand.ochre;
    final teal = Paint()..color = Brand.teal;
    final dark = Paint()..color = Brand.tealDark;

    canvas.drawRect(const Rect.fromLTRB(0, 0.80, 1, 1), teal);
    canvas.drawRect(const Rect.fromLTRB(0.05, 0.68, 0.95, 0.80), gold);
    // minareler
    for (final cx in [0.16, 0.84]) {
      canvas.drawRect(Rect.fromLTRB(cx - 0.02, 0.22, cx + 0.02, 0.80), gold);
      canvas.drawRect(Rect.fromLTRB(cx - 0.03, 0.18, cx + 0.03, 0.22), dark);
      canvas.drawOval(Rect.fromCenter(center: Offset(cx, 0.12), width: 0.03, height: 0.10), gold);
    }
    // kapı kemeri
    canvas.drawPath(_arch(0.36, 0.64, 0.80, 0.12, 0.50), gold);
    canvas.drawPath(_arch(0.43, 0.57, 0.80, 0.32, 0.58), dark);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
