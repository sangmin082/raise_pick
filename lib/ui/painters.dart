import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/balance.dart';

/// 동굴 배경: 세로 그라데이션 + 벽면 돌 무늬.
class CaveBackgroundPainter extends CustomPainter {
  final Biome biome;
  final int seed;
  CaveBackgroundPainter(this.biome, this.seed);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [biome.bgTop, biome.bgBottom],
        ).createShader(rect),
    );
    final rng = math.Random(seed);
    final stone = Paint()..color = Colors.white.withValues(alpha: 0.04);
    for (var i = 0; i < 40; i++) {
      final c = Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height);
      canvas.drawOval(
          Rect.fromCenter(
              center: c,
              width: 20 + rng.nextDouble() * 60,
              height: 10 + rng.nextDouble() * 30),
          stone);
    }
    // 광맥 반짝임
    final sparkle = Paint()..color = biome.rockLight.withValues(alpha: 0.35);
    for (var i = 0; i < 18; i++) {
      final c = Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height);
      canvas.drawCircle(c, 1 + rng.nextDouble() * 2, sparkle);
    }
    // 바닥
    final ground = Path()
      ..moveTo(0, size.height * 0.86)
      ..quadraticBezierTo(size.width * 0.5, size.height * 0.80, size.width,
          size.height * 0.86)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(ground, Paint()..color = Colors.black.withValues(alpha: 0.35));
  }

  @override
  bool shouldRepaint(CaveBackgroundPainter old) =>
      old.biome != biome || old.seed != seed;
}

/// 바위. 층마다 모양이 다르고, 피해량에 따라 금이 간다.
class RockPainter extends CustomPainter {
  final Biome biome;
  final int seed;
  final double damageRatio; // 0 = 멀쩡, 1 = 부서지기 직전
  final bool boss;
  final double flash; // 맞았을 때 하얗게 번쩍임 0..1

  RockPainter({
    required this.biome,
    required this.seed,
    required this.damageRatio,
    required this.boss,
    required this.flash,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * 0.42;
    final rng = math.Random(seed);
    const n = 11;
    final points = <Offset>[];
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / n + rng.nextDouble() * 0.25;
      final r = radius * (0.78 + rng.nextDouble() * 0.22);
      points.add(center + Offset(math.cos(a) * r, math.sin(a) * r * 0.86));
    }
    final path = Path()..addPolygon(points, true);

    // 그림자
    canvas.drawOval(
      Rect.fromCenter(
          center: center + Offset(0, radius * 0.85),
          width: radius * 1.8,
          height: radius * 0.3),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );

    if (boss) {
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.redAccent.withValues(alpha: 0.6)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    }

    final bounds = path.getBounds();
    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.5),
          radius: 1.0,
          colors: [
            Color.lerp(biome.rockLight, Colors.white, 0.15)!,
            biome.rockDark,
          ],
        ).createShader(bounds),
    );

    // 면 분할 (각진 느낌)
    final facet = Paint()
      ..color = Colors.black.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var i = 0; i < n; i += 3) {
      canvas.drawLine(points[i], center + (points[i] - center) * 0.35, facet);
    }

    // 광석 박힘
    final ore = Paint()..color = Color.lerp(biome.rockLight, Colors.amber, 0.5)!;
    final oreShine = Paint()..color = Colors.white.withValues(alpha: 0.7);
    for (var i = 0; i < 6; i++) {
      final a = rng.nextDouble() * 2 * math.pi;
      final d = rng.nextDouble() * radius * 0.6;
      final c = center + Offset(math.cos(a) * d, math.sin(a) * d * 0.8);
      final s = 4 + rng.nextDouble() * 6;
      final gem = Path()
        ..moveTo(c.dx, c.dy - s)
        ..lineTo(c.dx + s, c.dy)
        ..lineTo(c.dx, c.dy + s)
        ..lineTo(c.dx - s, c.dy)
        ..close();
      canvas.drawPath(gem, ore);
      canvas.drawCircle(c + Offset(-s * 0.3, -s * 0.3), s * 0.25, oreShine);
    }

    // 균열
    final cracks = (damageRatio * 9).floor();
    final crackPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final crng = math.Random(seed * 7 + 1);
    for (var i = 0; i < cracks; i++) {
      var p = center +
          Offset((crng.nextDouble() - 0.5) * radius * 0.6,
              (crng.nextDouble() - 0.5) * radius * 0.6);
      final crack = Path()..moveTo(p.dx, p.dy);
      var angle = crng.nextDouble() * 2 * math.pi;
      for (var j = 0; j < 4; j++) {
        angle += (crng.nextDouble() - 0.5) * 1.2;
        p += Offset(math.cos(angle), math.sin(angle)) * radius * 0.16;
        crack.lineTo(p.dx, p.dy);
      }
      canvas.save();
      canvas.clipPath(path);
      canvas.drawPath(crack, crackPaint);
      canvas.restore();
    }

    // 테두리
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );

    if (boss) _paintBossFace(canvas, center, radius);

    if (flash > 0) {
      canvas.drawPath(
          path, Paint()..color = Colors.white.withValues(alpha: 0.35 * flash));
    }
  }

  void _paintBossFace(Canvas canvas, Offset c, double r) {
    final eye = Paint()..color = Colors.redAccent;
    final glow = Paint()
      ..color = Colors.red
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    for (final dx in [-0.28, 0.28]) {
      final p = c + Offset(dx * r, -0.12 * r);
      canvas.drawCircle(p, r * 0.09, glow);
      canvas.drawCircle(p, r * 0.07, eye);
    }
    final brow = Paint()
      ..color = Colors.black87
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c + Offset(-0.42 * r, -0.30 * r),
        c + Offset(-0.14 * r, -0.22 * r), brow);
    canvas.drawLine(c + Offset(0.42 * r, -0.30 * r),
        c + Offset(0.14 * r, -0.22 * r), brow);
    final mouth = Path()
      ..moveTo(c.dx - 0.25 * r, c.dy + 0.22 * r)
      ..quadraticBezierTo(c.dx, c.dy + 0.10 * r, c.dx + 0.25 * r, c.dy + 0.22 * r);
    canvas.drawPath(
        mouth,
        Paint()
          ..color = Colors.black87
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(RockPainter old) =>
      old.damageRatio != damageRatio ||
      old.seed != seed ||
      old.flash != flash ||
      old.boss != boss ||
      old.biome != biome;
}

