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
    final scheme = Theme.of(context).colorScheme;
    final unlocked = s.achievements.length;
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        const SectionHeader('일일 퀘스트 (매일 자정 초기화)', icon: Icons.event_available),
        for (final q in s.quests)
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: ListTile(
              title: Text(q.title,
                  style: TextStyle(
                      decoration: q.claimed ? TextDecoration.lineThrough : null)),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LinearProgressIndicator(
                        value: (q.progress / q.target).clamp(0.0, 1.0),
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3)),
                    const SizedBox(height: 4),
                    Row(children: [
                      Text('${q.progress.clamp(0, q.target)} / ${q.target}   보상 '),
                      IconValue(AppIcons.gold, AppIcons.goldColor,
                          game.questReward.format(), size: 13),
                    ]),
                  ],
                ),
              ),
              trailing: FilledButton(
                onPressed: q.isComplete && !q.claimed
                    ? () => game.claimQuest(q)
                    : null,
                child: Text(q.claimed ? '완료' : '받기'),
              ),
            ),
          ),
        SectionHeader(
            '업적 $unlocked / ${achievements.length}  (공격력 +${(unlocked * Balance.achievementBonus * 100).round()}%)',
            icon: Icons.emoji_events),
        for (final a in achievements)
          ListTile(
            dense: true,
            leading: Icon(
              s.achievements.contains(a.id)
                  ? Icons.emoji_events
                  : Icons.emoji_events_outlined,
              color: s.achievements.contains(a.id)
                  ? Colors.amber
                  : scheme.outlineVariant,
            ),
            title: Text(a.name),
            subtitle: Text(a.description),
            trailing: s.achievements.contains(a.id)
                ? const Text('+3%', style: TextStyle(fontWeight: FontWeight.bold))
                : null,
          ),
      ],
    );
  }
}
