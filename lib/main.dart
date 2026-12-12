import 'package:material_ui/material_ui.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'game/game_controller.dart';
import 'game/save_service.dart';
import 'services/admob.dart';
import 'services/analytics.dart';
import 'services/monetization.dart';
import 'services/notifications.dart';
import 'services/sound.dart';
import 'services/store_iap.dart';
import 'ui/game_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final analytics = DebugAnalytics();
  final saves = SaveService();
  final game = GameController(analytics: analytics);
  final saved = await saves.load();
  if (saved != null) game.loaded(saved);
  analytics.log('session_start', {
    'returning': saved != null ? 1 : 0,
    'best_floor': game.state.stats.bestFloorEver,
  });

  final sound = SoundService();
  final notifications = NotificationService();
  // 소리·알림 준비는 첫 화면을 막지 않도록 기다리지 않는다
  unawaited(sound.init());
  unawaited(notifications.init());

  // 모바일은 진짜 광고·결제, 웹(체험판)은 가짜. --dart-define=MOCK_MONETIZATION=true 로 모바일에서도 가짜 사용.
  const forceMock = bool.fromEnvironment('MOCK_MONETIZATION');
  final mobile = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  AdService ads = MockAdService();
  StoreService store = MockStoreService();
  if (mobile && !forceMock) {
    final admob = AdMobService();
    final iap = IapStoreService(
      onPurchase: (p, {required restored}) {
        applyPurchase(game, p, restored: restored);
        unawaited(saves.save(game.state));
      },
    );
    unawaited(admob.init().catchError((Object e) => debugPrint('[ads] $e')));
    unawaited(iap.init().catchError((Object e) => debugPrint('[iap] $e')));
    ads = admob;
    store = iap;
  }

  runApp(RaisePickApp(
    game: game,
    saves: saves,
    sound: sound,
    notifications: notifications,
    ads: ads,
    store: store,
  ));
}

class RaisePickApp extends StatelessWidget {
  final GameController game;
  final SaveService saves;
  final SoundService sound;
  final NotificationService notifications;
  final AdService ads;
  final StoreService store;
  const RaisePickApp({
    super.key,
    required this.game,
    required this.saves,
    required this.sound,
    required this.notifications,
    required this.ads,
    required this.store,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '곡괭이 키우기',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE08A2E),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        fontFamily: 'Jua',
      ),
      // 태블릿·PC 에서는 세로 폰 비율로 가운데 정렬
      builder: (context, child) => ColoredBox(
        color: const Color(0xFF0E0A08),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: child,
          ),
        ),
      ),
      home: GameScreen(
        game: game,
        saves: saves,
        ads: ads,
        store: store,
        sound: sound,
        notifications: notifications,
      ),
    );
  }
}
