import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 광산 캠프 컨셉의 UI 키트.
///
/// 원칙
/// - 기본 머티리얼 모양(둥근 알약, 흐린 그림자, 칩)을 쓰지 않는다.
/// - 모든 면은 진한 테두리 + 아래로 떨어지는 단단한 그림자(블러 없음)로 "만져지는" 느낌.
/// - 색은 램프 불빛(호박색) 하나를 강조색으로, 나머지는 나무·쇠·돌의 따뜻한 무채색.
/// - 숫자와 제목은 외곽선이 있는 게임 글씨.
class Pal {
  static const coal = Color(0xFF15100C);
  static const soot = Color(0xFF211812);
  static const slab = Color(0xFF2F241B);
  static const slabHi = Color(0xFF45372A);
  static const edge = Color(0xFF0A0705);
  static const timber = Color(0xFF6B4528);
  static const timberDark = Color(0xFF3F2817);
  static const timberLight = Color(0xFF8C5E37);
  static const iron = Color(0xFF4B4A50);
  static const ironDark = Color(0xFF2A292E);
  static const ironLight = Color(0xFF6E6C74);
  static const lamp = Color(0xFFFFB238);
  static const lampDeep = Color(0xFFB86A10);
  static const parchment = Color(0xFFEBDDBF);
  static const ink = Color(0xFF2A1D12);
  static const moss = Color(0xFF93B85A);
  static const mossDeep = Color(0xFF4A6527);
  static const ruby = Color(0xFFD0453A);
  static const rune = Color(0xFFB68CFF);
  static const stone = Color(0xFF51463C);
  static const text = Color(0xFFF3E7D3);
  static const textDim = Color(0xFFB09C82);
}

ThemeData buildGameTheme() {
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(4)),
    side: BorderSide(color: Pal.edge, width: 2),
  );
  final scheme = const ColorScheme.dark(
    primary: Pal.lamp,
    onPrimary: Pal.ink,
    secondary: Pal.moss,
    onSecondary: Pal.ink,
    surface: Pal.soot,
    onSurface: Pal.text,
    onSurfaceVariant: Pal.textDim,
    surfaceContainerHighest: Pal.slab,
    outline: Pal.textDim,
    outlineVariant: Pal.stone,
    error: Pal.ruby,
  );
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: 'Jua',
    scaffoldBackgroundColor: Pal.coal,
    splashFactory: NoSplash.splashFactory,
    cardTheme: const CardThemeData(
        color: Pal.slab, elevation: 0, shape: shape, margin: EdgeInsets.zero),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Pal.lamp,
        foregroundColor: Pal.ink,
        disabledBackgroundColor: Pal.stone,
        disabledForegroundColor: Pal.textDim,
        shape: shape,
        elevation: 0,
        textStyle: const TextStyle(fontFamily: 'Jua', fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Pal.lamp,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(4))),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Pal.text,
        side: const BorderSide(color: Pal.textDim, width: 2),
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(4))),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Pal.soot,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(6)),
        side: BorderSide(color: Pal.timber, width: 3),
      ),
      titleTextStyle:
          TextStyle(fontFamily: 'Jua', fontSize: 22, color: Pal.lamp),
      contentTextStyle:
          TextStyle(fontFamily: 'Jua', fontSize: 15, color: Pal.text),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Pal.parchment,
      contentTextStyle: TextStyle(fontFamily: 'Jua', color: Pal.ink, fontSize: 14),
      behavior: SnackBarBehavior.floating,
      shape: shape,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: Pal.lamp,
      linearTrackColor: Pal.edge,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Pal.ink : Pal.textDim),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Pal.lamp : Pal.edge),
      trackOutlineColor: const WidgetStatePropertyAll(Pal.edge),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: Pal.textDim,
      textColor: Pal.text,
      subtitleTextStyle:
          TextStyle(fontFamily: 'Jua', color: Pal.textDim, fontSize: 12),
    ),
    dividerTheme: const DividerThemeData(color: Pal.edge, thickness: 2),
    tooltipTheme: const TooltipThemeData(
      decoration: BoxDecoration(
        color: Pal.parchment,
        border: Border.fromBorderSide(BorderSide(color: Pal.edge, width: 2)),
      ),
      textStyle: TextStyle(fontFamily: 'Jua', color: Pal.ink, fontSize: 13),
    ),
  );
}

