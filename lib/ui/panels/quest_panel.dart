import 'package:material_ui/material_ui.dart';

import '../../data/achievements.dart';
import '../../data/balance.dart';
import '../../game/game_controller.dart';
import '../widgets.dart';

class QuestPanel extends StatelessWidget {
  final GameController game;
  const QuestPanel({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    final s = game.state;
    final unlocked = s.achievements.length;
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        const SectionHeader('일일 퀘스트 (매일 자정 초기화)', icon: Icons.event_available),
        for (final q in s.quests)
          Slab(
            color: q.claimed ? Pal.soot : Pal.slab,
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(q.title,
                          style: TextStyle(
                              fontSize: 15,
                              color: q.claimed ? Pal.textDim : Pal.text,
                              decoration: q.claimed
                                  ? TextDecoration.lineThrough
                                  : null)),
                      const SizedBox(height: 6),
                      SlotBar(
                          value: q.progress / q.target,
                          height: 10,
                          color: q.isComplete ? Pal.moss : Pal.lamp),
                      const SizedBox(height: 4),
                      Row(children: [
                        Text('${q.progress.clamp(0, q.target)} / ${q.target}',
                            style: const TextStyle(fontSize: 12, color: Pal.textDim)),
                        const Spacer(),
                        IconValue(AppIcons.gold, Pal.lamp,
                            game.questReward.format(), size: 13),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 72,
                  child: ChunkyButton(
                    height: 38,
                    color: Pal.moss,
                    onPressed: q.isComplete && !q.claimed
                        ? () => game.claimQuest(q)
                        : null,
                    child: Text(q.claimed ? '완료' : '받기'),
                  ),
                ),
              ],
            ),
          ),
        SectionHeader(
            '업적 $unlocked / ${achievements.length}  (공격력 +${(unlocked * Balance.achievementBonus * 100).round()}%)',
            icon: Icons.emoji_events),
        for (final a in achievements)
          _achievement(a, s.achievements.contains(a.id)),
      ],
    );
  }

  Widget _achievement(Achievement a, bool done) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 5, 14, 5),
        child: Row(children: [
          Opacity(
            opacity: done ? 1 : 0.35,
            child: Icon(Icons.emoji_events,
                size: 22,
                color: done ? Pal.lamp : Pal.textDim,
                shadows: const [Shadow(color: Pal.edge, offset: Offset(0, 2))]),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.name,
                    style: TextStyle(
                        fontSize: 14, color: done ? Pal.text : Pal.textDim)),
                Text(a.description,
                    style: const TextStyle(fontSize: 11, color: Pal.textDim)),
              ],
            ),
          ),
          if (done) const LevelTag('+3%'),
        ]),
      );
}
