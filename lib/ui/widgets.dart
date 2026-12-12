import 'package:material_ui/material_ui.dart';

import '../core/big_number.dart';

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
    final scheme = Theme.of(context).colorScheme;
    return Opacity(
      opacity: locked ? 0.45 : 1,
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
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
                                  fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(badge!,
                                style: TextStyle(
                                    fontSize: 11,
                                    color: scheme.onPrimaryContainer,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: TextStyle(
                            fontSize: 12, color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 104,
                child: FilledButton(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 6),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: enabled ? onPressed : null,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (buttonIcon != null) ...[
                              Icon(buttonIcon, size: 15),
                              const SizedBox(width: 3),
                            ],
                            Flexible(
                              child: Text(buttonLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 14)),
                            ),
                          ],
                        ),
                        if (buttonSubLabel != null)
                          Text(buttonSubLabel!,
                              maxLines: 1,
                              style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
          Icon(icon, color: color, size: size * 1.15),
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
  Widget build(BuildContext context) => Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 26),
      );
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
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
          ],
          Expanded(
              child: Text(text, style: TextStyle(fontSize: 16, color: color))),
        ],
      ),
    );
  }
}