// ------------------------------------------------------------------ 글씨

/// 외곽선이 있는 게임 글씨.
class OutlineText extends StatelessWidget {
  final String text;
  final double size;
  final Color color;
  final Color stroke;
  final double strokeWidth;
  final TextAlign? align;
  const OutlineText(this.text,
      {super.key,
      this.size = 16,
      this.color = Pal.text,
      this.stroke = Pal.edge,
      this.strokeWidth = 3,
      this.align});

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(fontFamily: 'Jua', fontSize: size, height: 1.1);
    return Stack(
      children: [
        Text(text,
            textAlign: align,
            maxLines: 1,
            style: base.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = strokeWidth
                ..strokeJoin = StrokeJoin.round
                ..color = stroke,
            )),
        Text(text,
            textAlign: align,
            maxLines: 1,
            style: base.copyWith(color: color)),
      ],
    );
  }
}

// ------------------------------------------------------------------ 면

/// 돌판: 진한 테두리 + 아래로 3px 떨어지는 단단한 그림자 + 위쪽 하이라이트.
class Slab extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color color;
  final Color? highlight;
  const Slab({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(10),
    this.margin = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    this.color = Pal.slab,
    this.highlight,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: margin,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Pal.edge, width: 2),
            boxShadow: const [
              BoxShadow(color: Pal.edge, offset: Offset(0, 3), blurRadius: 0)
            ],
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                  top: BorderSide(
                      color: highlight ?? Color.lerp(color, Colors.white, 0.12)!,
                      width: 2)),
            ),
            child: Padding(padding: padding, child: child),
          ),
        ),
      );
}

/// 아이콘을 끼우는 움푹한 홈.
class Socket extends StatelessWidget {
  final Widget child;
  final double size;
  final Color? tint;
  const Socket({super.key, required this.child, this.size = 44, this.tint});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Color.lerp(Pal.edge, tint ?? Pal.edge, 0.18),
          borderRadius: BorderRadius.circular(3),
          border: const Border(
            top: BorderSide(color: Pal.edge, width: 3),
            left: BorderSide(color: Pal.edge, width: 2),
            right: BorderSide(color: Pal.slabHi, width: 1),
            bottom: BorderSide(color: Pal.slabHi, width: 1),
          ),
        ),
        alignment: Alignment.center,
        child: child,
      );
}

// ------------------------------------------------------------------ 버튼

