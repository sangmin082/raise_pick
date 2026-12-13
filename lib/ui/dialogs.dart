import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'art_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../data/balance.dart';
import '../data/content.dart';
import '../game/game_controller.dart';
import '../game/save_service.dart';
import 'painters.dart';
import 'widgets.dart';

/// 7일 출석 보상. 받은 결과를 반환.
Future<LoginClaim?> showLoginDialog(BuildContext context, GameController game) {
  final current = game.state.loginIndex % 7;
  return showDialog<LoginClaim>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: const Text('출석 보상', textAlign: TextAlign.center),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < 7; i++)
                  _LoginCell(
                    day: i + 1,
                    reward: loginRewards[i],
                    state: i < current
                        ? _CellState.done
                        : i == current
                            ? _CellState.today
                            : _CellState.later,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text('오늘: ${loginRewards[current].label}',
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 4),
            const Text('하루 빠져도 처음으로 돌아가지 않아요',
                style: TextStyle(fontSize: 12, color: Colors.white60)),
          ],
        ),
      ),
      actions: [
        GameButton(
          onPressed: () => Navigator.pop(ctx, game.claimLogin()),
          child: const Text('받기'),
        ),
      ],
    ),
  );
}

enum _CellState { done, today, later }

class _LoginCell extends StatelessWidget {
  final int day;
  final LoginReward reward;
  final _CellState state;
  const _LoginCell({required this.day, required this.reward, required this.state});

  @override
  Widget build(BuildContext context) {
    final big = day == 7;
    final color = switch (state) {
      _CellState.done => Pal.edge.withValues(alpha: 0.5),
      _CellState.today => Pal.timber,
      _CellState.later => Pal.slab,
    };
    return Container(
      width: big ? 136 : 64,
      height: 70,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(
            color: state == _CellState.today ? Pal.lamp : Pal.edge, width: 2),
        boxShadow: state == _CellState.done
            ? null
            : const [BoxShadow(color: Pal.edge, offset: Offset(0, 3), blurRadius: 0)],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('$day일', style: const TextStyle(fontSize: 12)),
          SizedBox(
            height: 26,
            child: Center(
              child: state == _CellState.done
                  ? const Icon(Icons.check, color: Pal.moss)
                  : switch (reward.kind) {
                      LoginRewardKind.gold => const CoinIcon(size: 22),
                      LoginRewardKind.boost =>
                        const GlyphIcon(Glyph.bolt, size: 22),
                      LoginRewardKind.runesAndRelic =>
                        const RuneIcon(size: 22),
                    },
            ),
          ),
          Text(
            switch (reward.kind) {
              LoginRewardKind.gold => '골드',
              LoginRewardKind.boost => '${reward.amount}분',
              LoginRewardKind.runesAndRelic => '룬+유물',
            },
            style: const TextStyle(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

/// 성장이 막혔을 때 환생을 권한다. 환생하면 true.
Future<bool> showPrestigeHint(
    BuildContext context, GameController game, PrestigeHintEvent e) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(AppIcons.rune, color: AppIcons.runeColor, size: 40),
      title: const Text('더 깊이 내려가려면 환생하세요'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('지금 환생하면 고대 룬 ${e.runes}개를 얻어요.',
              textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text('공격력과 골드 x${e.speedup.toStringAsFixed(1)}',
              style: const TextStyle(fontSize: 22, color: AppIcons.runeColor)),
          const SizedBox(height: 8),
          const Text('곡괭이와 광부는 처음부터지만, 훨씬 빨리 지금 층을 넘어서요.\n유물·업적·통계는 그대로 남아요.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Pal.textDim)),
        ],
      ),
      actions: [
        GameButton.secondary(onPressed: () => Navigator.pop(ctx, false), child: const Text('조금 더 할게요')),
        GameButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('환생하기')),
      ],
    ),
  );
  if (ok == true) {
    game.prestige();
    return true;
  }
  return false;
}

Future<void> showRelicDialog(BuildContext context, RelicDef relic, int level) {
  return showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Center(
        child: Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color.lerp(Pal.slab, relic.color, 0.25),
            border: Border.all(color: Pal.edge, width: 3),
            boxShadow: const [
              BoxShadow(color: Pal.edge, offset: Offset(0, 4), blurRadius: 0)
            ],
          ),
          alignment: Alignment.center,
          child: ArtIcon(relic.id, size: 54),
        ),
      ),
      title: Text(level == 1 ? '새 유물 발견!' : '유물 강화!'),
      content: Text('${relic.name}  Lv.$level\n레벨당 ${relic.perLevel}',
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
      actions: [
        GameButton(onPressed: () => Navigator.pop(ctx), child: const Text('좋아!')),
      ],
    ),
  );
}

/// 알림 허용을 먼저 물어보고, 좋다고 하면 시스템 권한 요청으로 넘어간다.
Future<bool> askNotifications(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.notifications_active, size: 36),
      title: const Text('알림을 받을까요?'),
      content: const Text('광부들이 창고를 꽉 채웠을 때와 출석 보상이 생겼을 때만 알려드려요. (하루 최대 2번)',
          textAlign: TextAlign.center),
      actions: [
        GameButton.secondary(onPressed: () => Navigator.pop(ctx, false), child: const Text('괜찮아요')),
        GameButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('좋아요')),
      ],
    ),
  );
  return ok == true;
}

