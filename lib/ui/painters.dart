import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/balance.dart';
import 'style.dart' show paintCoin;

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
  final bool golden;
  final double time; // 반짝임 애니메이션용 (초)

  RockPainter({
    this.golden = false,
    this.time = 0,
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

    if (golden) {
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFFFD54F)
              .withValues(alpha: 0.45 + 0.25 * math.sin(time * 6))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
      );
    }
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
            golden
                ? const Color(0xFFFFF3B0)
                : Color.lerp(biome.rockLight, Colors.white, 0.15)!,
            golden ? const Color(0xFFD99A00) : biome.rockDark,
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

    if (golden) _paintSparkles(canvas, center, radius);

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
      old.biome != biome ||
      old.golden != golden ||
      (golden && old.time != time);

  void _paintSparkles(Canvas canvas, Offset c, double r) {
    final p = Paint()..color = Colors.white;
    for (var i = 0; i < 5; i++) {
      final phase = (time * 1.5 + i * 0.37) % 1.0;
      final a = i * 2.4 + time * 0.3;
      final pos = c + Offset(math.cos(a), math.sin(a)) * r * (0.3 + 0.5 * ((i * 0.29) % 1));
      final s = r * 0.08 * math.sin(phase * math.pi);
      final star = Path()
        ..moveTo(pos.dx, pos.dy - s)
        ..lineTo(pos.dx + s * 0.25, pos.dy - s * 0.25)
        ..lineTo(pos.dx + s, pos.dy)
        ..lineTo(pos.dx + s * 0.25, pos.dy + s * 0.25)
        ..lineTo(pos.dx, pos.dy + s)
        ..lineTo(pos.dx - s * 0.25, pos.dy + s * 0.25)
        ..lineTo(pos.dx - s, pos.dy)
        ..lineTo(pos.dx - s * 0.25, pos.dy - s * 0.25)
        ..close();
      canvas.drawPath(star, p);
    }
  }
}

/// 곡괭이. 손잡이 끝(좌하단)을 기준으로 회전시키기 좋게 그린다.
/// 캔버스 기준: 손잡이 끝이 (0.15w, 0.9h), 머리가 위쪽.
class PickaxePainter extends CustomPainter {
  final int tier;

  /// 스킨 색 (null 이면 진화 단계 색). 2개면 밝은색·어두운색, 3개 이상이면 무지개.
  final List<Color>? skin;
  PickaxePainter(this.tier, {this.skin});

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
          colors: skin != null && skin!.length > 2
              ? skin!
              : [
                  Color.lerp(skin?.first ?? t.head, Colors.white, 0.35)!,
                  skin?.first ?? t.head,
                  skin?.last ?? t.headDark,
                ],
          stops: skin != null && skin!.length > 2 ? null : const [0, 0.45, 1],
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
    if (tier >= 4 || skin != null) {
      final glow = Paint()
        ..color = (skin?.first ?? t.head).withValues(alpha: 0.8)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawCircle(Offset(w * 0.80, h * 0.12), w * 0.03, glow);
      canvas.drawCircle(Offset(w * 0.95, h * 0.58), w * 0.025, glow);
    }
  }

  @override
  bool shouldRepaint(PickaxePainter old) =>
      old.tier != tier || old.skin != skin;
}

/// 떠오르는 글씨 (데미지, 골드, 알림).
class FloatingText {
  final String text;
  Offset position;
  final Color color;
  final double size;
  double age = 0;
  final double life;

  /// 글씨 앞에 엽전을 그린다 (골드 획득)
  final bool coin;

  /// 살짝 기울기 (라디안)
  final double tilt;

  /// 위에 작게 붙는 글씨 (예: 치명타!)
  final String? caption;
  FloatingText(this.text, this.position, this.color, this.size,
      {this.life = 0.9, this.coin = false, this.tilt = 0, this.caption});
}

enum ParticleKind { shard, sparkle, ember }

class Particle {
  Offset position;
  Offset velocity;
  final Color color;
  final double size;
  double age = 0;
  final double life;
  final ParticleKind kind;
  double rotation;
  final double spin;

  /// 1 = 보통 중력, 음수면 떠오름 (불씨)
  final double gravity;
  Particle(this.position, this.velocity, this.color, this.size, this.life,
      {this.kind = ParticleKind.shard,
      this.rotation = 0,
      this.spin = 0,
      this.gravity = 1});
}

/// 탭한 자리의 만화풍 충격 별.
class Impact {
  final Offset position;
  final double size;
  final bool crit;
  final double angle;
  double age = 0;
  final double life;
  Impact(this.position, this.size, {this.crit = false, this.angle = 0, this.life = 0.16});
}

const _edge = Color(0xFF0A0705);

class EffectsPainter extends CustomPainter {
  final List<FloatingText> texts;
  final List<Particle> particles;
  final List<Impact> impacts;
  EffectsPainter(this.texts, this.particles, this.impacts, Listenable repaint)
      : super(repaint: repaint);