/// 누르면 아래로 꺼지는 두툼한 버튼. 아래쪽 4px 가 "입술".
class ChunkyButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final Color color;
  final double height;
  final EdgeInsetsGeometry padding;
  const ChunkyButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.color = Pal.lamp,
    this.height = 44,
    this.padding = const EdgeInsets.symmetric(horizontal: 8),
  });

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final face = enabled ? widget.color : Pal.stone;
    final lip = Color.lerp(face, Pal.edge, 0.45)!;
    const lipH = 4.0;
    final sink = _down ? lipH - 1 : 0.0;
    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapCancel: () => setState(() => _down = false),
      onTapUp: enabled
          ? (_) {
              setState(() => _down = false);
              widget.onPressed!();
            }
          : null,
      child: SizedBox(
        height: widget.height + lipH,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: widget.height,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: lip,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: Pal.edge, width: 2),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: sink,
              height: widget.height,
              child: Container(
                padding: widget.padding,
                decoration: BoxDecoration(
                  color: face,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: Pal.edge, width: 2),
                ),
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  border: Border(
                    top: BorderSide(
                        color: Colors.white.withValues(alpha: enabled ? 0.35 : 0.08),
                        width: 2),
                  ),
                ),
                alignment: Alignment.center,
                child: DefaultTextStyle(
                  style: TextStyle(
                      fontFamily: 'Jua',
                      fontSize: 15,
                      color: enabled ? Pal.ink : Pal.textDim),
                  child: IconTheme(
                    data: IconThemeData(
                        color: enabled ? Pal.ink : Pal.textDim, size: 16),
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 3~4개 중 하나 고르는 나무 토글 (구매 x1 / x10 / MAX 등).
class PlankToggle<T> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onChanged;
  const PlankToggle(
      {super.key,
      required this.values,
      required this.selected,
      required this.label,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      decoration: BoxDecoration(
        color: Pal.edge,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Pal.edge, width: 2),
      ),
      child: Row(
        children: [
          for (final v in values)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(v),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    color: v == selected ? Pal.lamp : Pal.timberDark,
                    borderRadius: BorderRadius.circular(2),
                    border: Border(
                      top: BorderSide(
                          color: v == selected
                              ? const Color(0xFFFFD58A)
                              : Pal.timber,
                          width: 2),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(label(v),
                      style: TextStyle(
                          fontSize: 14,
                          color: v == selected ? Pal.ink : Pal.textDim)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ 게이지

/// 홈에 끼운 막대 게이지.
class SlotBar extends StatelessWidget {
  final double value;
  final Color color;
  final double height;
  final String? label;
  const SlotBar(
      {super.key,
      required this.value,
      this.color = Pal.lamp,
      this.height = 10,
      this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Pal.edge,
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: Pal.edge, width: 2),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: value.clamp(0.0, 1.0),
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  border: Border(
                      top: BorderSide(
                          color: Color.lerp(color, Colors.white, 0.4)!,
                          width: math.min(3, height / 4))),
                ),
              ),
            ),
          ),
          if (label != null)
            OutlineText(label!, size: height * 0.62, strokeWidth: 2.5),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ 라벨

/// 못으로 박아 둔 작은 나무 팻말 (상태 표시).
class Sign extends StatelessWidget {
  final String text;
  final Color color;
  final double tilt;
  const Sign(this.text, {super.key, this.color = Pal.timber, this.tilt = -0.03});

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: tilt,
        child: Container(
          padding: const EdgeInsets.fromLTRB(9, 2, 9, 3),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
            border: Border.all(color: Pal.edge, width: 2),
            boxShadow: const [
              BoxShadow(color: Pal.edge, offset: Offset(0, 2), blurRadius: 0)
            ],
          ),
          child: Text(text,
              style: const TextStyle(
                  color: Pal.text,
                  fontSize: 11,
                  shadows: [Shadow(color: Pal.edge, offset: Offset(0, 1))])),
        ),
      );
}

/// 알림 점: 테두리 있는 루비.
class RubyDot extends StatelessWidget {
  final double size;
  const RubyDot({super.key, this.size = 12});

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _GemPainter(Pal.ruby),
      );
}

/// 섹션 제목: ── 글씨 ── (가운데 정렬 아님, 왼쪽에 다이아 장식)
class CarvedHeader extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const CarvedHeader(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
        child: Row(
          children: [
            Transform.rotate(
              angle: math.pi / 4,
              child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                      color: Pal.lamp,
                      border: Border.all(color: Pal.edge, width: 1.5))),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(text,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, color: Pal.lamp)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                height: 2,
                color: Pal.timberDark,
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
      );
}

// ------------------------------------------------------------------ 그린 아이콘

class CoinIcon extends StatelessWidget {
  final double size;
  const CoinIcon({super.key, this.size = 16});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _CoinPainter());
}

class RuneIcon extends StatelessWidget {
  final double size;
  const RuneIcon({super.key, this.size = 16});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _RunePainter());
}

/// 탭·타일에 쓰는 손그림 아이콘.
enum Glyph { helmet, scroll, sack, gem, gear, bolt, crosshair, hammer, flag }

class GlyphIcon extends StatelessWidget {
  final Glyph glyph;
  final double size;
  final Color color;
  const GlyphIcon(this.glyph, {super.key, this.size = 24, this.color = Pal.lamp});
  @override
  Widget build(BuildContext context) => CustomPaint(
      size: Size.square(size), painter: _GlyphPainter(glyph, color));
}

/// 엽전 하나를 [c] 중심, 반지름 [r] 로 그린다 (이펙트에서도 사용).
void paintCoin(Canvas canvas, Offset c, double r) {
  canvas.save();
  canvas.translate(c.dx - r, c.dy - r);
  _CoinPainter().paint(canvas, Size.square(r * 2));
  canvas.restore();
}

