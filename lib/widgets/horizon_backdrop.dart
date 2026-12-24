import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:flutter/material.dart';

enum HorizonMood { sunset, calm }

class HorizonBackdrop extends StatelessWidget {
  final HorizonMood mood;
  final bool showOrb;

  const HorizonBackdrop({super.key, required this.mood, this.showOrb = true});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _NaturalHorizonPainter(mood: mood, showOrb: showOrb),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _NaturalHorizonPainter extends CustomPainter {
  final HorizonMood mood;
  final bool showOrb;

  const _NaturalHorizonPainter({required this.mood, required this.showOrb});

  double _hash(int i, double seed) {
    final double v = math.sin(i * 12.9898 + seed * 78.233) * 43758.5453;
    return v - v.floorToDouble();
  }

  double _smoothNoise(double x, double seed) {
    final int i = x.floor();
    final double f = x - i;
    final double u = f * f * (3.0 - 2.0 * f);
    final double a = _hash(i, seed);
    final double b = _hash(i + 1, seed);
    return a + (b - a) * u;
  }

  double _fbm(double x, double seed, int octaves) {
    double value = 0.0;
    double amp = 0.5;
    double freq = 1.0;
    double norm = 0.0;
    for (int i = 0; i < octaves; i++) {
      value += amp * _smoothNoise(x * freq, seed + i * 17.3);
      norm += amp;
      amp *= 0.48;
      freq *= 2.08;
    }
    return value / norm;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final Rect rect = Offset.zero & size;
    final bool isSunset = mood == HorizonMood.sunset;

    final LinearGradient sky = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: isSunset
          ? const <Color>[
              Color(0xFFB3C0C8),
              Color(0xFFD6CEC2),
              Color(0xFFE6C8AE),
              Color(0xFFD8A07D),
            ]
          : const <Color>[
              Color(0xFFA7BCBC),
              Color(0xFFC8D5D2),
              Color(0xFFDFDFD3),
              Color(0xFFE9E2D4),
            ],
      stops: const <double>[0.0, 0.28, 0.52, 0.72],
    );
    canvas.drawRect(rect, Paint()..shader = sky.createShader(rect));

    if (showOrb) {
      final Offset lightOrigin = Offset(size.width * 0.74, size.height * 0.28);
      final double glowRadius = math.max(size.width, size.height) * 0.62;
      final RadialGradient glow = RadialGradient(
        colors: isSunset
            ? const <Color>[
                Color(0x99FFF4E0),
                Color(0x47F2C79A),
                Color(0x1AE0986B),
                Color(0x00D8A07D),
              ]
            : const <Color>[
                Color(0x88FCFBF5),
                Color(0x36E8ECE4),
                Color(0x00CFD9D4),
              ],
        stops: isSunset
            ? const <double>[0.0, 0.24, 0.52, 1.0]
            : const <double>[0.0, 0.35, 1.0],
      );
      canvas.drawRect(
        rect,
        Paint()
          ..shader = glow.createShader(
            Rect.fromCircle(center: lightOrigin, radius: glowRadius),
          ),
      );
    }

    _drawClouds(canvas, size, isSunset);

    _drawRidge(
      canvas: canvas,
      size: size,
      baseY: size.height * 0.42,
      amplitude: size.height * 0.14,
      scale: 2.3,
      seed: 3.1,
      octaves: 5,
      bias: -0.25,
      topColor: isSunset
          ? const Color(0xFFA89896).withValues(alpha: 0.72)
          : const Color(0xFF9EB3B4).withValues(alpha: 0.72),
      bottomColor: isSunset
          ? const Color(0xFF8C7476).withValues(alpha: 0.90)
          : const Color(0xFF809699).withValues(alpha: 0.88),
      crestHighlight: isSunset
          ? const Color(0x28FFF2DE)
          : const Color(0x24FFFFFF),
    );

    _drawMistBand(
      canvas: canvas,
      size: size,
      centerY: size.height * 0.49,
      thickness: size.height * 0.19,
      color: isSunset ? const Color(0xFFE7CEB6) : const Color(0xFFE2E6DD),
      opacity: 0.48,
    );

    _drawRidge(
      canvas: canvas,
      size: size,
      baseY: size.height * 0.53,
      amplitude: size.height * 0.16,
      scale: 2.8,
      seed: 11.7,
      octaves: 5,
      bias: 0.2,
      topColor: isSunset
          ? const Color(0xFF86696A).withValues(alpha: 0.92)
          : const Color(0xFF6B8489).withValues(alpha: 0.92),
      bottomColor: isSunset ? const Color(0xFF5A4E55) : const Color(0xFF4D656C),
      crestHighlight: isSunset
          ? const Color(0x24F7CFA8)
          : const Color(0x1EEEF5F2),
    );

    _drawMistBand(
      canvas: canvas,
      size: size,
      centerY: size.height * 0.63,
      thickness: size.height * 0.20,
      color: isSunset ? const Color(0xFFD5B7A3) : const Color(0xFFCEDAD6),
      opacity: 0.34,
    );

    _drawRidge(
      canvas: canvas,
      size: size,
      baseY: size.height * 0.66,
      amplitude: size.height * 0.15,
      scale: 3.4,
      seed: 23.4,
      octaves: 5,
      bias: -0.18,
      topColor: isSunset ? const Color(0xFF4C515A) : const Color(0xFF405860),
      bottomColor: const Color(0xFF2B3E47),
      crestHighlight: isSunset
          ? const Color(0x1EE8BEA0)
          : const Color(0x1AFFFFFF),
    );

    _drawMistBand(
      canvas: canvas,
      size: size,
      centerY: size.height * 0.77,
      thickness: size.height * 0.18,
      color: isSunset ? const Color(0xFF7D8588) : const Color(0xFF8DA2A4),
      opacity: 0.20,
    );

    _drawRidge(
      canvas: canvas,
      size: size,
      baseY: size.height * 0.80,
      amplitude: size.height * 0.12,
      scale: 4.1,
      seed: 41.9,
      octaves: 6,
      bias: 0.14,
      topColor: const Color(0xFF263840),
      bottomColor: const Color(0xFF1A282F),
      crestHighlight: const Color(0x14DDE6E4),
    );

    _drawRidge(
      canvas: canvas,
      size: size,
      baseY: size.height * 0.91,
      amplitude: size.height * 0.08,
      scale: 4.8,
      seed: 67.2,
      octaves: 5,
      bias: -0.1,
      topColor: const Color(0xFF1C2A30),
      bottomColor: const Color(0xFF131E23),
      crestHighlight: const Color(0x10FFFFFF),
    );

    final LinearGradient bottomVeil = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: <Color>[Color(0x00131E23), Color(0x40131E23)],
    );
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.72, size.width, size.height * 0.28),
      Paint()
        ..shader = bottomVeil.createShader(
          Rect.fromLTWH(0, size.height * 0.72, size.width, size.height * 0.28),
        ),
    );

    _drawGrain(canvas, size);
  }

  void _drawClouds(Canvas canvas, Size size, bool isSunset) {
    final Paint cloudPaint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26)
      ..color = (isSunset ? const Color(0xFFFFEFE0) : const Color(0xFFF6F9F6))
          .withValues(alpha: isSunset ? 0.28 : 0.30);

    final List<Rect> wisps = <Rect>[
      Rect.fromCenter(
        center: Offset(size.width * 0.22, size.height * 0.14),
        width: size.width * 0.56,
        height: size.height * 0.055,
      ),
      Rect.fromCenter(
        center: Offset(size.width * 0.68, size.height * 0.20),
        width: size.width * 0.52,
        height: size.height * 0.048,
      ),
      Rect.fromCenter(
        center: Offset(size.width * 0.38, size.height * 0.28),
        width: size.width * 0.68,
        height: size.height * 0.042,
      ),
    ];

    for (final Rect r in wisps) {
      canvas.drawOval(r, cloudPaint);
    }
  }

  void _drawRidge({
    required Canvas canvas,
    required Size size,
    required double baseY,
    required double amplitude,
    required double scale,
    required double seed,
    required int octaves,
    required double bias,
    required Color topColor,
    required Color bottomColor,
    required Color crestHighlight,
  }) {
    final int segments = (size.width / 5).round().clamp(110, 260);
    final Path ridge = Path();
    final Path crest = Path();

    double minY = size.height;

    for (int i = 0; i <= segments; i++) {
      final double t = i / segments;
      final double x = t * size.width;
      final double macro =
          math.sin(t * math.pi * 1.45 + seed * 0.3) * 0.32 +
          math.cos(t * math.pi * 2.6 + seed) * 0.16 +
          (t - 0.5) * bias;
      final double detail = _fbm(t * scale, seed, octaves) - 0.5;
      final double y = baseY + (macro + detail * 1.35) * amplitude;
      if (y < minY) minY = y;

      if (i == 0) {
        ridge.moveTo(0, y);
        crest.moveTo(0, y);
      } else {
        ridge.lineTo(x, y);
        crest.lineTo(x, y);
      }
    }

    ridge
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final Rect shadeRect = Rect.fromLTRB(0, minY, size.width, size.height);
    final LinearGradient fill = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: <Color>[topColor, bottomColor],
      stops: const <double>[0.0, 0.55],
    );
    canvas.drawPath(ridge, Paint()..shader = fill.createShader(shadeRect));

    canvas.drawPath(
      crest,
      Paint()
        ..color = crestHighlight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  void _drawMistBand({
    required Canvas canvas,
    required Size size,
    required double centerY,
    required double thickness,
    required Color color,
    required double opacity,
  }) {
    final Rect band = Rect.fromCenter(
      center: Offset(size.width / 2, centerY),
      width: size.width,
      height: thickness,
    );
    final LinearGradient grad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: <Color>[
        color.withValues(alpha: 0.0),
        color.withValues(alpha: opacity),
        color.withValues(alpha: 0.0),
      ],
      stops: const <double>[0.0, 0.5, 1.0],
    );
    canvas.drawRect(band, Paint()..shader = grad.createShader(band));
  }

  void _drawGrain(Canvas canvas, Size size) {
    final int count = ((size.width * size.height) / 1400).round().clamp(
      400,
      1400,
    );
    final List<Offset> light = <Offset>[];
    final List<Offset> dark = <Offset>[];

    for (int i = 0; i < count; i++) {
      final double x = _hash(i * 3 + 1, 91.2) * size.width;
      final double y = _hash(i * 3 + 2, 137.4) * size.height;
      final Offset pt = Offset(x, y);
      if (_hash(i, 53.7) > 0.5) {
        light.add(pt);
      } else {
        dark.add(pt);
      }
    }

    canvas.drawPoints(
      PointMode.points,
      light,
      Paint()
        ..color = const Color(0x09FFFFFF)
        ..strokeWidth = 1.2,
    );
    canvas.drawPoints(
      PointMode.points,
      dark,
      Paint()
        ..color = const Color(0x09000000)
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _NaturalHorizonPainter oldDelegate) {
    return oldDelegate.mood != mood || oldDelegate.showOrb != showOrb;
  }
}
