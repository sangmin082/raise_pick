import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/balance.dart';
import '../game/game_controller.dart';
import '../game/save_service.dart';
import '../services/monetization.dart';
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

  const GameScreen({
    super.key,
    required this.game,
    required this.saves,
    required this.ads,
    required this.store,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  int _tab = 0;
  BuyMode _buyMode = BuyMode.x1;
  Timer? _autosave;
  StreamSubscription<GameEvent>? _sub;

  GameController get game => widget.game;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _autosave = Timer.periodic(const Duration(seconds: 15), (_) => _save());
    _sub = game.events.listen(_onEvent);
    WidgetsBinding.instance.addPostFrameCallback((_) => _showOfflineIfAny());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autosave?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _save();
      case AppLifecycleState.resumed:
        game.pendingOffline = game.computeOfflineReward();
        game.markSeen();
        game.refreshQuests();
        _showOfflineIfAny();
    }
  }

  Future<void> _save() {
    game.markSeen();
    return widget.saves.save(game.state);
  }

  void _toast(String text, {Color? color}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(text),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ));
  }

  void _onEvent(GameEvent e) {
    switch (e) {
      case AchievementEvent(:final achievement):
        _toast('업적 달성: ${achievement.name} (공격력 +3%)',
            color: Colors.amber.shade800);
      case BossFailedEvent():
        _toast('보스에게 졌어요! 강화하고 다시 도전하세요 (자동 진행 꺼짐)',
            color: Colors.red.shade700);
      case EvolvedEvent(:final tier):
        _showEvolved(tier);
      case RockBrokenEvent():
      case FloorChangedEvent():
        break;
    }
  }

  void _showEvolved(int tier) {
    showDialog(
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
            Text(Balance.tiers[tier].name,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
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

  Future<void> _showOfflineIfAny() async {
    final reward = game.pendingOffline;
    if (reward == null || !mounted) return;
    game.pendingOffline = null;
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
            Expanded(flex: 11, child: MineView(game: game)),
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
          onDestinationSelected: (i) => setState(() => _tab = i),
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
              label: '환생',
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
            onResetSave: _resetSave),
      };
}

class _TopBar extends StatelessWidget {
  final GameController game;
  const _TopBar({required this.game});

  @override
  Widget build(BuildContext context) {
    final s = game.state;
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
          if (game.boostActive)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                  color: Colors.deepOrange,
                  borderRadius: BorderRadius.circular(10)),
              child: Text('x2 부스트 ${formatDuration(game.boostRemaining)}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
            ),
          if (s.runes > 0)
            IconValue(AppIcons.rune, AppIcons.runeColor, '${s.runes}',
                size: 18),
        ],
      ),
    );
  }
}
