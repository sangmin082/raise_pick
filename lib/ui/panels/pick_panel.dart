import 'package:material_ui/material_ui.dart';

import '../../data/balance.dart';
import '../../game/game_controller.dart';
import '../painters.dart';
import '../widgets.dart';

enum BuyMode { x1, x10, max }

extension BuyModeLabel on BuyMode {
  String get label => switch (this) {
        BuyMode.x1 => 'x1',
        BuyMode.x10 => 'x10',
        BuyMode.max => 'MAX',
      };

  int get limit => switch (this) {
        BuyMode.x1 => 1,
        BuyMode.x10 => 10,
        BuyMode.max => 1000,
      };
}

class BuyModeSelector extends StatelessWidget {
  final BuyMode mode;
  final ValueChanged<BuyMode> onChanged;
  const BuyModeSelector({super.key, required this.mode, required this.onChanged});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
        child: SegmentedButton<BuyMode>(
          showSelectedIcon: false,
          style: const ButtonStyle(visualDensity: VisualDensity.compact),
          segments: [
            for (final m in BuyMode.values)
              ButtonSegment(value: m, label: Text('구매 ${m.label}')),
          ],
          selected: {mode},
          onSelectionChanged: (s) => onChanged(s.first),
        ),
      );
}

/// [buy] 를 최대 [limit] 번 반복.
int repeatBuy(int limit, bool Function() buy) {
  var n = 0;
  while (n < limit && buy()) {
    n++;
  }
  return n;
}

class PickPanel extends StatelessWidget {
  final GameController game;
  final BuyMode mode;
  final ValueChanged<BuyMode> onModeChanged;
  const PickPanel(
      {super.key,
      required this.game,
      required this.mode,
      required this.onModeChanged});

  @override
  Widget build(BuildContext context) {
    final s = game.state;
    final tier = Balance.tiers[s.pickTier];
    final nextLevelDamage = Balance.pickBaseDamage(s.pickLevel + 1) /
        Balance.pickBaseDamage(s.pickLevel);
    final milestone = Balance.pickMilestoneEvery -
        s.pickLevel % Balance.pickMilestoneEvery;

    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        Card(
          margin: const EdgeInsets.fromLTRB(10, 10, 10, 4),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                SizedBox(
                    width: 72,
                    height: 72,
                    child: CustomPaint(painter: PickaxePainter(s.pickTier))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${tier.name}  +${s.pickLevel}',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text('탭 공격력  ${game.tapDamage.format()}'),
                      Text(
                          '치명타  ${(game.critChance * 100).toStringAsFixed(0)}%, '
                          'x${game.critMultiplier.toStringAsFixed(2)}'),
                      Text('진화 ${s.pickTier + 1} / ${Balance.tiers.length}단계',
                          style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).colorScheme.outline)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        BuyModeSelector(mode: mode, onChanged: onModeChanged),
        UpgradeTile(
          leading: const TileIcon(Icons.hardware, Color(0xFFFFB74D)),
          title: '곡괭이 강화',
          badge: 'Lv.${s.pickLevel}',
          subtitle: '공격력 ${game.tapDamage.format()} > ${(game.tapDamage * nextLevelDamage).format()}, '
              '$milestone레벨 후 공격력 2배',
          buttonLabel: goldLabel(game.pickUpgradeCost),
          buttonIcon: AppIcons.gold,
          buttonSubLabel: '강화 ${mode.label}',
          enabled: s.gold >= game.pickUpgradeCost,
          onPressed: () => repeatBuy(mode.limit, game.upgradePick),
        ),
        if (!game.isMaxTier) _evolveTile(context),
        UpgradeTile(
          leading: const TileIcon(Icons.gps_fixed, Color(0xFFFF8A65)),
          title: '치명타 확률',
          badge: game.critChanceMaxed ? 'MAX' : 'Lv.${s.critChanceLevel}',
          subtitle:
              '${(game.critChance * 100).toStringAsFixed(0)}% > ${(Balance.critChance(s.critChanceLevel + 1) * 100).toStringAsFixed(0)}%',
          buttonLabel:
              game.critChanceMaxed ? '최대' : goldLabel(game.critChanceCost),
          buttonIcon: game.critChanceMaxed ? null : AppIcons.gold,
          enabled: !game.critChanceMaxed && s.gold >= game.critChanceCost,
          onPressed: () => repeatBuy(mode.limit, game.upgradeCritChance),
        ),
        UpgradeTile(
          leading: const TileIcon(Icons.flash_on, Color(0xFFFFD54F)),
          title: '치명타 피해',
          badge: 'Lv.${s.critDamageLevel}',
          subtitle:
              'x${game.critMultiplier.toStringAsFixed(2)} > x${Balance.critMultiplier(s.critDamageLevel + 1).toStringAsFixed(2)}',
          buttonLabel: goldLabel(game.critDamageCost),
          buttonIcon: AppIcons.gold,
          enabled: s.gold >= game.critDamageCost,
          onPressed: () => repeatBuy(mode.limit, game.upgradeCritDamage),
        ),
      ],
    );
  }

  Widget _evolveTile(BuildContext context) {
    final s = game.state;
    final next = Balance.tiers[s.pickTier + 1];
    final levelOk = s.pickLevel >= game.evolveRequiredLevel;
    return UpgradeTile(
      leading: SizedBox(
          width: 40, height: 40, child: CustomPaint(painter: PickaxePainter(s.pickTier + 1))),
      title: '진화: ${next.name}',
      subtitle: levelOk
          ? '공격력 x${Balance.tierMultiplier.toStringAsFixed(0)}!'
          : '강화 Lv.${game.evolveRequiredLevel} 필요 (현재 ${s.pickLevel})',
      buttonLabel: goldLabel(game.evolveCost),
      buttonIcon: AppIcons.gold,
      buttonSubLabel: '진화',
      enabled: game.canEvolve,
      locked: !levelOk,
      onPressed: game.evolve,
    );
  }
}
