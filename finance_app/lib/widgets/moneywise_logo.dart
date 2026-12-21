import 'package:flutter/material.dart';
import '../utils/theme.dart';

class MoneyWiseLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final bool showTagline;
  final bool showSlogan;
  final Color? textColor;

  const MoneyWiseLogo({
    super.key,
    this.size = 64,
    this.showText = true,
    this.showTagline = true,
    this.showSlogan = false,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Upward growth icon with gold gradient
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _GrowthChartPainter(),
          ),
        ),
        if (showText) ...[
          const SizedBox(height: 12),
          Text(
            'MoneyWise',
            style: TextStyle(
              fontSize: size * 0.42,
              fontWeight: FontWeight.w900,
              color: textColor ?? Colors.white,
              letterSpacing: -0.5,
            ),
          ),
        ],
        if (showTagline) ...[
          const SizedBox(height: 4),
          Text(
            'Plan  •  Track  •  Grow',
            style: TextStyle(
              fontSize: size * 0.18,
              fontWeight: FontWeight.w600,
              color: textColor?.withValues(alpha: 0.8) ?? Colors.white.withValues(alpha: 0.85),
              letterSpacing: 0.8,
            ),
          ),
        ],
        if (showSlogan) ...[
          const SizedBox(height: 14),
          Text(
            'A Smarter Way\nto Manage Your Money',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: size * 0.19,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w500,
              color: textColor?.withValues(alpha: 0.7) ?? Colors.white.withValues(alpha: 0.75),
              height: 1.35,
            ),
          ),
        ],
      ],
    );
  }
}

class _GrowthChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final goldPaint = Paint()
      ..shader = AppTheme.goldGradient.createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    // 3 Ascending Bar Charts
    final barWidth = w * 0.16;
    final cornerRadius = Radius.circular(barWidth * 0.35);

    // Bar 1 (left - low)
    final bar1Rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.14, h * 0.50, barWidth, h * 0.45),
      cornerRadius,
    );
    canvas.drawRRect(bar1Rect, goldPaint);

    // Bar 2 (middle - medium)
    final bar2Rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.42, h * 0.32, barWidth, h * 0.63),
      cornerRadius,
    );
    canvas.drawRRect(bar2Rect, goldPaint);

    // Bar 3 (right - high)
    final bar3Rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.70, h * 0.15, barWidth, h * 0.80),
      cornerRadius,
    );
    canvas.drawRRect(bar3Rect, goldPaint);

    // Upward Curving Arrow from bottom-left to top-right
    final arrowStroke = Paint()
      ..shader = AppTheme.goldGradient.createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.08
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final curvePath = Path();
    curvePath.moveTo(w * 0.08, h * 0.65);
    curvePath.quadraticBezierTo(w * 0.40, h * 0.55, w * 0.85, h * 0.08);
    canvas.drawPath(curvePath, arrowStroke);

    // Arrowhead at the top-right
    final arrowHead = Path();
    arrowHead.moveTo(w * 0.62, h * 0.06);
    arrowHead.lineTo(w * 0.88, h * 0.06);
    arrowHead.lineTo(w * 0.88, h * 0.32);

    final arrowHeadPaint = Paint()
      ..shader = AppTheme.goldGradient.createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.08
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(arrowHead, arrowHeadPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