/// 내 곡괭이 자랑 카드: 이미지로 공유, 안 되면 글로 복사.
Future<void> showShareCard(BuildContext context, GameController game) {
  final key = GlobalKey();
  final s = game.state;
  final skin = skinById(s.skin);
  final text = '곡괭이 키우기: ${Balance.tiers[s.pickTier].name} +${s.pickLevel}, '
      '역대 최고 지하 ${s.stats.bestFloorEver}층, 환생 ${s.stats.prestigeCount}회!';

  Future<void> share(BuildContext ctx) async {
    final messenger = ScaffoldMessenger.of(ctx);
    try {
      final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await SharePlus.instance.share(ShareParams(
        text: text,
        files: [
          XFile.fromData(bytes!.buffer.asUint8List(),
              mimeType: 'image/png', name: 'raise_pick.png'),
        ],
        downloadFallbackEnabled: false,
      ));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      messenger.showSnackBar(const SnackBar(
          content: Text('이 환경에서는 공유를 열 수 없어서 자랑 문구를 복사했어요')));
    }
  }

  return showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      contentPadding: const EdgeInsets.all(16),
      content: RepaintBoundary(
        key: key,
        child: Container(
          width: 280,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Balance.biomeFor(s.stats.bestFloorEver).bgTop, const Color(0xFF120C08)],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('곡괭이 키우기',
                  style: TextStyle(color: Pal.lamp, fontSize: 16)),
              const SizedBox(height: 8),
              SizedBox(
                width: 140,
                height: 140,
                child: CustomPaint(painter: PickaxePainter(s.pickTier, skin: skin.colors)),
              ),
              const SizedBox(height: 6),
              Text('${Balance.tiers[s.pickTier].name} +${s.pickLevel}',
                  style: const TextStyle(color: Colors.white, fontSize: 22)),
              if (skin.colors != null)
                Text(skin.name, style: const TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 10),
              _cardStat('역대 최고', '지하 ${s.stats.bestFloorEver}층'),
              _cardStat('환생', '${s.stats.prestigeCount}회'),
              _cardStat('유물', '${s.relics.length} / ${relics.length}종'),
              _cardStat('누적 골드', s.stats.totalGoldEarned.format()),
            ],
          ),
        ),
      ),
      actions: [
        GameButton.secondary(onPressed: () => Navigator.pop(ctx), child: const Text('닫기')),
        GameButton.icon(
          onPressed: () => share(ctx),
          icon: const Icon(Icons.share),
          label: const Text('자랑하기'),
        ),
      ],
    ),
  );
}

Widget _cardStat(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(k, style: const TextStyle(color: Colors.white60, fontSize: 13)),
          const Spacer(),
          Text(v, style: const TextStyle(color: Colors.white, fontSize: 14)),
        ],
      ),
    );

/// 백업 코드 복사 / 불러오기.
Future<void> showBackupDialog(
    BuildContext context, GameController game, Future<void> Function() onLoaded) {
  final controller = TextEditingController();
  return showDialog(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        title: const Text('진행 상황 옮기기'),
        content: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('새 기기에서 이어 하려면 백업 코드를 복사해 두었다가 새 기기에 붙여넣으세요.',
                  style: TextStyle(fontSize: 13)),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: GameButton.icon(secondary: true, 
                  icon: const Icon(Icons.copy),
                  label: const Text('내 백업 코드 복사'),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: SaveCode.encode(game.state)));
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('백업 코드를 복사했어요')));
                    }
                  },
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                maxLines: 3,
                style: const TextStyle(fontSize: 12),
                decoration: const InputDecoration(
                  labelText: '다른 기기의 백업 코드 붙여넣기',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          GameButton.secondary(onPressed: () => Navigator.pop(ctx), child: const Text('닫기')),
          GameButton(
            onPressed: () async {
              final loaded = SaveCode.decode(controller.text);
              if (loaded == null) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('백업 코드가 올바르지 않아요')));
                return;
              }
              final ok = await showDialog<bool>(
                context: ctx,
                builder: (c2) => AlertDialog(
                  title: const Text('불러올까요?'),
                  content: Text('지금 진행 상황이 지워지고 백업(최고 ${loaded.stats.bestFloorEver}층, '
                      '환생 ${loaded.stats.prestigeCount}회)으로 바뀌어요.'),
                  actions: [
                    GameButton.secondary(onPressed: () => Navigator.pop(c2, false), child: const Text('취소')),
                    GameButton(onPressed: () => Navigator.pop(c2, true), child: const Text('불러오기')),
                  ],
                ),
              );
              if (ok == true) {
                game.loaded(loaded);
                await onLoaded();
                if (ctx.mounted) Navigator.pop(ctx);
              }
            },
            child: const Text('불러오기'),
          ),
        ],
      );
    },
  );
}
