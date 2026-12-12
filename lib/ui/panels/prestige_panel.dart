import 'package:material_ui/material_ui.dart';

import '../../data/balance.dart';
import '../../data/content.dart';
import '../../game/game_controller.dart';
import '../widgets.dart';

const _skillIcons = {
  'tap': Icons.back_hand,
  'dps': Icons.groups,
  'gold': Icons.savings,
  'offline': Icons.bedtime,
  'start': Icons.fast_forward,
  'boss': Icons.timer,
};

class PrestigePanel extends StatelessWidget {
  final GameController game;
  const PrestigePanel({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    final s = game.state;
    final gain = game.runesOnPrestige;
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        Slab(
          margin: const EdgeInsets.fromLTRB(10, 10, 10, 4),
          color: const Color(0xFF2C2236),
          padding: const EdgeInsets.all(12),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const RuneIcon(size: 24),
                  const SizedBox(width: 8),
                  OutlineText('고대 룬 ${s.runes}개', size: 21, color: Pal.rune),
                ]),
                const SizedBox(height: 4),
                Text(
                    '보유한 룬 1개마다 공격력과 골드 +${(Balance.runeHeldBonus * 100).round()}% '
                    '(현재 +${(Balance.runeHeldBonus * 100 * s.runes).round()}%)'),
                const SizedBox(height: 10),
                Text(
                  s.maxFloor < Balance.prestigeMinFloor
                      ? '지하 ${Balance.prestigeMinFloor}층에 도달하면 환생할 수 있어요 (현재 최고 ${s.maxFloor}층)'
                      : '지금 환생하면 룬 +$gain개',
                  style: const TextStyle(color: Pal.lamp),
                ),
                const SizedBox(height: 8),
                ChunkyButton(
                  color: Pal.rune,
                  onPressed: game.canPrestige ? () => _confirm(context) : null,
                  child: Text('환생하기  (룬 +$gain)',
                      style: const TextStyle(fontSize: 16)),
                ),
                const SizedBox(height: 4),
                Text('곡괭이, 광부, 골드, 층은 초기화되고 룬, 업적, 통계는 유지돼요.',
                    style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
              ],
            ),
        ),
        SectionHeader('유물 ${s.relics.length} / ${relics.length}종 (환생해도 유지)',
            icon: Icons.museum),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
              '보스를 처치하면 ${(relicDropChance * 100).round()}% 확률로 유물을 얻어요 '
              '(첫 보스는 확정, 12종 모두 같은 확률, 같은 유물은 레벨업, 최대 Lv.$relicMaxLevel)',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
          child: GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 0.82,
            children: [for (final r in relics) _relicTile(context, r)],
          ),
        ),
        const SectionHeader('룬 스킬 (영구)', icon: AppIcons.rune),
        for (final skill in Balance.runeSkills) _skillTile(skill),
      ],
    );
  }

  Widget _skillTile(RuneSkill skill) {
    final level = game.state.runeSkill(skill.id);
    final maxed = game.runeSkillMaxed(skill);
    final cost = game.runeSkillCost(skill);
    return UpgradeTile(
      leading: TileIcon(_skillIcons[skill.id] ?? AppIcons.rune, AppIcons.runeColor),
      title: skill.name,
      badge: maxed ? 'MAX' : 'Lv.$level/${skill.maxLevel}',
      subtitle: '레벨당 ${skill.description}',
      buttonLabel: maxed ? '최대' : '$cost',
      buttonIcon: maxed ? null : AppIcons.rune,
      enabled: !maxed && game.state.runes >= cost,
      onPressed: () => game.buyRuneSkill(skill),
    );
  }

  Widget _relicTile(BuildContext context, RelicDef r) {
    final level = game.state.relic(r.id);
    final owned = level > 0;
    return Tooltip(
      triggerMode: TooltipTriggerMode.tap,
      message: owned
          ? '${r.name} Lv.$level\n레벨당 ${r.perLevel}'
          : '아직 발견하지 못한 유물',
      child: Container(
        decoration: BoxDecoration(
          color: owned ? Color.lerp(Pal.slab, r.color, 0.12) : Pal.edge.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: Pal.edge, width: 2),
          boxShadow: owned
              ? const [BoxShadow(color: Pal.edge, offset: Offset(0, 3), blurRadius: 0)]
              : null,
        ),
        padding: const EdgeInsets.all(4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(owned ? r.icon : Icons.help_outline,
                color: owned ? r.color : Pal.stone,
                size: 28,
                shadows: owned
                    ? const [Shadow(color: Pal.edge, offset: Offset(0, 2))]
                    : null),
            const SizedBox(height: 4),
            Text(owned ? r.name : '???',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11)),
            if (owned)
              LevelTag('Lv.$level'),
          ],
        ),
      ),
    );
  }

  Future<void> _confirm(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('환생할까요?'),
        content: Text('고대 룬 ${game.runesOnPrestige}개를 얻고 처음부터 다시 시작해요.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('취소')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('환생')),
        ],
      ),
    );
    if (ok == true) game.prestige();
  }
}
