import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/horizon_theme.dart';

class UrgencyDial extends StatelessWidget {
  final int done;
  final int total;
  final bool hasUrgent;
  final double size;

  const UrgencyDial({
    super.key,
    required this.done,
    required this.total,
    required this.hasUrgent,
    this.size = 76,
  });

  @override
  Widget build(BuildContext context) {
    final double ratio = total == 0 ? 1.0 : (done / total).clamp(0.0, 1.0);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DialPainter(ratio: ratio, hasUrgent: hasUrgent),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$done/$total',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: HorizonColors.inkDark,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                hasUrgent ? 'ACTIVE' : 'CLEAR',
                style: TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: hasUrgent
                      ? HorizonColors.terracotta
                      : HorizonColors.slateSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  final double ratio;
  final bool hasUrgent;

  const _DialPainter({required this.ratio, required this.hasUrgent});

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = size.shortestSide / 2 - 4;

    canvas.drawCircle(
      center,
      radius + 2,
      Paint()..color = HorizonColors.creamLight.withValues(alpha: 0.44),
    );

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final Paint tickPaint = Paint()
      ..color = HorizonColors.slate.withValues(alpha: 0.25)
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 12; i++) {
      final double angle = -math.pi / 2 + (i * math.pi / 6);
      final Offset p1 =
          center +
          Offset(
            math.cos(angle) * (radius - 5.5),
            math.sin(angle) * (radius - 5.5),
          );
      final Offset p2 =
          center +
          Offset(
            math.cos(angle) * (radius - 2),
            math.sin(angle) * (radius - 2),
          );
      canvas.drawLine(p1, p2, tickPaint);
    }

    final Color accent = hasUrgent
        ? HorizonColors.terracotta
        : HorizonColors.slate;
    final double sweep = math.max(0.06, ratio * math.pi * 2);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    final double tipAngle = -math.pi / 2 + sweep;
    final Offset tip =
        center +
        Offset(math.cos(tipAngle) * radius, math.sin(tipAngle) * radius);
    canvas.drawCircle(tip, 3.6, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(covariant _DialPainter oldDelegate) {
    return oldDelegate.ratio != ratio || oldDelegate.hasUrgent != hasUrgent;
  }
}
