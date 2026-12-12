import 'package:material_ui/material_ui.dart';

import '../../data/balance.dart';
import '../../data/content.dart';
import '../../game/game_controller.dart';
import '../../services/monetization.dart';
import '../painters.dart';
import '../widgets.dart';

class ShopPanel extends StatelessWidget {
  final GameController game;
  final AdService ads;
  final StoreService store;
  final VoidCallback onResetSave;
  final VoidCallback onShare;
  final VoidCallback onBackup;
  final ValueChanged<bool> onSound;
  final ValueChanged<bool> onMusic;
  final ValueChanged<bool> onNotifications;
  final bool notificationsSupported;

  const ShopPanel({
    super.key,
    required this.game,
    required this.ads,
    required this.store,
    required this.onResetSave,
    required this.onShare,
    required this.onBackup,
    required this.onSound,
    required this.onMusic,
    required this.onNotifications,
    required this.notificationsSupported,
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
              game.analytics.log('boost_activated', {'via_ad': s.noAds ? 0 : 1});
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
              game.analytics.log('purchase', {'product': p.name});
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
        SectionHeader(
            '곡괭이 스킨 ${skins.where(game.skinUnlocked).length} / ${skins.length}',
            icon: Icons.palette),
        SizedBox(
          height: 128,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            children: [for (final skin in skins) _skinTile(context, skin)],
          ),
        ),
        const SectionHeader('자랑하기 · 기기 변경', icon: Icons.share),
        ListTile(
          leading: const Icon(Icons.ios_share),
          title: const Text('내 곡괭이 자랑 카드'),
          subtitle: const Text('이미지로 친구에게 공유해요'),
          onTap: onShare,
        ),
        ListTile(
          leading: const Icon(Icons.sync_alt),
          title: const Text('진행 상황 옮기기 (백업 코드)'),
          subtitle: const Text('새 폰에서 이어 하기'),
          onTap: onBackup,
        ),
        const SectionHeader('통계', icon: Icons.bar_chart),
        _stat('누적 탭', '${s.stats.totalTaps}'),
        _stat('파괴한 바위', '${s.stats.totalRocks}'),
        _stat('처치한 보스', '${s.stats.bossesDefeated}'),
        _stat('치명타', '${s.stats.totalCrits}'),
        _stat('역대 최고 층', '${s.stats.bestFloorEver}'),
        _stat('환생 횟수', '${s.stats.prestigeCount}'),
        _stat('누적 골드', s.stats.totalGoldEarned.format()),
        _stat('황금 바위', '${s.stats.goldenRocks}'),
        _stat('연 보물 상자', '${s.stats.chestsOpened}'),
        _stat('출석', '${s.stats.loginDays}일'),
        _stat('오프라인 보상', '최대 ${game.offlineCapHours.toStringAsFixed(0)}시간, '
            '효율 ${(game.offlineEfficiency * 100).round()}%'),
        const SectionHeader('설정', icon: Icons.settings),
        SwitchListTile(
          title: const Text('효과음'),
          value: s.sound,
          onChanged: onSound,
        ),
        SwitchListTile(
          title: const Text('배경 음악'),
          value: s.music,
          onChanged: onMusic,
        ),
        SwitchListTile(
          title: const Text('진동'),
          value: s.haptics,
          onChanged: (v) => game.update((s) => s.haptics = v),
        ),
        if (notificationsSupported)
          SwitchListTile(
            title: const Text('알림'),
            subtitle: const Text('창고가 꽉 찼을 때, 출석 보상 (하루 최대 2번)'),
            value: s.notifications,
            onChanged: onNotifications,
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

  Widget _skinTile(BuildContext context, SkinDef skin) {
    final unlocked = game.skinUnlocked(skin);
    final selected = game.state.skin == skin.id;
    return GestureDetector(
      onTap: unlocked ? () => game.selectSkin(skin) : null,
      child: Container(
        width: 92,
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: selected ? Colors.amber.withValues(alpha: 0.18) : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: selected ? Colors.amber : Colors.white12, width: selected ? 2 : 1),
        ),
        child: Column(
          children: [
            SizedBox(
              width: 52,
              height: 52,
              child: Opacity(
                opacity: unlocked ? 1 : 0.3,
                child: CustomPaint(
                    painter: PickaxePainter(game.state.pickTier, skin: skin.colors)),
              ),
            ),
            const SizedBox(height: 4),
            Text(skin.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12)),
            Text(unlocked ? (selected ? '사용 중' : '선택') : skin.condition,
                maxLines: 2,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 10, color: unlocked ? Colors.white70 : Colors.white38)),
          ],
        ),
      ),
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
