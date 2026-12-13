import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'style.dart';

/// 게임 전용 손그림 아이콘 (24x24 격자에 그림, 진한 외곽선 + 위쪽 하이라이트).
///
/// id 목록
/// - 스킬: storm, midas, rally
/// - 광부: miner0 ~ miner7
/// - 유물: hammer, lamp, tooth, clover, eye, fist, hourglass, map, pillow, ember, runestone, gear
/// - 룬 스킬: rune_tap, rune_dps, rune_gold, rune_offline, rune_start, rune_boss
/// - 기타: flame, lock, trophy, unknown, coins, moon, boots, shield
class ArtIcon extends StatelessWidget {
  final String id;
  final double size;

  /// true 면 흑백 실루엣 (잠김, 미발견)
  final bool dim;
  const ArtIcon(this.id, {super.key, this.size = 28, this.dim = false});

  @override
  Widget build(BuildContext context) {
    // 부모가 더 큰 크기를 강요해도 지정한 크기로 가운데에 그린다
    final icon = Center(
      widthFactor: 1,
      heightFactor: 1,
      child: SizedBox.square(
          dimension: size, child: CustomPaint(painter: _ArtPainter(id))),
    );
    if (!dim) return icon;
    return Opacity(
      opacity: 0.45,
      child: ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          0.25, 0.25, 0.25, 0, 0, //
          0.22, 0.22, 0.22, 0, 0, //
          0.2, 0.2, 0.2, 0, 0, //
          0, 0, 0, 1, 0,
        ]),
        child: icon,
      ),
    );
  }
}

/// 광부 순서대로의 아이콘 id.
String minerIconId(int index) => 'miner$index';

// 자주 쓰는 색
const _gold = Color(0xFFFFC94A);
const _goldDark = Color(0xFFB8741A);
const _wood = Color(0xFF9A6A3E);
const _woodDark = Color(0xFF5E3D22);
const _steel = Color(0xFFB9BCC4);
const _steelDark = Color(0xFF6D707A);
const _skin = Color(0xFFF0C08A);
const _red = Color(0xFFD9503F);
const _green = Color(0xFF7DB548);
const _blue = Color(0xFF6FC3E8);
const _purple = Color(0xFFB68CFF);
const _paper = Color(0xFFEBDDBF);

class _ArtPainter extends CustomPainter {
  final String id;
  _ArtPainter(this.id);

  late Canvas _c;
  final _ol = Paint()
    ..color = Pal.edge
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.7
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  void _shape(Path p, Color fill) {
    _c.drawPath(p, Paint()..color = fill);
    _c.drawPath(p, _ol);
  }