/// 곡괭이. 손잡이 끝(좌하단)을 기준으로 회전시키기 좋게 그린다.
/// 캔버스 기준: 손잡이 끝이 (0.15w, 0.9h), 머리가 위쪽.
class PickaxePainter extends CustomPainter {
  final int tier;
  PickaxePainter(this.tier);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final t = Balance.tiers[tier.clamp(0, Balance.tiers.length - 1)];

    // 손잡이
    final handleStart = Offset(w * 0.18, h * 0.92);
    final handleEnd = Offset(w * 0.62, h * 0.30);
    canvas.drawLine(
      handleStart,
      handleEnd,
      Paint()
        ..color = const Color(0xFF3E2414)
        ..strokeWidth = w * 0.11
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      handleStart,
      handleEnd,
      Paint()
        ..color = const Color(0xFF8B5A2B)
        ..strokeWidth = w * 0.075
        ..strokeCap = StrokeCap.round,
    );
    // 손잡이 감은 천
    final grip = Paint()
      ..color = const Color(0xFFB71C1C)
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.butt;
    canvas.drawLine(Offset.lerp(handleStart, handleEnd, 0.02)!,
        Offset.lerp(handleStart, handleEnd, 0.22)!, grip);

    // 머리 (초승달 모양)
    final hc = Offset(w * 0.64, h * 0.28);
    final head = Path()
      ..moveTo(w * 0.08, h * 0.30)
      ..quadraticBezierTo(w * 0.45, h * 0.02, w * 0.80, h * 0.10)
      ..quadraticBezierTo(w * 0.98, h * 0.18, w * 0.96, h * 0.62)
      ..quadraticBezierTo(w * 0.84, h * 0.30, w * 0.62, h * 0.38)
      ..quadraticBezierTo(w * 0.40, h * 0.22, w * 0.08, h * 0.30)
      ..close();
    canvas.drawPath(
      head,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(t.head, Colors.white, 0.35)!, t.head, t.headDark],
          stops: const [0, 0.45, 1],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      head,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.025
        ..strokeJoin = StrokeJoin.round,
    );
    // 결합부
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(center: hc, width: w * 0.16, height: h * 0.14),
          Radius.circular(w * 0.03)),
      Paint()..color = const Color(0xFF5D4037),
    );
    // 고등급 반짝이
    if (tier >= 4) {
      final glow = Paint()
        ..color = t.head.withValues(alpha: 0.8)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawCircle(Offset(w * 0.80, h * 0.12), w * 0.03, glow);
      canvas.drawCircle(Offset(w * 0.95, h * 0.58), w * 0.025, glow);
    }
  }

  @override
  bool shouldRepaint(PickaxePainter old) => old.tier != tier;
}

/// 데미지 숫자와 파편 이펙트.
class FloatingText {
  final String text;
  Offset position;
  final Color color;
  final double size;
  double age = 0;
  final double life;
  FloatingText(this.text, this.position, this.color, this.size,
      {this.life = 0.9});
}

class Particle {
  Offset position;
  Offset velocity;
  final Color color;
  final double size;
  double age = 0;
  final double life;
  Particle(this.position, this.velocity, this.color, this.size, this.life);
}

class EffectsPainter extends CustomPainter {
  final List<FloatingText> texts;
  final List<Particle> particles;
  EffectsPainter(this.texts, this.particles, Listenable repaint)
      : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final a = (1 - p.age / p.life).clamp(0.0, 1.0);
      canvas.drawRect(
        Rect.fromCenter(center: p.position, width: p.size, height: p.size),
        Paint()..color = p.color.withValues(alpha: a),
      );
    }
    for (final t in texts) {
      final a = (1 - t.age / t.life).clamp(0.0, 1.0);
      final pop = t.age < 0.1 ? 0.7 + t.age * 3 : 1.0;
      final tp = TextPainter(
        text: TextSpan(
          text: t.text,
          style: TextStyle(
            fontFamily: 'Jua',
            fontSize: t.size * pop,
            color: t.color.withValues(alpha: a),
            shadows: [
              Shadow(
                  color: Colors.black.withValues(alpha: a),
                  offset: const Offset(2, 2),
                  blurRadius: 0),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, t.position - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(EffectsPainter old) => true;
}