  static final _shard = Path()
    ..moveTo(0, -1)
    ..lineTo(0.95, 0.55)
    ..lineTo(-0.2, 0.9)
    ..lineTo(-0.85, 0.2)
    ..close();

  static Path _star(double r1, double r2, int n) {
    final p = Path();
    for (var i = 0; i < n * 2; i++) {
      final r = i.isEven ? r1 : r2;
      final a = -math.pi / 2 + i * math.pi / n;
      final o = Offset(math.cos(a) * r, math.sin(a) * r);
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    return p..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Paint()
      ..color = _edge
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;

    for (final p in particles) {
      final t = p.age / p.life;
      // 끝 30% 동안만 사라짐
      final a = t < 0.7 ? 1.0 : (1 - (t - 0.7) / 0.3).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(p.position.dx, p.position.dy);
      switch (p.kind) {
        case ParticleKind.shard:
          canvas.rotate(p.rotation);
          canvas.scale(p.size / 2);
          canvas.drawPath(_shard, Paint()..color = p.color.withValues(alpha: a));
          canvas.drawPath(
              _shard,
              outline
                ..strokeWidth = 3 / p.size
                ..color = _edge.withValues(alpha: a));
        case ParticleKind.sparkle:
          final s = p.size * (0.6 + 0.4 * math.sin(t * math.pi));
          canvas.rotate(p.rotation);
          canvas.drawPath(_star(s, s * 0.28, 4), Paint()..color = p.color.withValues(alpha: a));
          canvas.drawCircle(Offset.zero, s * 0.22, Paint()..color = Colors.white.withValues(alpha: a));
        case ParticleKind.ember:
          canvas.drawCircle(Offset.zero, p.size * 1.8,
              Paint()..color = p.color.withValues(alpha: a * 0.25));
          canvas.drawCircle(Offset.zero, p.size, Paint()..color = p.color.withValues(alpha: a));
          canvas.drawCircle(Offset.zero, p.size * 0.45,
              Paint()..color = const Color(0xFFFFF4C0).withValues(alpha: a));
      }
      canvas.restore();
    }

    for (final im in impacts) {
      final t = (im.age / im.life).clamp(0.0, 1.0);
      final scale = 0.55 + 0.6 * Curves.easeOut.transform(t);
      final a = 1 - t * t;
      canvas.save();
      canvas.translate(im.position.dx, im.position.dy);
      canvas.rotate(im.angle);
      canvas.scale(scale);
      final r = im.size;
      final star = _star(r, r * 0.45, im.crit ? 9 : 7);
      canvas.drawPath(
          star,
          Paint()
            ..color = (im.crit ? const Color(0xFFFFB238) : Colors.white)
                .withValues(alpha: a));
      canvas.drawPath(
          star,
          outline
            ..strokeWidth = 3
            ..color = _edge.withValues(alpha: a));
      if (im.crit) {
        canvas.drawPath(_star(r * 0.55, r * 0.25, 9),
            Paint()..color = Colors.white.withValues(alpha: a));
      }
      canvas.restore();
    }

    for (final t in texts) {
      final k = t.age / t.life;
      final a = k < 0.65 ? 1.0 : (1 - (k - 0.65) / 0.35).clamp(0.0, 1.0);
      // 튀어나오며 커졌다가 제자리
      final pop = t.age < 0.16
          ? Curves.easeOutBack.transform((t.age / 0.16).clamp(0.0, 1.0)) * 1.0
          : 1.0;
      final fs = t.size * (0.5 + 0.5 * pop);
      TextPainter tp(String s, double size, Color c, {bool stroke = false}) =>
          TextPainter(
            text: TextSpan(
              text: s,
              style: TextStyle(
                fontFamily: 'Jua',
                fontSize: size,
                height: 1,
                foreground: stroke
                    ? (Paint()
                      ..style = PaintingStyle.stroke
                      ..strokeWidth = size * 0.2
                      ..strokeJoin = StrokeJoin.round
                      ..color = _edge.withValues(alpha: a))
                    : null,
                color: stroke ? null : c.withValues(alpha: a),
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();

      final body = tp(t.text, fs, t.color);
      final bodyStroke = tp(t.text, fs, t.color, stroke: true);
      final coinR = t.coin ? fs * 0.42 : 0.0;
      final totalW = body.width + (t.coin ? coinR * 2 + fs * 0.15 : 0);

      canvas.save();
      canvas.translate(t.position.dx, t.position.dy);
      canvas.rotate(t.tilt);
      var x = -totalW / 2;
      final y = -body.height / 2;
      if (t.coin) {
        canvas.save();
        canvas.translate(0, fs * 0.06);
        paintCoin(canvas, Offset(x + coinR, 0), coinR);
        canvas.restore();
        x += coinR * 2 + fs * 0.15;
      }
      // 아래로 떨어지는 단단한 그림자
      canvas.save();
      canvas.translate(0, fs * 0.09);
      bodyStroke.paint(canvas, Offset(x, y));
      canvas.restore();
      bodyStroke.paint(canvas, Offset(x, y));
      body.paint(canvas, Offset(x, y));
      if (t.caption != null) {
        final cs = fs * 0.5;
        final cap = tp(t.caption!, cs, const Color(0xFFFFF1C2));
        final capS = tp(t.caption!, cs, Colors.white, stroke: true);
        final o = Offset(-cap.width / 2, y - cap.height * 0.95);
        capS.paint(canvas, o);
        cap.paint(canvas, o);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(EffectsPainter old) => true;
}

/// 보물 상자: 나무판 + 쇠띠 + 리벳, 뒤로 도는 빛줄기.
class ChestPainter extends CustomPainter {
  final double time;
  ChestPainter(this.time);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final c = Offset(w / 2, h * 0.55);

    // 빛줄기 (흐림 효과 없이 반투명 쐐기)
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(time * 0.8);
    final ray = Paint()..color = const Color(0xFFFFE082).withValues(alpha: 0.28);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      canvas.drawPath(
          Path()
            ..moveTo(0, 0)
            ..lineTo(math.cos(a - 0.14) * w * 0.85, math.sin(a - 0.14) * w * 0.85)
            ..lineTo(math.cos(a + 0.14) * w * 0.85, math.sin(a + 0.14) * w * 0.85)
            ..close(),
          ray);
    }
    canvas.restore();

    // 들썩들썩
    final wiggle = math.sin(time * 14) * 0.06 * (math.sin(time * 2) > 0.3 ? 1 : 0);
    canvas.save();
    canvas.translate(c.dx, h * 0.9);
    canvas.rotate(wiggle);
    canvas.translate(-c.dx, -h * 0.9);

    final ol = Paint()
      ..color = _edge
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeJoin = StrokeJoin.round;
    const wood = Color(0xFF9A5E2C);
    const woodDark = Color(0xFF6A3E1B);
    const iron = Color(0xFF55545C);
    const gold = Color(0xFFFFC94A);

    final body = Rect.fromLTWH(w * 0.1, h * 0.46, w * 0.8, h * 0.44);
    canvas.drawRect(body, Paint()..color = wood);
    // 판자 이음새
    final seam = Paint()
      ..color = woodDark
      ..strokeWidth = w * 0.025;
    canvas.drawLine(Offset(body.left, body.top + body.height * 0.5),
        Offset(body.right, body.top + body.height * 0.5), seam);

    final lid = Path()
      ..moveTo(w * 0.1, h * 0.47)
      ..lineTo(w * 0.1, h * 0.34)
      ..quadraticBezierTo(w * 0.5, h * 0.08, w * 0.9, h * 0.34)
      ..lineTo(w * 0.9, h * 0.47)
      ..close();
    canvas.drawPath(lid, Paint()..color = const Color(0xFFB0703A));
    canvas.drawLine(Offset(w * 0.2, h * 0.27), Offset(w * 0.42, h * 0.2),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.35)
          ..strokeWidth = w * 0.035
          ..strokeCap = StrokeCap.round);

    // 쇠띠
    for (final x in [0.2, 0.8]) {
      canvas.drawRect(Rect.fromLTWH(w * (x - 0.05), h * 0.2, w * 0.1, h * 0.7),
          Paint()..color = iron);
    }
    canvas.drawRect(Rect.fromLTWH(w * 0.1, h * 0.44, w * 0.8, h * 0.06),
        Paint()..color = iron);
    canvas.drawPath(lid, ol);
    canvas.drawRect(body, ol);
    // 자물쇠
    final lock = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.39, h * 0.42, w * 0.22, h * 0.2), Radius.circular(w * 0.03));
    canvas.drawRRect(lock, Paint()..color = gold);
    canvas.drawRRect(lock, ol..strokeWidth = w * 0.035);
    canvas.drawCircle(Offset(w * 0.5, h * 0.51), w * 0.03, Paint()..color = _edge);
    // 리벳
    for (final p in [
      Offset(w * 0.2, h * 0.8),
      Offset(w * 0.8, h * 0.8),
      Offset(w * 0.2, h * 0.28),
      Offset(w * 0.8, h * 0.28),
    ]) {
      canvas.drawCircle(p, w * 0.025, Paint()..color = const Color(0xFFB9BCC4));
    }
    canvas.restore();

    // 반짝
    final tw = (math.sin(time * 5) + 1) / 2;
    final sp = Path();
    final sc = Offset(w * 0.82, h * 0.18);
    final r = w * 0.09 * (0.5 + tw * 0.6);
    for (var i = 0; i < 8; i++) {
      final rr = i.isEven ? r : r * 0.28;
      final a = -math.pi / 2 + i * math.pi / 4;
      final o = sc + Offset(math.cos(a) * rr, math.sin(a) * rr);
      i == 0 ? sp.moveTo(o.dx, o.dy) : sp.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(sp..close(), Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(ChestPainter old) => old.time != time;
}
