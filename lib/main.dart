import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'game/game_controller.dart';
import 'game/save_service.dart';
import 'services/monetization.dart';
import 'ui/game_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final saves = SaveService();
  final game = GameController();
  final saved = await saves.load();
  if (saved != null) game.loaded(saved);

  runApp(RaisePickApp(game: game, saves: saves));
}

class RaisePickApp extends StatelessWidget {
  final GameController game;
  final SaveService saves;
  const RaisePickApp({super.key, required this.game, required this.saves});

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
        ads: MockAdService(),
        store: MockStoreService(),
      ),
    );
  }
}
