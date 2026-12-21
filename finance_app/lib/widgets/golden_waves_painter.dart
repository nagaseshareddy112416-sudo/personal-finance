import 'package:flutter/material.dart';
import '../utils/theme.dart';

class GoldenWaveHeader extends StatelessWidget {
  final double height;
  final Widget? child;

  const GoldenWaveHeader({
    super.key,
    this.height = 140,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        children: [
          CustomPaint(
            size: Size(double.infinity, height),
            painter: _WaveHeaderPainter(),
          ),
          ?child,
        ],
      ),
    );
  }
}

class GoldenWaveBackground extends StatelessWidget {
  final Widget child;

  const GoldenWaveBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _FullWavePainter(),
          ),
        ),
        child,
      ],
    );
  }
}

class _WaveHeaderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Navy base wave
    final navyPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF0F172A), Color(0xFF0A1128)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    final navyPath = Path()
      ..lineTo(0, h * 0.75)
      ..cubicTo(w * 0.35, h * 1.05, w * 0.65, h * 0.55, w, h * 0.85)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(navyPath, navyPaint);

    // Golden curve ribbon 1
    final goldRibbon1 = Paint()
      ..shader = AppTheme.goldGradient.createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;

    final path1 = Path()
      ..moveTo(0, h * 0.72)
      ..cubicTo(w * 0.35, h * 1.02, w * 0.65, h * 0.52, w, h * 0.82);
    canvas.drawPath(path1, goldRibbon1);

    // Golden curve ribbon 2 (softer parallel accent)
    final goldRibbon2 = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x33F59E0B), Color(0xAAFBBF24), Color(0x22D97706)],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final path2 = Path()
      ..moveTo(0, h * 0.65)
      ..cubicTo(w * 0.38, h * 0.95, w * 0.68, h * 0.45, w, h * 0.75);
    canvas.drawPath(path2, goldRibbon2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FullWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Top Right Gold Wave
    final topGold = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x20F59E0B), Color(0x60FBBF24), Color(0x10D97706)],
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.35))
      ..style = PaintingStyle.fill;

    final topPath = Path()
      ..moveTo(w * 0.2, 0)
      ..cubicTo(w * 0.5, h * 0.15, w * 0.7, h * 0.05, w, h * 0.22)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(topPath, topGold);

    // Top golden accent line
    final topStroke = Paint()
      ..shader = AppTheme.goldGradient.createShader(Rect.fromLTWH(0, 0, w, h * 0.35))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    final topStrokePath = Path()
      ..moveTo(w * 0.18, 0)
      ..cubicTo(w * 0.5, h * 0.15, w * 0.7, h * 0.05, w, h * 0.22);
    canvas.drawPath(topStrokePath, topStroke);

    // Bottom Gold Wave
    final bottomGold = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x30D97706), Color(0x60F59E0B), Color(0x15FBBF24)],
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
      ).createShader(Rect.fromLTWH(0, h * 0.7, w, h * 0.3))
      ..style = PaintingStyle.fill;

    final bottomPath = Path()
      ..moveTo(0, h * 0.88)
      ..cubicTo(w * 0.3, h * 0.82, w * 0.6, h * 0.95, w, h * 0.84)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(bottomPath, bottomGold);

    // Bottom golden accent lines
    final bottomStroke = Paint()
      ..shader = AppTheme.goldGradient.createShader(Rect.fromLTWH(0, h * 0.7, w, h * 0.3))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final bottomStrokePath = Path()
      ..moveTo(0, h * 0.88)
      ..cubicTo(w * 0.3, h * 0.82, w * 0.6, h * 0.95, w, h * 0.84);
    canvas.drawPath(bottomStrokePath, bottomStroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
