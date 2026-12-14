import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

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
  /// 결제처럼 잃으면 안 되는 변화가 생겼을 때 바로 저장
  final VoidCallback onSave;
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
    required this.onSave,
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
          leading: const GlyphTile(Glyph.bolt, Pal.lamp),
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
            leading: switch (p) {
              StoreProduct.noAds => const TileIcon(Icons.block, Pal.ruby),
              StoreProduct.permanentDouble =>
                const GlyphTile(Glyph.gem, Color(0xFF7FD3E6)),
              StoreProduct.starterPack => const GlyphTile(Glyph.sack, Pal.lamp),
            },
            title: p.title,
            subtitle: p.description,
            badge: _owned(p) ? '보유' : null,
            buttonLabel: _owned(p) ? '구매 완료' : store.priceOf(p),
            enabled: !_owned(p),
            onPressed: () async {
              if (!await store.buy(context, p)) return;
              applyPurchase(game, p, restored: false);
              onSave();
            },
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => store.restore(context),
            icon: const Icon(Icons.restore, size: 18),
            label: const Text('구매 복원'),
          ),
        ),
        if (store.isMock)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text('테스트 버전: 광고와 결제는 가짜이며 실제 결제가 일어나지 않아요.',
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
        _row(Icons.ios_share, '내 곡괭이 자랑 카드', '이미지로 친구에게 공유해요', onShare),
        _row(Icons.sync_alt, '진행 상황 옮기기 (백업 코드)', '새 폰에서 이어 하기', onBackup),
        const SectionHeader('통계', icon: Icons.bar_chart),
        Slab(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
          child: Column(children: [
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
          ]),
        ),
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
          leading: const Icon(Icons.mail_outline),
          title: const Text('문의 · 버그 신고'),
          subtitle: const Text('불편한 점을 알려 주시면 다음 업데이트에 고쳐요'),
          onTap: () => _open(context, _supportUrl),
        ),
        ListTile(
          leading: const Icon(Icons.privacy_tip_outlined),
          title: const Text('개인정보처리방침'),
          onTap: () => _open(context, _privacyUrl),
        ),
        ListTile(
          title: const Text('데이터 초기화', style: TextStyle(color: Pal.ruby)),
          subtitle: const Text('모든 진행 상황이 삭제돼요'),
          onTap: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('정말 초기화할까요?'),
                content: const Text('되돌릴 수 없어요.'),
                actions: [
                  GameButton.secondary(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('취소')),
                  GameButton(
                      color: Pal.ruby,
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
          color: selected ? Pal.timber : Pal.slab,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: selected ? Pal.lamp : Pal.edge, width: 2),
          boxShadow: const [
            BoxShadow(color: Pal.edge, offset: Offset(0, 3), blurRadius: 0)
          ],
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
                    fontSize: 10, color: unlocked ? (selected ? Pal.lamp : Pal.text) : Pal.textDim)),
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

  Widget _stat(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Text(k, style: const TextStyle(fontSize: 13, color: Pal.textDim)),
          const SizedBox(width: 8),
          Expanded(
            child: LayoutBuilder(
              builder: (_, c) => Text('.' * (c.maxWidth / 4).floor(),
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: const TextStyle(fontSize: 13, color: Pal.stone)),
            ),
          ),
          const SizedBox(width: 8),
          Text(v, style: const TextStyle(fontSize: 14, color: Pal.text)),
        ]),
      );

  static const _supportUrl =
      'https://github.com/sangmin082/raise_pick/blob/main/docs/support.md';
  static const _privacyUrl =
      'https://github.com/sangmin082/raise_pick/blob/main/docs/privacy_policy.md';

  Future<void> _open(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)
        .catchError((Object _) => false);
    if (!ok) {
      messenger.showSnackBar(const SnackBar(content: Text('브라우저를 열 수 없어요')));
    }
  }

  Widget _row(IconData icon, String title, String sub, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Slab(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Row(children: [
            TileIcon(icon, Pal.lamp),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, color: Pal.text)),
                  Text(sub, style: const TextStyle(fontSize: 12, color: Pal.textDim)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Pal.textDim),
          ]),
        ),
      );
}
