import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/balance.dart';
import '../game/game_controller.dart';
import '../game/save_service.dart';
import '../services/monetization.dart';
import '../services/notifications.dart';
import '../services/sound.dart';
import 'dialogs.dart';
import 'mine_view.dart';
import 'painters.dart';
import 'panels/miner_panel.dart';
import 'panels/pick_panel.dart';
import 'panels/prestige_panel.dart';
import 'panels/quest_panel.dart';
import 'panels/shop_panel.dart';
import 'widgets.dart';

class GameScreen extends StatefulWidget {
  final GameController game;
  final SaveService saves;
  final AdService ads;
  final StoreService store;
  final SoundService sound;
  final NotificationService notifications;

  const GameScreen({
    super.key,
    required this.game,
    required this.saves,
    required this.ads,
    required this.store,
    required this.sound,
    required this.notifications,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  int _tab = 0;
  BuyMode _buyMode = BuyMode.x1;
  Timer? _autosave;
  StreamSubscription<GameEvent>? _sub;

  /// 대화상자가 겹치지 않도록 하나씩 차례로 띄운다.
  Future<void> _dialogs = Future.value();

  GameController get game => widget.game;
  SoundService get sound => widget.sound;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    sound.sfxOn = game.state.sound;
    sound.musicOn = game.state.music;
    _autosave = Timer.periodic(const Duration(seconds: 15), (_) => _save());
    _sub = game.events.listen(_onEvent);
    WidgetsBinding.instance.addPostFrameCallback((_) => _welcomeBack());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autosave?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  void _queue(Future<void> Function() show) {
    _dialogs = _dialogs.then((_) async {
      if (mounted) await show();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _save();
        sound.stopMusic();
        if (game.state.notifications) {
          widget.notifications.scheduleAway(
            offlineFullAt: game.offlineFullAt,
            loginPending: game.loginAvailable,
          );
        }
      case AppLifecycleState.inactive:
        _save();
      case AppLifecycleState.resumed:
        widget.notifications.cancelAll();
        game.pendingOffline = game.computeOfflineReward();
        game.markSeen();
        game.refreshQuests();
        sound.startMusic();
        _welcomeBack();
    }
  }

  Future<void> _save() {
    game.markSeen();
    return widget.saves.save(game.state);
  }

  void _toast(String text, {Color? color, IconData? icon}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Row(children: [
          if (icon != null) ...[Icon(icon, color: Colors.white), const SizedBox(width: 8)],
          Expanded(child: Text(text)),
        ]),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ));
  }

  void _onEvent(GameEvent e) {
    switch (e) {
      case AchievementEvent(:final achievement):
        _toast('업적 달성: ${achievement.name} (공격력 +3%)',
            color: Colors.amber.shade800, icon: Icons.emoji_events);
      case BossFailedEvent():
        sound.play(Sfx.fail);
        _toast('보스에게 졌어요! 강화하고 다시 도전하세요 (자동 진행 꺼짐)',
            color: Colors.red.shade700);
      case EvolvedEvent(:final tier):
        sound.play(Sfx.fanfare);
        _queue(() => _showEvolved(tier));
      case RelicDropEvent(:final relic, :final level):
        sound.play(Sfx.fanfare);
        _queue(() => showRelicDialog(context, relic, level));
      case PrestigeHintEvent():
        _queue(() async {
          if (await showPrestigeHint(context, game, e)) _save();
        });
      case GoalReadyEvent():
        sound.play(Sfx.coin, volume: 0.6);
      default:
        break;
    }
  }

  Future<void> _showEvolved(int tier) {
    return showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('진화 성공!', textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
                width: 140,
                height: 140,
                child: CustomPaint(painter: PickaxePainter(tier))),
            const SizedBox(height: 12),
            Text(Balance.tiers[tier].name, style: const TextStyle(fontSize: 22)),
            Text('공격력 x${Balance.tierMultiplier.toStringAsFixed(0)}'),
          ],
        ),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('좋아!')),
        ],
      ),
    );
  }

  /// 앱을 켜거나 돌아왔을 때: 오프라인 보상 → 출석 보상 순서.
  void _welcomeBack() {
    final reward = game.pendingOffline;
    if (reward != null) {
      game.pendingOffline = null;
      _queue(() => _showOffline(reward));
    }
    if (game.loginAvailable) {
      _queue(() async {
        if (!game.loginAvailable) return;
        final claim = await showLoginDialog(context, game);
        if (claim == null) return;
        sound.play(Sfx.sparkle);
        if (!claim.gold.isZero) {
          _toast('출석 보상: 골드 +${claim.gold.format()}', icon: Icons.monetization_on);
        }
        _save();
      });
    }
  }

  Future<void> _showOffline(OfflineReward reward) async {
    final choice = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('광부들이 일했어요'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${formatDuration(reward.elapsed)} 동안 캔 골드',
                style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 10),
            IconValue(AppIcons.gold, AppIcons.goldColor, reward.gold.format(),
                size: 28),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, 1), child: const Text('받기')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, 2),
              child: Text(game.state.noAds ? '2배 받기' : '광고 보고 2배')),
        ],
      ),
    );
    if (!mounted) return;
    var mult = 1.0;
    if (choice == 2 &&
        (game.state.noAds || await widget.ads.showRewarded(context, 'offline'))) {
      mult = 2;
    }
    game.claimOffline(reward, multiplier: mult);
    sound.play(Sfx.coin);
    _save();
  }

  void _claimGoal() {
    final wasIndex = game.state.goalIndex;
    final reward = game.goalReward;
    game.claimGoal();
    sound.play(Sfx.sparkle, volume: 0.7);
    if (!reward.isZero) _toast('목표 달성! 골드 +${reward.format()}', icon: Icons.flag);
    // 첫 보스를 잡고 게임에 익숙해졌을 때 한 번만 알림 허용을 묻는다
    if (wasIndex == 6 &&
        widget.notifications.supported &&
        !game.state.notificationsAsked) {
      game.state.notificationsAsked = true;
      _queue(() => _setNotifications(true, ask: true));
    }
  }

  Future<void> _setNotifications(bool on, {bool ask = false}) async {
    if (on) {
      if (ask && !await askNotifications(context)) return;
      final granted = await widget.notifications.requestPermission();
      game.update((s) => s.notifications = granted);
      if (!granted) _toast('기기 설정에서 알림을 허용해 주세요');
    } else {
      game.update((s) => s.notifications = false);
      await widget.notifications.cancelAll();
    }
    _save();
  }

  Future<void> _resetSave() async {
    await widget.saves.clear();
    game.resetAll();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ListenableBuilder(
                listenable: game, builder: (_, _) => _TopBar(game: game)),
            Expanded(
              flex: 11,
              child: MineView(
                game: game,
                sound: sound,
                onChestOpened: (r) => _save(),
              ),
            ),
            ListenableBuilder(
              listenable: game,
              builder: (_, _) => GoalBanner(game: game, onClaim: _claimGoal),
            ),
            Expanded(
              flex: 10,
              child: ListenableBuilder(
                listenable: game,
                builder: (_, _) => _panel(),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: game,
        builder: (_, _) => NavigationBar(
          height: 64,
          selectedIndex: _tab,
          onDestinationSelected: (i) {
            sound.play(Sfx.click);
            setState(() => _tab = i);
          },
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            NavigationDestination(
              icon: Badge(
                  isLabelVisible: game.canEvolve,
                  child: const Icon(Icons.hardware)),
              label: '곡괭이',
            ),
            const NavigationDestination(
                icon: Icon(Icons.engineering), label: '광부'),
            NavigationDestination(
              icon: Badge(
                  isLabelVisible: game.canPrestige,
                  child: const Icon(AppIcons.rune)),
              label: '환생·유물',
            ),
            NavigationDestination(
              icon: Badge(
                  isLabelVisible: game.state.quests
                      .any((q) => q.isComplete && !q.claimed),
                  child: const Icon(Icons.assignment)),
              label: '퀘스트',
            ),
            const NavigationDestination(
                icon: Icon(Icons.storefront), label: '상점'),
          ],
        ),
      ),
    );
  }

  Widget _panel() => switch (_tab) {
        0 => PickPanel(
            game: game,
            mode: _buyMode,
            onModeChanged: (m) => setState(() => _buyMode = m)),
        1 => MinerPanel(
            game: game,
            mode: _buyMode,
            onModeChanged: (m) => setState(() => _buyMode = m)),
        2 => PrestigePanel(game: game),
        3 => QuestPanel(game: game),
        _ => ShopPanel(
            game: game,
            ads: widget.ads,
            store: widget.store,
            onResetSave: _resetSave,
            onShare: () => showShareCard(context, game),
            onBackup: () => showBackupDialog(context, game, _save),
            onSound: (v) {
              sound.sfxOn = v;
              game.update((s) => s.sound = v);
            },
            onMusic: (v) {
              sound.setMusic(v);
              game.update((s) => s.music = v);
            },
            onNotifications: (v) => _setNotifications(v),
            notificationsSupported: widget.notifications.supported,
          ),
      };
}