class _CoinPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    canvas.drawCircle(c, r, Paint()..color = Pal.edge);
    canvas.drawCircle(c, r - 1.5, Paint()..color = const Color(0xFFB8741A));
    canvas.drawCircle(c + Offset(0, -r * 0.08), r * 0.72,
        Paint()..color = const Color(0xFFFFC94A));
    // 가운데 네모 구멍 (엽전)
    final h = r * 0.26;
    canvas.drawRect(Rect.fromCenter(center: c, width: h * 2, height: h * 2),
        Paint()..color = const Color(0xFFB8741A));
    canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.55), math.pi * 1.1,
        math.pi * 0.5, false,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.14
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _RunePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final stone = Path()
      ..moveTo(w * 0.5, 0)
      ..lineTo(w * 0.95, h * 0.3)
      ..lineTo(w * 0.85, h * 0.85)
      ..lineTo(w * 0.5, h)
      ..lineTo(w * 0.15, h * 0.85)
      ..lineTo(w * 0.05, h * 0.3)
      ..close();
    canvas.drawPath(stone, Paint()..color = const Color(0xFF5B3E8C));
    canvas.drawPath(
        stone,
        Paint()
          ..color = Pal.edge
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, w * 0.09)
          ..strokeJoin = StrokeJoin.round);
    final glyph = Paint()
      ..color = Pal.rune
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, w * 0.1)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.5, h * 0.22), Offset(w * 0.5, h * 0.8), glyph);
    canvas.drawLine(Offset(w * 0.5, h * 0.4), Offset(w * 0.72, h * 0.26), glyph);
    canvas.drawLine(Offset(w * 0.5, h * 0.58), Offset(w * 0.3, h * 0.44), glyph);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _GemPainter extends CustomPainter {
  final Color color;
  _GemPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Path()
      ..moveTo(w * 0.5, 0)
      ..lineTo(w, h * 0.5)
      ..lineTo(w * 0.5, h)
      ..lineTo(0, h * 0.5)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
    canvas.drawPath(
        Path()
          ..moveTo(w * 0.5, h * 0.12)
          ..lineTo(w * 0.8, h * 0.5)
          ..lineTo(w * 0.5, h * 0.5)
          ..close(),
        Paint()..color = Colors.white.withValues(alpha: 0.5));
    canvas.drawPath(
        p,
        Paint()
          ..color = Pal.edge
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(covariant _GemPainter old) => old.color != color;
}

class _GlyphPainter extends CustomPainter {
  final Glyph glyph;
  final Color color;
  _GlyphPainter(this.glyph, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.scale(s / 24);
    final fill = Paint()..color = color;
    final dark = Paint()..color = Color.lerp(color, Pal.edge, 0.45)!;
    final line = Paint()
      ..color = Pal.edge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    void both(Path p, [Paint? f]) {
      canvas.drawPath(p, f ?? fill);
      canvas.drawPath(p, line);
    }

    switch (glyph) {
      case Glyph.helmet:
        // 광부 헬멧 + 램프
        both(Path()
          ..moveTo(3, 17)
          ..quadraticBezierTo(3, 5, 12, 5)
          ..quadraticBezierTo(21, 5, 21, 17)
          ..close());
        both(Path()..addRect(const Rect.fromLTWH(1.5, 16, 21, 3.5)), dark);
        both(Path()..addOval(Rect.fromCircle(center: const Offset(12, 10.5), radius: 3)),
            Paint()..color = const Color(0xFFFFF1B8));
      case Glyph.scroll:
        both(Path()..addRRect(RRect.fromLTRBR(5, 3, 19, 21, const Radius.circular(1))),
            Paint()..color = Pal.parchment);
        both(Path()..addRRect(RRect.fromLTRBR(3, 2, 21, 5.5, const Radius.circular(2))), dark);
        both(Path()..addRRect(RRect.fromLTRBR(3, 18.5, 21, 22, const Radius.circular(2))), dark);
        final ink = Paint()
          ..color = Pal.ink
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round;
        for (final y in [9.0, 12.5, 16.0]) {
          canvas.drawLine(Offset(8, y), Offset(y == 16 ? 13 : 16, y), ink);
        }
      case Glyph.sack:
        both(Path()
          ..moveTo(9, 7)
          ..quadraticBezierTo(3, 12, 4, 17.5)
          ..quadraticBezierTo(5, 22, 12, 22)
          ..quadraticBezierTo(19, 22, 20, 17.5)
          ..quadraticBezierTo(21, 12, 15, 7)
          ..close(), Paint()..color = const Color(0xFFC8A06A));
        both(Path()
          ..moveTo(8, 3)
          ..lineTo(16, 3)
          ..lineTo(14.5, 7.5)
          ..lineTo(9.5, 7.5)
          ..close(), Paint()..color = const Color(0xFFA9824F));
        both(Path()..addOval(Rect.fromCircle(center: const Offset(12, 15.5), radius: 3.6)),
            Paint()..color = const Color(0xFFFFC94A));
      case Glyph.gem:
        both(Path()
          ..moveTo(6, 4)
          ..lineTo(18, 4)
          ..lineTo(22, 9)
          ..lineTo(12, 21)
          ..lineTo(2, 9)
          ..close());
        canvas.drawPath(
            Path()
              ..moveTo(2, 9)
              ..lineTo(22, 9)
              ..moveTo(8, 4)
              ..lineTo(12, 9)
              ..lineTo(16, 4)
              ..moveTo(12, 9)
              ..lineTo(12, 21),
            line..strokeWidth = 1.4);
      case Glyph.gear:
        final c = const Offset(12, 12);
        final teeth = Path();
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          teeth.addRect(Rect.fromCenter(
              center: c + Offset(math.cos(a), math.sin(a)) * 8.5,
              width: 4.5,
              height: 4.5));
        }
        both(teeth, dark);
        both(Path()..addOval(Rect.fromCircle(center: c, radius: 7.5)));
        both(Path()..addOval(Rect.fromCircle(center: c, radius: 2.8)),
            Paint()..color = Pal.edge);
      case Glyph.bolt:
        both(Path()
          ..moveTo(14, 1.5)
          ..lineTo(4.5, 13.5)
          ..lineTo(11, 13.5)
          ..lineTo(9, 22.5)
          ..lineTo(19.5, 9.5)
          ..lineTo(12.5, 9.5)
          ..close());
      case Glyph.crosshair:
        both(Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 9)));
        both(Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 5)),
            Paint()..color = Pal.text);
        both(Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 2)),
            Paint()..color = Pal.ruby);
      case Glyph.hammer:
        canvas.drawLine(const Offset(6, 21), const Offset(14, 11),
            Paint()
              ..color = Pal.edge
              ..strokeWidth = 5
              ..strokeCap = StrokeCap.round);
        canvas.drawLine(const Offset(6, 21), const Offset(14, 11),
            Paint()
              ..color = Pal.timberLight
              ..strokeWidth = 2.4
              ..strokeCap = StrokeCap.round);
        canvas.save();
        canvas.translate(15, 8);
        canvas.rotate(-math.pi / 4.6);
        both(Path()..addRRect(RRect.fromLTRBR(-8, -3.5, 8, 3.5, const Radius.circular(1.2))));
        canvas.restore();
      case Glyph.flag:
        canvas.drawLine(const Offset(5, 2.5), const Offset(5, 22),
            Paint()
              ..color = Pal.edge
              ..strokeWidth = 3
              ..strokeCap = StrokeCap.round);
        both(Path()
          ..moveTo(5, 3)
          ..lineTo(20, 6.5)
          ..lineTo(5, 12)
          ..close());
    }
  }

  @override
  bool shouldRepaint(covariant _GlyphPainter old) =>
      old.glyph != glyph || old.color != color;
}

