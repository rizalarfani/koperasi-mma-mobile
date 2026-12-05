import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Kotak berlatar [fill] dengan border putus-putus (dipakai kotak upload
/// dan area tanda tangan).
class DashedBorderBox extends StatelessWidget {
  final Widget? child;
  final double? height;
  final Color fill;
  final Color border;
  final double radius;

  const DashedBorderBox({
    super.key,
    this.child,
    this.height,
    this.fill = AppColors.alertBackground,
    this.border = AppColors.uploadBorder,
    this.radius = 10,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(fill: fill, border: border, radius: radius),
      child: SizedBox(height: height, width: double.infinity, child: child),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color fill;
  final Color border;
  final double radius;

  _DashedBorderPainter({
    required this.fill,
    required this.border,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas.drawRRect(rrect, Paint()..color = fill);

    final paint = Paint()
      ..color = border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const dash = 5.0;
    const gap = 4.0;
    for (final metric in (Path()..addRRect(rrect.deflate(0.5))).computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.fill != fill || old.border != border || old.radius != radius;
}
