import 'package:material_ui/material_ui.dart';

import '../../data/balance.dart';
import '../../game/game_controller.dart';
import '../../services/monetization.dart';
import '../widgets.dart';

class ShopPanel extends StatelessWidget {
  final GameController game;
  final AdService ads;
  final StoreService store;
  final VoidCallback onResetSave;

  const ShopPanel({
    super.key,
    required this.game,
    required this.ads,
    required this.store,
    required this.onResetSave,
  });

  @override
  Widget build(BuildContext context) {
    final s = game.state;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const SectionHeader('부스트', icon: Icons.rocket_launch),
        UpgradeTile(
          leading: const TileIcon(Icons.bolt, Colors.deepOrangeAccent),
          title: '2배 부스트',
          badge: game.boostActive ? formatDuration(game.boostRemaining) : null,
          subtitle:
              '공격력, 자동 채굴, 골드 x2, ${Balance.adBoostDuration.inMinutes}분 (최대 4시간 누적)',
          buttonLabel: s.noAds ? '무료' : '광고 보기',
          buttonSubLabel: '+${Balance.adBoostDuration.inMinutes}분',
          enabled: true,
          onPressed: () async {
            if (s.noAds || await ads.showRewarded(context, 'boost')) {
              game.activateBoost();
            }
          },
        ),
        const SectionHeader('상점', icon: Icons.diamond),
        for (final p in StoreProduct.values)
          UpgradeTile(
            leading: TileIcon(
                switch (p) {
                  StoreProduct.noAds => Icons.block,
                  StoreProduct.permanentDouble => Icons.looks_two,
                  StoreProduct.starterPack => Icons.card_giftcard,
                },
                Colors.cyanAccent),
            title: p.title,
            subtitle: p.description,
            badge: _owned(p) ? '보유' : null,
            buttonLabel: _owned(p) ? '구매 완료' : p.price,
            enabled: !_owned(p),
            onPressed: () async {
              if (!await store.buy(context, p)) return;
              switch (p) {
                case StoreProduct.noAds:
                  game.setPurchased(noAds: true);
                case StoreProduct.permanentDouble:
                  game.setPurchased(permanentDouble: true);
                case StoreProduct.starterPack:
                  game.setPurchased(noAds: true);
                  for (var i = 0; i < 8; i++) {
                    game.activateBoost();
                  }
              }
            },
          ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Text('개발 버전: 광고와 결제는 테스트용이며 실제 결제가 일어나지 않아요.',
              style: TextStyle(fontSize: 11)),
        ),
        const SectionHeader('통계', icon: Icons.bar_chart),
        _stat('누적 탭', '${s.stats.totalTaps}'),
        _stat('파괴한 바위', '${s.stats.totalRocks}'),
        _stat('처치한 보스', '${s.stats.bossesDefeated}'),
        _stat('치명타', '${s.stats.totalCrits}'),
        _stat('역대 최고 층', '${s.stats.bestFloorEver}'),
        _stat('환생 횟수', '${s.stats.prestigeCount}'),
        _stat('누적 골드', s.stats.totalGoldEarned.format()),
        _stat('오프라인 보상', '최대 ${game.offlineCapHours.toStringAsFixed(0)}시간, '
            '효율 ${(game.offlineEfficiency * 100).round()}%'),
        const SectionHeader('설정', icon: Icons.settings),
        SwitchListTile(
          title: const Text('진동'),
          value: s.haptics,
          onChanged: game.setHaptics,
        ),
        ListTile(
          title: const Text('데이터 초기화', style: TextStyle(color: Colors.red)),
          subtitle: const Text('모든 진행 상황이 삭제돼요'),
          onTap: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('정말 초기화할까요?'),
                content: const Text('되돌릴 수 없어요.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('취소')),
                  FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: Colors.red),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('초기화')),
                ],
              ),
            );
            if (ok == true) onResetSave();
          },
        ),
      ],
    );
  }

  bool _owned(StoreProduct p) => switch (p) {
        StoreProduct.noAds => game.state.noAds,
        StoreProduct.permanentDouble => game.state.permanentDouble,
        StoreProduct.starterPack => game.state.noAds,
      };

  Widget _stat(String k, String v) => ListTile(
        dense: true,
        title: Text(k),
        trailing: Text(v, style: const TextStyle(fontWeight: FontWeight.bold)),
      );
}