// ------------------------------------------------------------------ 배경

/// 가로 판자 배경 (아래쪽 패널).
class PlankPainter extends CustomPainter {
  final double plank;
  PlankPainter({this.plank = 38});

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(11);
    final shades = [
      const Color(0xFF2B1D13),
      const Color(0xFF261911),
      const Color(0xFF2E2015),
    ];
    var i = 0;
    for (double y = 0; y < size.height; y += plank) {
      final rect = Rect.fromLTWH(0, y, size.width, plank);
      canvas.drawRect(rect, Paint()..color = shades[i % shades.length]);
      // 나뭇결
      final grain = Paint()
        ..color = Colors.black.withValues(alpha: 0.18)
        ..strokeWidth = 1;
      for (var g = 0; g < 3; g++) {
        final gy = y + 6 + rng.nextDouble() * (plank - 12);
        final x0 = rng.nextDouble() * size.width * 0.6;
        canvas.drawLine(Offset(x0, gy),
            Offset(x0 + 40 + rng.nextDouble() * size.width * 0.4, gy), grain);
      }
      // 이음새
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 2),
          Paint()..color = Pal.edge.withValues(alpha: 0.9));
      canvas.drawRect(Rect.fromLTWH(0, y + 2, size.width, 1),
          Paint()..color = Colors.white.withValues(alpha: 0.04));
      i++;
    }
  }

  @override
  bool shouldRepaint(covariant PlankPainter old) => false;
}