  void _circle(double x, double y, double r, Color fill) =>
      _shape(Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r)), fill);

  void _rect(double l, double t, double r, double b, Color fill, [double rad = 1]) =>
      _shape(Path()..addRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(rad))), fill);

  /// 외곽선 있는 굵은 선 (손잡이, 막대).
  void _bar(double x1, double y1, double x2, double y2, double w, Color col) {
    final a = Offset(x1, y1), b = Offset(x2, y2);
    _c.drawLine(a, b, Paint()
      ..color = Pal.edge
      ..strokeWidth = w + 3.4
      ..strokeCap = StrokeCap.round);
    _c.drawLine(a, b, Paint()
      ..color = col
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round);
  }

  void _shine(double x1, double y1, double x2, double y2, [double w = 1.3]) =>
      _c.drawLine(Offset(x1, y1), Offset(x2, y2), Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round);

  void _ink(Path p, [double w = 1.4, Color col = Pal.edge]) => _c.drawPath(
      p,
      Paint()
        ..color = col
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round);

  Path _poly(List<double> xy) {
    final p = Path()..moveTo(xy[0], xy[1]);
    for (var i = 2; i < xy.length; i += 2) {
      p.lineTo(xy[i], xy[i + 1]);
    }
    return p..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    _c = canvas;
    canvas.scale(size.width / 24);
    switch (id) {
      // ---------------------------------------------------------- 스킬
      case 'storm':
        for (var i = 0; i < 3; i++) {
          final r = 9.5 - i * 3;
          final p = Path()
            ..addArc(Rect.fromCircle(center: const Offset(12, 12), radius: r),
                -math.pi * 0.9 + i * 1.3, math.pi * 1.35);
          _c.drawPath(p, Paint()
            ..color = Pal.edge
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.6
            ..strokeCap = StrokeCap.round);
          _c.drawPath(p, Paint()
            ..color = i == 1 ? Colors.white : const Color(0xFFCFEFFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round);
        }
        _circle(12, 12, 1.8, _steel);
      case 'midas' || 'coins' || 'rune_gold':
        for (var i = 0; i < 3; i++) {
          final y = 18.5 - i * 4.2;
          _shape(
              Path()..addOval(Rect.fromCenter(center: Offset(11, y), width: 15, height: 6)),
              _goldDark);
          _shape(
              Path()..addOval(Rect.fromCenter(center: Offset(11, y - 1.3), width: 15, height: 6)),
              _gold);
        }
        _shine(6.5, 9.4, 9, 8.6);
        if (id == 'midas') {
          // 반짝
          final s = _poly([19, 2, 20.2, 5, 23, 6, 20.2, 7, 19, 10, 17.8, 7, 15, 6, 17.8, 5]);
          _shape(s, Colors.white);
        }
      case 'rally':
        // 확성기
        _shape(_poly([4, 9, 9, 9, 19, 3.5, 19, 20.5, 9, 15, 4, 15]), _red);
        _rect(2.5, 8.5, 6.5, 15.5, _steelDark, 1);
        _bar(8, 15.5, 9.5, 21, 1.6, _woodDark);
        _shine(10, 9, 17.5, 5.2);
        for (final a in [-0.5, 0.0, 0.5]) {
          _c.drawLine(Offset(20.5 + math.cos(a) * 1, 12 + math.sin(a) * 3),
              Offset(23 + math.cos(a) * 0.5, 12 + math.sin(a) * 7),
              Paint()
                ..color = Pal.lamp
                ..strokeWidth = 1.6
                ..strokeCap = StrokeCap.round);
        }

      // ---------------------------------------------------------- 광부
      case 'miner0': // 견습: 천 모자 쓴 얼굴
        _circle(12, 13.5, 7, _skin);
        _shape(
            Path()
              ..moveTo(4.5, 11.5)
              ..quadraticBezierTo(5, 4, 12, 4)
              ..quadraticBezierTo(19, 4, 19.5, 11.5)
              ..close(),
            const Color(0xFF6C8FB3));
        _circle(9.3, 14, 0.9, Pal.edge);
        _circle(14.7, 14, 0.9, Pal.edge);
        _ink(Path()
          ..moveTo(10, 17.3)
          ..quadraticBezierTo(12, 18.6, 14, 17.3));
      case 'miner1' || 'rune_dps': // 숙련: 헬멧 + 램프 + 수염
        _circle(12, 14, 7, _skin);
        _shape(
            Path()
              ..moveTo(10, 17)
              ..quadraticBezierTo(12, 23.5, 14, 17)
              ..quadraticBezierTo(18.5, 16.5, 18.5, 14.5)
              ..quadraticBezierTo(16, 22.5, 12, 22.5)
              ..quadraticBezierTo(8, 22.5, 5.5, 14.5)
              ..quadraticBezierTo(5.5, 16.5, 10, 17)
              ..close(),
            const Color(0xFF8A5B32));
        _shape(
            Path()
              ..moveTo(4, 12)
              ..quadraticBezierTo(4, 3, 12, 3)
              ..quadraticBezierTo(20, 3, 20, 12)
              ..close(),
            Pal.lamp);
        _rect(3, 11, 21, 13, Pal.lampDeep, 0.5);
        _circle(12, 7.5, 2.2, const Color(0xFFFFF4C0));
        _circle(9.5, 14.8, 0.8, Pal.edge);
        _circle(14.5, 14.8, 0.8, Pal.edge);
      case 'miner2': // 광산 수레
        _shape(_poly([2.5, 8, 21.5, 8, 19, 17, 5, 17]), _steelDark);
        _rect(2, 7, 22, 9, _steel, 0.5);
        _circle(5, 6, 2.6, _gold);
        _circle(10.5, 5.2, 3, const Color(0xFF8E8A86));
        _circle(16.5, 6, 2.6, _blue);
        _circle(7.5, 19, 2.6, Pal.edge);
        _circle(16.5, 19, 2.6, Pal.edge);
        _circle(7.5, 19, 1, _steel);
        _circle(16.5, 19, 1, _steel);
      case 'miner3': // 굴착 드릴
        _shape(_poly([4, 7, 13, 7, 22.5, 12, 13, 17, 4, 17]), _steel);
        _ink(Path()
          ..moveTo(13, 7)
          ..lineTo(15, 17)
          ..moveTo(16.5, 8.8)
          ..lineTo(18, 15.2));
        _rect(1.5, 9, 5.5, 15, _red, 1);
        _shine(5.5, 8.6, 12.5, 8.6);
      case 'miner4': // 다이너마이트
        for (var i = 0; i < 3; i++) {
          _rect(5 + i * 4.6, 8, 9 + i * 4.6, 21.5, _red, 1.5);
          _shine(6 + i * 4.6, 9.5, 6 + i * 4.6, 13);
        }
        _rect(4, 13, 20, 15.5, const Color(0xFF3E3A36), 0.5);
        _ink(Path()
          ..moveTo(12, 8)
          ..quadraticBezierTo(12, 4, 16, 3.5), 1.5, _woodDark);
        _shape(_poly([17, 1.2, 18, 3, 20, 3.4, 18.4, 4.6, 18.6, 6.6, 17, 5.4, 15.4, 6.6, 15.6, 4.6, 14, 3.4, 16, 3]),
            Pal.lamp);
      case 'miner5': // 거대 굴착기 (삽)
        _bar(4, 20, 12, 8, 2.6, Pal.lamp);
        _bar(12, 8, 18, 12, 2.2, Pal.lamp);
        _shape(_poly([15.5, 11, 22, 11, 21, 18, 15, 16]), _steelDark);
        for (var i = 0; i < 3; i++) {
          _shape(_poly([16 + i * 2, 16.2, 17.6 + i * 2, 16.6, 16.9 + i * 2, 18.6]), _steel);
        }
        _rect(1.5, 18.5, 9, 22, const Color(0xFF3E3A36), 1);
      case 'miner6': // 지저 골렘
        _shape(_poly([5, 6, 19, 6, 20.5, 12, 18, 21, 6, 21, 3.5, 12]), const Color(0xFF8E8A86));
        _shape(_poly([5, 6, 19, 6, 17.5, 3, 6.5, 3]), const Color(0xFF6F6A66));
        _rect(7, 10.5, 10.5, 13, const Color(0xFF7CF2D2), 0.5);
        _rect(13.5, 10.5, 17, 13, const Color(0xFF7CF2D2), 0.5);
        _ink(Path()
          ..moveTo(8, 17)
          ..lineTo(16, 17)
          ..moveTo(4.5, 9)
          ..lineTo(7, 8));
        _circle(17.6, 18.5, 1.2, _green);
      case 'miner7': // 드워프 왕국 (산 속 성문)
        _shape(_poly([1, 22, 8, 6, 12, 10, 16, 3, 23, 22]), const Color(0xFF6F6A66));
        _shape(_poly([14.5, 6.4, 16, 3, 17.6, 6.6, 16, 6]), Colors.white);
        _shape(
            Path()
              ..moveTo(8, 22)
              ..lineTo(8, 15.5)
              ..quadraticBezierTo(12, 10.5, 16, 15.5)
              ..lineTo(16, 22)
              ..close(),
            _wood);
        _ink(Path()
          ..moveTo(12, 13)
          ..lineTo(12, 22));
        _circle(10.7, 18, 0.7, _gold);
        _circle(13.3, 18, 0.7, _gold);

      // ---------------------------------------------------------- 유물
      case 'hammer':
        _bar(6, 21, 13.5, 11, 2.4, _wood);
        canvas.save();
        canvas.translate(15, 8);
        canvas.rotate(-math.pi / 4.6);
        _rect(-8.5, -4, 8.5, 4, _steelDark, 1.4);
        _rect(-3, -4.8, 3, 4.8, _gold, 1);
        _shine(-7.5, -2.6, -3.8, -2.6);
        canvas.restore();
      case 'lamp':
        _bar(12, 2, 12, 5, 1.4, _steelDark);
        _rect(7, 4.5, 17, 7, _steelDark, 1);
        _shape(_poly([7.5, 7, 16.5, 7, 17.5, 18, 6.5, 18]), const Color(0xFFFFE39A));
        _circle(12, 13, 2.6, Colors.white);
        _ink(Path()
          ..moveTo(9.5, 7)
          ..lineTo(9, 18)
          ..moveTo(14.5, 7)
          ..lineTo(15, 18));
        _rect(5.5, 18, 18.5, 21, _steelDark, 1);
      case 'tooth':
        _shape(
            Path()
              ..moveTo(5, 6)
              ..quadraticBezierTo(5, 2.5, 9, 3)
              ..quadraticBezierTo(12, 4.5, 15, 3)
              ..quadraticBezierTo(19, 2.5, 19, 6)
              ..quadraticBezierTo(19, 11, 17, 14)
              ..lineTo(16, 21)
              ..quadraticBezierTo(14.5, 21.5, 14, 19)
              ..lineTo(12.5, 14)
              ..lineTo(11.5, 14)
              ..lineTo(10, 19)
              ..quadraticBezierTo(9.5, 21.5, 8, 21)
              ..lineTo(7, 14)
              ..quadraticBezierTo(5, 11, 5, 6)
              ..close(),
            _gold);
        _shine(7, 5.5, 9.5, 5);
      case 'clover':
        for (final a in [0.0, math.pi / 2, math.pi, math.pi * 1.5]) {
          final cx = 12 + math.cos(a - math.pi / 4) * 4.3;
          final cy = 10.5 + math.sin(a - math.pi / 4) * 4.3;
          _circle(cx, cy, 3.6, _green);
        }
        _circle(12, 10.5, 1.4, const Color(0xFFB6E07E));
        _ink(Path()
          ..moveTo(12, 12)
          ..quadraticBezierTo(13, 18, 10, 22), 2.2, _green);
        _ink(Path()
          ..moveTo(12, 12)
          ..quadraticBezierTo(13, 18, 10, 22), 0.8);
      case 'eye':
        _shape(
            Path()
              ..moveTo(1.5, 12)
              ..quadraticBezierTo(12, 2, 22.5, 12)
              ..quadraticBezierTo(12, 22, 1.5, 12)
              ..close(),
            Colors.white);
        _circle(12, 12, 4.5, _blue);
        _circle(12, 12, 2, Pal.edge);
        _circle(10.8, 10.6, 0.9, Colors.white);
      case 'fist' || 'rune_tap':
        _rect(5, 8, 19, 18, _skin, 3.5);
        for (var i = 0; i < 4; i++) {
          _ink(Path()
            ..moveTo(8.2 + i * 2.9, 8)
            ..lineTo(8.2 + i * 2.9, 11.5));
        }
        _rect(4, 10.5, 9, 14.5, _skin, 2);
        _rect(7.5, 17.5, 16.5, 22, id == 'fist' ? _red : _purple, 1);
        _shine(9, 9.4, 16, 9.4);
      case 'hourglass' || 'rune_boss':
        _rect(5, 2, 19, 4.5, _wood, 1);
        _rect(5, 19.5, 19, 22, _wood, 1);
        _shape(_poly([6.5, 4.5, 17.5, 4.5, 13, 12, 17.5, 19.5, 6.5, 19.5, 11, 12]),
            const Color(0xFFDDEFF5));
        _shape(_poly([9, 8, 15, 8, 12, 11.5]), const Color(0xFFE8C07A));
        _shape(_poly([12, 15, 16.2, 19.4, 7.8, 19.4]), const Color(0xFFE8C07A));
        if (id == 'rune_boss') _circle(19, 19, 3, _red);
      case 'map':
        _shape(_poly([3, 5, 9, 3, 15, 5, 21, 3, 21, 19, 15, 21, 9, 19, 3, 21]), _paper);
        _ink(Path()
          ..moveTo(9, 3)
          ..lineTo(9, 19)
          ..moveTo(15, 5)
          ..lineTo(15, 21), 1);
        final dash = Paint()
          ..color = _woodDark
          ..strokeWidth = 1.2
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 4; i++) {
          canvas.drawLine(Offset(5 + i * 2.6, 16 - i * 1.6),
              Offset(6.2 + i * 2.6, 15.3 - i * 1.6), dash);
        }
        final x = Paint()
          ..color = _red
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(const Offset(15.5, 7), const Offset(18.5, 10), x);
        canvas.drawLine(const Offset(18.5, 7), const Offset(15.5, 10), x);
      case 'pillow' || 'rune_offline' || 'moon':
        if (id == 'pillow') {
          _shape(
              Path()
                ..moveTo(4, 21)
                ..quadraticBezierTo(5, 9, 19, 3)
                ..quadraticBezierTo(18, 15, 4, 21)
                ..close(),
              Colors.white);
          _ink(Path()
            ..moveTo(4, 21)
            ..quadraticBezierTo(11, 13, 17, 5.5), 1.2);
          for (var i = 0; i < 4; i++) {
            _ink(Path()
              ..moveTo(8 + i * 2.4, 16 - i * 2.4)
              ..lineTo(9 + i * 2.6, 18 - i * 2.6), 0.9, const Color(0xFF9C9AB0));
          }
        } else {
          _shape(
              Path.combine(
                PathOperation.difference,
                Path()..addOval(Rect.fromCircle(center: const Offset(13, 12.5), radius: 9)),
                Path()..addOval(Rect.fromCircle(center: const Offset(17.5, 8.5), radius: 7.5)),
              ),
              const Color(0xFFFFE9A8));
          for (final p in [const Offset(19, 17), const Offset(21, 12.5), const Offset(16, 20.5)]) {
            _circle(p.dx, p.dy, 1.1, Colors.white);
          }
        }
      case 'ember' || 'flame':
        _shape(
            Path()
              ..moveTo(12, 1.5)
              ..quadraticBezierTo(15, 6, 18.5, 9)
              ..quadraticBezierTo(22, 14, 18, 19.5)
              ..quadraticBezierTo(12, 24, 6, 19.5)
              ..quadraticBezierTo(2, 14, 6.5, 9)
              ..quadraticBezierTo(7, 12, 9, 12.5)
              ..quadraticBezierTo(8, 6, 12, 1.5)
              ..close(),
            const Color(0xFFE85A24));
        _shape(
            Path()
              ..moveTo(12, 10)
              ..quadraticBezierTo(16.5, 14, 15, 18)
              ..quadraticBezierTo(12, 21, 9, 18)
              ..quadraticBezierTo(8, 14, 12, 10)
              ..close(),
            Pal.lamp);
        _circle(12, 17, 1.5, const Color(0xFFFFF4C0));
      case 'runestone':
        _shape(_poly([12, 1.5, 20, 7, 18, 20, 12, 22.5, 6, 20, 4, 7]), const Color(0xFF5B3E8C));
        _shape(_poly([12, 1.5, 20, 7, 12, 9, 4, 7]), const Color(0xFF7A58B5));
        final g = Paint()
          ..color = _purple
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round;
        canvas.drawPath(
            Path()
              ..moveTo(12, 10.5)
              ..lineTo(12, 19)
              ..moveTo(12, 13)
              ..lineTo(15, 11)
              ..moveTo(12, 15.5)
              ..lineTo(9, 13.5),
            g);
      case 'gear':
        final teeth = Path();
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          teeth.addRect(Rect.fromCenter(
              center: Offset(12 + math.cos(a) * 8.6, 12 + math.sin(a) * 8.6),
              width: 4.4,
              height: 4.4));
        }
        _shape(teeth, _steelDark);
        _circle(12, 12, 7.6, _steel);
        _circle(12, 12, 3, Pal.edge);
        _shine(7.4, 9, 9.5, 6.6);
      case 'rune_start' || 'boots':
        _shape(_poly([3, 5, 11, 12, 3, 19]), Pal.lamp);
        _shape(_poly([11, 5, 19, 12, 11, 19]), Pal.lamp);
        _rect(19, 5, 21.5, 19, Pal.lamp, 0.5);
      case 'lock':
        _ink(Path()
          ..addArc(const Rect.fromLTWH(7, 3.5, 10, 11), math.pi, math.pi)
          ..moveTo(7, 9)
          ..lineTo(7, 11)
          ..moveTo(17, 9)
          ..lineTo(17, 11), 4.6);
        _ink(Path()
          ..addArc(const Rect.fromLTWH(7, 3.5, 10, 11), math.pi, math.pi)
          ..moveTo(7, 9)
          ..lineTo(7, 11)
          ..moveTo(17, 9)
          ..lineTo(17, 11), 2, _steel);
        _rect(4.5, 10.5, 19.5, 21.5, _gold, 2);
        _circle(12, 15, 1.6, Pal.edge);
        _bar(12, 15.5, 12, 18.3, 0.6, Pal.edge);
      case 'trophy':
        _shape(
            Path()
              ..moveTo(6, 3)
              ..lineTo(18, 3)
              ..quadraticBezierTo(18, 13, 12, 14)
              ..quadraticBezierTo(6, 13, 6, 3)
              ..close(),
            _gold);
        _ink(Path()
          ..moveTo(6.2, 5)
          ..quadraticBezierTo(1.5, 5.5, 3.5, 9)
          ..quadraticBezierTo(5, 10.5, 7, 10)
          ..moveTo(17.8, 5)
          ..quadraticBezierTo(22.5, 5.5, 20.5, 9)
          ..quadraticBezierTo(19, 10.5, 17, 10), 1.8);
        _rect(10.5, 14, 13.5, 18, _goldDark, 0.3);
        _rect(7, 18, 17, 21.5, _wood, 1);
        _shine(8.5, 5, 9, 9);
      case 'shield':
        _shape(
            Path()
              ..moveTo(12, 2)
              ..lineTo(20, 5)
              ..quadraticBezierTo(20, 16, 12, 22)
              ..quadraticBezierTo(4, 16, 4, 5)
              ..close(),
            _steel);
      default: // unknown: 물음표 돌
        _shape(_poly([12, 2, 20.5, 7, 19, 19, 12, 22, 5, 19, 3.5, 7]), Pal.stone);
        final q = Paint()
          ..color = Pal.textDim
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round;
        canvas.drawPath(
            Path()
              ..moveTo(9.3, 9.5)
              ..quadraticBezierTo(9.5, 6.5, 12, 6.5)
              ..quadraticBezierTo(15, 6.5, 14.8, 9.5)
              ..quadraticBezierTo(14.5, 11.5, 12, 12.5)
              ..lineTo(12, 14),
            q);
        canvas.drawCircle(const Offset(12, 17.3), 1.3, Paint()..color = Pal.textDim);
    }
  }

  @override
  bool shouldRepaint(covariant _ArtPainter old) => old.id != id;
}

/// 도구(아이콘 시트 렌더링)용.
void paintArtIcon(Canvas canvas, String id, double size) =>
    _ArtPainter(id).paint(canvas, Size.square(size));

const artIconIds = [
  'storm', 'midas', 'rally', //
  'miner0', 'miner1', 'miner2', 'miner3', 'miner4', 'miner5', 'miner6', 'miner7',
  'hammer', 'lamp', 'tooth', 'clover', 'eye', 'fist', 'hourglass', 'map',
  'pillow', 'ember', 'runestone', 'gear', //
  'rune_tap', 'rune_dps', 'rune_gold', 'rune_offline', 'rune_start', 'rune_boss',
  'flame', 'lock', 'trophy', 'unknown',
];
