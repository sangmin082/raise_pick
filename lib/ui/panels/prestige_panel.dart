import 'package:material_ui/material_ui.dart';

import '../../data/balance.dart';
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
        Card(
          margin: const EdgeInsets.fromLTRB(10, 10, 10, 4),
          color: scheme.tertiaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconValue(AppIcons.rune, AppIcons.runeColor,
                    '고대 룬 ${s.runes}개',
                    size: 22),
                const SizedBox(height: 4),
                Text(
                    '보유한 룬 1개마다 공격력과 골드 +${(Balance.runeHeldBonus * 100).round()}% '
                    '(현재 +${(Balance.runeHeldBonus * 100 * s.runes).round()}%)'),
                const SizedBox(height: 10),
                Text(
                  s.maxFloor < Balance.prestigeMinFloor
                      ? '지하 ${Balance.prestigeMinFloor}층에 도달하면 환생할 수 있어요 (현재 최고 ${s.maxFloor}층)'
                      : '지금 환생하면 룬 +$gain개',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: game.canPrestige ? () => _confirm(context) : null,
                    icon: const Icon(Icons.autorenew),
                    label: Text('환생하기 (룬 +$gain)'),
                  ),
                ),
                const SizedBox(height: 4),
                Text('곡괭이, 광부, 골드, 층은 초기화되고 룬, 업적, 통계는 유지돼요.',
                    style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
              ],
            ),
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
