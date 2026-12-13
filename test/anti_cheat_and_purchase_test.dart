import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:raise_pick/game/game_controller.dart';
import 'package:raise_pick/game/game_state.dart';
import 'package:raise_pick/services/monetization.dart';

class _Clock {
  DateTime now = DateTime(2026, 12, 14, 9);
  DateTime call() => now;
}

GameController _game(_Clock c) => GameController(
    state: GameState()..lastSeen = c.now, random: math.Random(1), now: c.call);

void main() {
  test('rolling the clock forward then back does not repeat offline reward',
      () {
    final c = _Clock();
    final g = _game(c);
    g.state.minerLevels[0] = 5; // 자동 채굴이 있어야 오프라인 보상이 생긴다
    g.markSeen();
    final real = c.now;

    c.now = real.add(const Duration(hours: 8)); // 시계를 미래로
    expect(g.computeOfflineReward(), isNotNull);
    g.markSeen();

    c.now = real.add(const Duration(hours: 1)); // 다시 되돌림
    g.markSeen();
    expect(g.state.lastSeen, real.add(const Duration(hours: 8)));
    expect(g.computeOfflineReward(), isNull);

    c.now = real.add(const Duration(hours: 9)); // 실제 시간이 지나야 다시 쌓임
    expect(g.computeOfflineReward()!.elapsed.inMinutes, 60);
  });

  test('login reward cannot be re-claimed by moving the clock back', () {
    final c = _Clock();
    final g = _game(c);
    c.now = DateTime(2026, 12, 20, 9);
    expect(g.claimLogin(), isNotNull);
    c.now = DateTime(2026, 12, 15, 9);
    expect(g.loginAvailable, isFalse);
    c.now = DateTime(2026, 12, 21, 9);
    expect(g.loginAvailable, isTrue);
  });

  test('daily quests do not reset when the clock moves back', () {
    final c = _Clock();
    final g = _game(c);
    g.refreshQuests();
    final first = g.state.quests;
    c.now = c.now.subtract(const Duration(days: 2));
    g.refreshQuests();
    expect(identical(g.state.quests, first), isTrue);
  });

  test('purchases grant items; restoring starter pack gives no boost again',
      () {
    final c = _Clock();
    final g = _game(c);
    applyPurchase(g, StoreProduct.permanentDouble, restored: false);
    expect(g.state.permanentDouble, isTrue);

    final g2 = _game(c);
    applyPurchase(g2, StoreProduct.starterPack, restored: true);
    expect(g2.state.noAds, isTrue);
    expect(g2.boostActive, isFalse);
    applyPurchase(g2, StoreProduct.starterPack, restored: false);
    expect(g2.boostActive, isTrue);
  });

  test('product ids round-trip', () {
    for (final p in StoreProduct.values) {
      expect(StoreProductInfo.fromId(p.id), p);
    }
  });
}
