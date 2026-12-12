import 'package:material_ui/material_ui.dart';

import '../core/big_number.dart';
import 'style.dart';

export 'style.dart';

/// 업그레이드 한 줄: 아이콘, 이름/설명, 구매 버튼.
class UpgradeTile extends StatelessWidget {
  final Widget leading;
  final String title;
  final String subtitle;
  final String? badge;
  final String buttonLabel;
  final IconData? buttonIcon;
  final String? buttonSubLabel;
  final bool enabled;
  final VoidCallback onPressed;
  final bool locked;

  const UpgradeTile({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.enabled,
    required this.onPressed,
    this.buttonIcon,
    this.buttonSubLabel,
    this.badge,
    this.locked = false,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: locked ? 0.5 : 1,
      child: Slab(
        padding: const EdgeInsets.fromLTRB(8, 7, 8, 7),
        child: Row(
          children: [
            SizedBox(width: 44, height: 44, child: Center(child: leading)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(title,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 15, color: Pal.text)),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 6),
                        LevelTag(badge!),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Pal.textDim)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 104,
              child: ChunkyButton(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                onPressed: enabled ? onPressed : null,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (buttonIcon != null) ...[
                          _iconFor(buttonIcon!, 15),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Text(buttonLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 15)),
                        ),
                      ],
                    ),
                    if (buttonSubLabel != null)
                      Text(buttonSubLabel!,
                          maxLines: 1,
                          style: const TextStyle(fontSize: 10, height: 1.1)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 레벨·상태 표시용 작은 꼬리표.
class LevelTag extends StatelessWidget {
  final String text;
  const LevelTag(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(5, 0, 5, 1),
        decoration: BoxDecoration(
          color: Pal.parchment,
          borderRadius: BorderRadius.circular(2),
          border: Border.all(color: Pal.edge, width: 1.5),
        ),
        child: Text(text,
            style: const TextStyle(fontSize: 11, color: Pal.ink, height: 1.2)),
      );
}

Widget _iconFor(IconData icon, double size, [Color? color]) {
  if (icon == AppIcons.gold) return CoinIcon(size: size);
  if (icon == AppIcons.rune) return RuneIcon(size: size);
  return Icon(icon, size: size, color: color);
}

String goldLabel(BigNumber n) => n.format();

/// 게임 전체에서 쓰는 아이콘·색.
class AppIcons {
  static const gold = Icons.monetization_on;
  static const rune = Icons.auto_awesome;
  static const goldColor = Color(0xFFFFC94A);
  static const runeColor = Color(0xFFD69CFF);
}

/// 아이콘 + 숫자 (예: 금화 1.2K).
class IconValue extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  final double size;
  const IconValue(this.icon, this.color, this.text, {super.key, this.size = 14});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _iconFor(icon, size * 1.15, color),
          SizedBox(width: size * 0.25),
          Text(text, style: TextStyle(fontSize: size, color: color)),
        ],
      );
}

/// 업그레이드 목록 왼쪽 아이콘.
class TileIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  const TileIcon(this.icon, this.color, {super.key});

  @override
  Widget build(BuildContext context) =>
      Socket(tint: color, child: _iconFor(icon, 26, color));
}

/// 손그림 아이콘을 끼운 홈.
class GlyphTile extends StatelessWidget {
  final Glyph glyph;
  final Color color;
  const GlyphTile(this.glyph, this.color, {super.key});

  @override
  Widget build(BuildContext context) =>
      Socket(tint: color, child: GlyphIcon(glyph, size: 28, color: color));
}

String formatDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  final s = d.inSeconds % 60;
  if (h > 0) return '$h시간 $m분';
  if (m > 0) return '$m분 $s초';
  return '$s초';
}

class SectionHeader extends StatelessWidget {
  final String text;
  final IconData? icon;
  const SectionHeader(this.text, {super.key, this.icon});

  @override
  Widget build(BuildContext context) => CarvedHeader(text);
}