class _TopBar extends StatelessWidget {
  final GameController game;
  const _TopBar({required this.game});

  @override
  Widget build(BuildContext context) {
    final s = game.state;
    final chips = <Widget>[
      if (game.isWeekend) const _Chip('주말 축제 골드 x2', Color(0xFF2E7D32)),
      if (game.boostActive)
        _Chip('x2 부스트 ${formatDuration(game.boostRemaining)}', Colors.deepOrange),
      if (game.feverActive) const _Chip('피버!', Color(0xFFE65100)),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      color: const Color(0xFF1B1410),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconValue(AppIcons.gold, AppIcons.goldColor, s.gold.format(),
                    size: 26),
                const SizedBox(height: 2),
                Row(children: [
                  IconValue(Icons.touch_app, Colors.white70,
                      '탭 ${game.tapDamage.format()}',
                      size: 13),
                  const SizedBox(width: 12),
                  IconValue(Icons.engineering, Colors.white70,
                      '초당 ${game.dps.format()}',
                      size: 13),
                ]),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (s.runes > 0)
                IconValue(AppIcons.rune, AppIcons.runeColor, '${s.runes}', size: 18),
              ...chips.map((c) => Padding(padding: const EdgeInsets.only(top: 3), child: c)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final Color color;
  const _Chip(this.text, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration:
            BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
        child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 11)),
      );
}
