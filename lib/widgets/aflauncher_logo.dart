import 'package:flutter/material.dart';

/// AFLauncher neon-portal app identity, rendered without a bitmap dependency.
class AfLauncherLogo extends StatelessWidget {
  const AfLauncherLogo({super.key, this.size = 72});
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: const _AfLauncherLogoPainter(),
      );
}

class _AfLauncherLogoPainter extends CustomPainter {
  const _AfLauncherLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 108, size.height / 108);
    final rect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 108, 108),
      const Radius.circular(22),
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF321045), Color(0xFF12051B), Color(0xFF26093A)],
        ).createShader(const Rect.fromLTWH(0, 0, 108, 108)),
    );
    Path portal(double inset) => Path()
      ..moveTo(54, 7 + inset)
      ..lineTo(97 - inset, 32 + inset / 2)
      ..lineTo(97 - inset, 78 - inset / 2)
      ..lineTo(54, 101 - inset)
      ..lineTo(11 + inset, 78 - inset / 2)
      ..lineTo(11 + inset, 32 + inset / 2)
      ..close();
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF7822BC);
    canvas.drawPath(portal(0), glow);
    final edges = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeJoin = StrokeJoin.round
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFD86C), Color(0xFFFF8F28), Color(0xFFF542BE), Color(0xFF9A31E8)],
      ).createShader(const Rect.fromLTWH(0, 0, 108, 108));
    canvas.drawPath(portal(0), edges);
    canvas.drawPath(portal(17), edges..strokeWidth = 3);
    final roof = Path()
      ..moveTo(11, 32)
      ..lineTo(54, 7)
      ..lineTo(97, 32)
      ..moveTo(28, 41)
      ..lineTo(54, 24)
      ..lineTo(80, 41);
    canvas.drawPath(
      roof,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFFC15A),
    );
    final letters = Path()
      ..moveTo(31, 77)
      ..lineTo(49, 45)
      ..lineTo(67, 77)
      ..moveTo(61, 52)
      ..lineTo(79, 52)
      ..moveTo(61, 65)
      ..lineTo(75, 65);
    canvas.drawPath(
      letters,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE47C), Color(0xFFFFA134), Color(0xFFEA47BD)],
        ).createShader(const Rect.fromLTWH(20, 35, 70, 55)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
