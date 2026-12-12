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
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 2),
        child: Row(
          children: [
            const Text('한 번에', style: TextStyle(color: Pal.textDim, fontSize: 13)),
            const SizedBox(width: 10),
            Expanded(
              child: PlankToggle<BuyMode>(
                values: BuyMode.values,
                selected: mode,
                label: (m) => m.label,
                onChanged: onChanged,
              ),
            ),
          ],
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
        Slab(
          margin: const EdgeInsets.fromLTRB(10, 10, 10, 4),
          color: Pal.timberDark,
          padding: const EdgeInsets.all(10),
          child: Row(
              children: [
                Socket(
                  size: 76,
                  child: SizedBox(
                      width: 64,
                      height: 64,
                      child: CustomPaint(painter: PickaxePainter(s.pickTier))),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Flexible(
                            child: OutlineText(tier.name,
                                size: 19, color: tier.head)),
                        const SizedBox(width: 6),
                        LevelTag('+${s.pickLevel}'),
                      ]),
                      const SizedBox(height: 6),
                      _stat('탭 공격력', game.tapDamage.format()),
                      _stat('치명타',
                          '${(game.critChance * 100).toStringAsFixed(0)}%  x${game.critMultiplier.toStringAsFixed(2)}'),
                      const SizedBox(height: 4),
                      Row(children: [
                        for (var i = 0; i < Balance.tiers.length; i++)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(right: 3),
                            decoration: BoxDecoration(
                              color: i <= s.pickTier
                                  ? Balance.tiers[i].head
                                  : Pal.edge,
                              border: Border.all(color: Pal.edge, width: 1.5),
                            ),
                          ),
                      ]),
                    ],
                  ),
                ),
              ],
            ),
        ),
        BuyModeSelector(mode: mode, onChanged: onModeChanged),
        UpgradeTile(
          leading: const GlyphTile(Glyph.hammer, Pal.lamp),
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
          leading: const GlyphTile(Glyph.crosshair, Color(0xFFE8825E)),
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
          leading: const GlyphTile(Glyph.bolt, Color(0xFFFFD54F)),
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

  Widget _stat(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 1),
        child: Row(children: [
          SizedBox(
              width: 64,
              child: Text(k,
                  style: const TextStyle(color: Pal.textDim, fontSize: 13))),
          Text(v, style: const TextStyle(color: Pal.text, fontSize: 14)),
        ]),
      );

  Widget _evolveTile(BuildContext context) {
    final s = game.state;
    final next = Balance.tiers[s.pickTier + 1];
    final levelOk = s.pickLevel >= game.evolveRequiredLevel;
    return UpgradeTile(
      leading: Socket(
          tint: next.head,
          child: SizedBox(
              width: 36,
              height: 36,
              child: CustomPaint(painter: PickaxePainter(s.pickTier + 1)))),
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
