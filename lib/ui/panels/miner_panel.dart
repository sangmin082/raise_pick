import 'package:material_ui/material_ui.dart';
import '../art_icons.dart';

import '../../data/balance.dart';
import '../../game/game_controller.dart';
import '../widgets.dart';
import 'pick_panel.dart';

// 흙·쇠·광석 톤으로 통일 (형광색 금지)
const _colors = [
  Color(0xFFC9A27A),
  Color(0xFFE0B25A),
  Color(0xFF9FB07A),
  Color(0xFFA9A3B0),
  Color(0xFFD98C5F),
  Color(0xFF8FB3C4),
  Color(0xFFC79BD6),
  Color(0xFFE8D27A),
];

class MinerPanel extends StatelessWidget {
  final GameController game;
  final BuyMode mode;
  final ValueChanged<BuyMode> onModeChanged;
  const MinerPanel(
      {super.key,
      required this.game,
      required this.mode,
      required this.onModeChanged});

  @override
  Widget build(BuildContext context) {
    final s = game.state;
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
          child: Row(children: [
            const GlyphIcon(Glyph.helmet, size: 22),
            const SizedBox(width: 8),
            const Text('자동 채굴', style: TextStyle(fontSize: 15, color: Pal.textDim)),
            const Spacer(),
            const CoinIcon(size: 18),
            const SizedBox(width: 5),
            OutlineText('${game.dps.format()} /초', size: 19),
          ]),
        ),
        BuyModeSelector(mode: mode, onChanged: onModeChanged),
        for (var i = 0; i < Balance.miners.length; i++) _tile(i, s.minerLevels[i]),
      ],
    );
  }

  Widget _tile(int i, int level) {
    final m = Balance.miners[i];
    final unlocked = game.minerUnlocked(i);
    final cost = game.minerCost(i);
    if (!unlocked) {
      return UpgradeTile(
        leading: const Socket(child: ArtIcon('lock', size: 28, dim: true)),
        title: '???',
        subtitle: '${Balance.miners[i - 1].name}을(를) 고용하면 해금',
        buttonLabel: goldLabel(cost),
        buttonIcon: AppIcons.gold,
        enabled: false,
        locked: true,
        onPressed: () {},
      );
    }
    final current = Balance.minerDps(i, level);
    final next = Balance.minerDps(i, level + 1);
    final toMilestone = 25 - level % 25;
    return UpgradeTile(
      leading: Socket(
          tint: _colors[i % _colors.length],
          child: ArtIcon(minerIconId(i), size: 34)),
      title: m.name,
      badge: 'Lv.$level',
      subtitle: level == 0
          ? '초당 ${next.format()} 채굴'
          : '초당 ${current.format()} > ${next.format()}, $toMilestone레벨 후 2배',
      buttonLabel: goldLabel(cost),
      buttonIcon: AppIcons.gold,
      buttonSubLabel: level == 0 ? '고용' : '레벨업 ${mode.label}',
      enabled: game.state.gold >= cost,
      onPressed: () => repeatBuy(mode.limit, () => game.hireMiner(i)),
    );
  }
}
