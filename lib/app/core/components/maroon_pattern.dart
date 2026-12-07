import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Latar marun bergradasi dengan ornamen ringan (header Home, header tab
/// Simpanan, kartu total di "Rincian Simpanan"). Posisi ornamen ditentukan
/// pemakai lewat [MaroonPatternPainter].
class MaroonPattern extends StatelessWidget {
  const MaroonPattern({super.key, required this.painter, this.child});

  final MaroonPatternPainter painter;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryLight,
            AppColors.primary,
            AppColors.primaryDark,
          ],
          stops: [0, 0.55, 1],
        ),
      ),
      child: CustomPaint(painter: painter, child: child),
    );
  }
}

/// Ornamen: pita miring bergaris tipis di kanan, pesawat kertas putih,
/// segitiga krem, tiga garis pendek "///", dan satu titik.
///
/// Posisi ornamen kecil memakai [Offset] dengan aturan: nilai positif diukur
/// dari tepi kiri/atas, nilai negatif dari tepi kanan/bawah. Jadi
/// `Offset(-100, -86)` berarti 100px dari kanan dan 86px dari bawah.
class MaroonPatternPainter extends CustomPainter {
  const MaroonPatternPainter({
    required this.plane,
    required this.triangle,
    required this.dashes,
    required this.dot,
    this.planeSize = 11,
    this.triangleSize = 5,
    this.bandTop = 0.52,
    this.bandBottom = 0.80,
  });

  /// Pusat pesawat kertas.
  final Offset plane;

  /// Pusat segitiga krem.
  final Offset triangle;

  /// Pangkal bawah garis "///" yang pertama.
  final Offset dashes;

  /// Pusat titik putih.
  final Offset dot;

  final double planeSize;
  final double triangleSize;

  /// Tepi kiri pita miring di atas dan di bawah, sebagai porsi lebar.
  final double bandTop;
  final double bandBottom;

  Offset _at(Offset o, Size s) => Offset(
    o.dx < 0 ? s.width + o.dx : o.dx,
    o.dy < 0 ? s.height + o.dy : o.dy,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Pita miring di kanan: sedikit lebih terang, diisi garis diagonal tipis.
    final band = Path()
      ..moveTo(w * bandTop, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h)
      ..lineTo(w * bandBottom, h)
      ..close();
    canvas.drawPath(band, Paint()..color = const Color(0x0DFFFFFF));
    canvas
      ..save()
      ..clipPath(band);
    final hatch = Paint()
      ..color = const Color(0x14FFFFFF)
      ..strokeWidth = 1;
    for (var x = w * bandTop - h; x < w; x += 10) {
      canvas.drawLine(Offset(x, h), Offset(x + h, 0), hatch);
    }
    canvas.restore();

    _paperPlane(canvas, _at(plane, size), planeSize);
    _triangle(canvas, _at(triangle, size), triangleSize);

    final dash = Paint()
      ..color = AppColors.accentKrem
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final d = _at(dashes, size);
    for (var i = 0; i < 3; i++) {
      final x = d.dx + i * 6.0;
      canvas.drawLine(Offset(x, d.dy), Offset(x + 7, d.dy - 12), dash);
    }

    canvas.drawCircle(
      _at(dot, size),
      3,
      Paint()..color = const Color(0xB3FFFFFF),
    );
  }

  /// Bentuk anak panah bertakik (pesawat kertas), ujung mengarah kanan atas.
  void _paperPlane(Canvas canvas, Offset c, double s) {
    final path = Path()
      ..moveTo(s, 0)
      ..lineTo(-s, -s * 0.7)
      ..lineTo(-s * 0.4, 0)
      ..lineTo(-s, s * 0.7)
      ..close();
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(-0.5)
      ..drawPath(path, Paint()..color = const Color(0xE6FFFFFF))
      ..restore();
  }

  void _triangle(Canvas canvas, Offset c, double r) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r, c.dy + r * 0.8)
      ..lineTo(c.dx - r, c.dy + r * 0.8)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.accentKrem);
  }

  @override
  bool shouldRepaint(covariant MaroonPatternPainter old) =>
      old.plane != plane ||
      old.triangle != triangle ||
      old.dashes != dashes ||
      old.dot != dot ||
      old.planeSize != planeSize ||
      old.triangleSize != triangleSize ||
      old.bandTop != bandTop ||
      old.bandBottom != bandBottom;
}