/// 리벳 박힌 쇠판 (상단 바).
class IronPlatePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3A3632), Color(0xFF26221F)],
        ).createShader(rect),
    );
    // 긁힌 자국
    final rng = math.Random(5);
    final scratch = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 1;
    for (var i = 0; i < 14; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      canvas.drawLine(Offset(x, y), Offset(x + 10 + rng.nextDouble() * 30, y + rng.nextDouble() * 4 - 2), scratch);
    }
    canvas.drawRect(Rect.fromLTWH(0, size.height - 3, size.width, 3),
        Paint()..color = Pal.edge);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 1.5),
        Paint()..color = Colors.white.withValues(alpha: 0.1));
    for (final p in [
      const Offset(7, 7),
      Offset(size.width - 7, 7),
      Offset(7, size.height - 10),
      Offset(size.width - 7, size.height - 10),
    ]) {
      canvas.drawCircle(p, 3, Paint()..color = Pal.edge);
      canvas.drawCircle(p + const Offset(-0.6, -0.6), 2, Paint()..color = Pal.ironLight);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// 대화창·한 줄 배치용 두툼한 버튼 (내용 크기에 맞춰짐).
/// FilledButton / TextButton 자리에 그대로 쓴다.
class GameButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final Color color;
  final bool secondary;
  const GameButton(
      {super.key, required this.onPressed, required this.child, this.color = Pal.lamp})
      : secondary = false;

  const GameButton.secondary({super.key, required this.onPressed, required this.child})
      : color = Pal.slabHi,
        secondary = true;

  GameButton.icon(
      {super.key,
      required this.onPressed,
      required Widget icon,
      required Widget label,
      this.color = Pal.lamp,
      this.secondary = false})
      : child = Row(mainAxisSize: MainAxisSize.min, children: [
          icon,
          const SizedBox(width: 6),
          Flexible(child: label),
        ]);

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final face = enabled ? widget.color : Pal.stone;
    final fg = !enabled
        ? Pal.textDim
        : widget.secondary || face.computeLuminance() < 0.25
            ? Pal.text
            : Pal.ink;
    final lip = Color.lerp(face, Pal.edge, 0.45)!;
    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapCancel: () => setState(() => _down = false),
      onTapUp: enabled
          ? (_) {
              setState(() => _down = false);
              widget.onPressed!();
            }
          : null,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Transform.translate(
          offset: Offset(0, _down ? 3 : 0),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40, minWidth: 64),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: face,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: Pal.edge, width: 2),
              boxShadow: _down
                  ? const [BoxShadow(color: Pal.edge, offset: Offset(0, 1), blurRadius: 0)]
                  : [
                      BoxShadow(color: lip, offset: const Offset(0, 3), blurRadius: 0),
                      const BoxShadow(color: Pal.edge, offset: Offset(0, 5), blurRadius: 0),
                    ],
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border: Border(
                  top: BorderSide(
                      color: Colors.white.withValues(alpha: enabled ? 0.3 : 0.06),
                      width: 2)),
            ),
            child: DefaultTextStyle(
              style: TextStyle(fontFamily: 'Jua', fontSize: 15, color: fg),
              textAlign: TextAlign.center,
              child: IconTheme(
                data: IconThemeData(color: fg, size: 18),
                child: Center(widthFactor: 1, heightFactor: 1, child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
