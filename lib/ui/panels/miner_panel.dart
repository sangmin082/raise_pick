import 'package:material_ui/material_ui.dart';

import '../../data/balance.dart';
import '../../game/game_controller.dart';
import '../widgets.dart';
import 'pick_panel.dart';

const _colors = [
  Color(0xFF90CAF9),
  Color(0xFFFFCC80),
  Color(0xFFA5D6A7),
  Color(0xFFB0BEC5),
  Color(0xFFFF8A65),
  Color(0xFFFFF176),
  Color(0xFFCE93D8),
  Color(0xFFFFD54F),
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Text('자동 채굴  초당 ${game.dps.format()}',
              style: const TextStyle(fontSize: 18)),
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
        leading: const TileIcon(Icons.lock, Colors.grey),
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
      leading: TileIcon(m.icon, _colors[i % _colors.length]),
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
