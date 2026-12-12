import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:raise_pick/core/big_number.dart';
import 'package:raise_pick/data/balance.dart';
import 'package:raise_pick/game/game_controller.dart';
import 'package:raise_pick/game/game_state.dart';

class _FakeClock {
  DateTime now = DateTime(2026, 12, 12, 9);
  DateTime call() => now;
}

GameController _game({GameState? state, _FakeClock? clock}) {
  final c = clock ?? _FakeClock();
  // 새 GameState 는 실제 시계로 lastSeen 을 찍으므로 테스트 시계에 맞춘다
  final s = (state ?? GameState())..lastSeen = c.now;
  return GameController(state: s, random: math.Random(1), now: c.call);
}

void main() {
  test('tapping breaks rocks and earns gold', () {
    final g = _game();
    final hp = g.state.rockHp;
    g.tap();
    expect(g.state.rockHp < hp, isTrue);
    for (var i = 0; i < 100 && g.state.stats.totalRocks == 0; i++) {
      g.tap();
    }
    expect(g.state.stats.totalRocks, 1);
    expect(g.state.gold > BigNumber.zero, isTrue);
  });

  test('clearing a floor advances', () {
    final g = _game();
    g.state.pickLevel = 200; // 한 방에 부수도록
    for (var i = 0; i < Balance.rocksPerFloor; i++) {
      g.tap();
    }
    expect(g.state.floor, 2);
    expect(g.state.maxFloor, 2);
  });

  test('boss timeout drops back a floor and disables auto advance', () {
    final s = GameState()
      ..floor = 10
      ..maxFloor = 10
      ..rockHp = Balance.rockHp(10);
    final g = _game(state: s);
    expect(g.bossTimeLeft, isNotNull);
    g.tick(Balance.bossTimeLimit + 1);
    expect(g.state.floor, 9);
    expect(g.state.autoAdvance, isFalse);
  });

  test('defeating boss unlocks next floor', () {
    final s = GameState()
      ..floor = 10
      ..maxFloor = 10
      ..pickLevel = 400
      ..autoAdvance = false
      ..rockHp = Balance.rockHp(10);
    final g = _game(state: s);
    g.tap();
    expect(g.state.floor, 11);
    expect(g.state.stats.bossesDefeated, 1);
  });

  test('upgrade spends gold', () {
    final g = _game();
    g.state.gold = BigNumber(1000);
    final cost = g.pickUpgradeCost;
    expect(g.upgradePick(), isTrue);
    expect(g.state.pickLevel, 1);
    expect(g.state.gold, BigNumber(1000) - cost);
    g.state.gold = BigNumber.zero;
    expect(g.upgradePick(), isFalse);
  });

  test('evolve requires level and gold', () {
    final g = _game();
    g.state.gold = BigNumber.pow(10, 30);
    expect(g.evolve(), isFalse);
    g.state.pickLevel = Balance.evolveRequiredLevel(0);
    final before = g.tapDamage;
    expect(g.evolve(), isTrue);
    expect(g.state.pickTier, 1);
    expect((g.tapDamage / before).toDouble(),
        closeTo(Balance.tierMultiplier, 0.5)); // 업적 보너스 오차 허용
  });

  test('miners unlock in order and produce dps', () {
    final g = _game();
    g.state.gold = BigNumber(1e9);
    expect(g.hireMiner(1), isFalse);
    expect(g.hireMiner(0), isTrue);
    expect(g.hireMiner(1), isTrue);
    expect(g.dps > BigNumber.zero, isTrue);
  });

  test('prestige grants runes and resets progress', () {
    final s = GameState()
      ..maxFloor = 60
      ..floor = 60
      ..pickLevel = 100
      ..gold = BigNumber(1e20);
    final g = _game(state: s);
    final runes = g.runesOnPrestige;
    expect(runes, Balance.runesForFloor(60));
    g.prestige();
    expect(g.state.runes, runes);
    expect(g.state.pickLevel, 0);
    expect(g.state.floor, 1);
    expect(g.state.gold.isZero, isTrue);
    expect(g.state.stats.prestigeCount, 1);
  });

  test('offline reward is capped and scaled', () {
    final clock = _FakeClock();
    final s = GameState()..minerLevels[0] = 10;
    final g = _game(state: s, clock: clock);
    g.markSeen();
    clock.now = clock.now.add(const Duration(hours: 20));
    final r = g.computeOfflineReward()!;
    expect(r.elapsed, const Duration(hours: 8));
    final expected = g.idleGoldPerSecond.times(8 * 3600 * 0.5);
    expect(r.gold, expected);
  });

  test('daily quests reset on new day', () {
    final clock = _FakeClock();
    final g = _game(clock: clock);
    expect(g.state.quests, hasLength(3));
    g.state.quests.first.progress = 5;
    clock.now = clock.now.add(const Duration(days: 1));
    g.refreshQuests();
    expect(g.state.quests.every((q) => q.progress == 0), isTrue);
  });

  test('save round trip', () {
    final g = _game();
    g.state
      ..gold = BigNumber.pow(10, 80)
      ..pickLevel = 33
      ..pickTier = 2
      ..runes = 7
      ..runeSkills = {'tap': 2}
      ..achievements = {'taps100'};
    g.state.minerLevels[3] = 12;
    final json = jsonDecode(jsonEncode(g.state.toJson()));
    final loaded = GameState.fromJson(json);
    expect(loaded.gold, g.state.gold);
    expect(loaded.pickLevel, 33);
    expect(loaded.pickTier, 2);
    expect(loaded.runes, 7);
    expect(loaded.runeSkill('tap'), 2);
    expect(loaded.minerLevels[3], 12);
    expect(loaded.achievements, contains('taps100'));
    expect(loaded.quests.length, g.state.quests.length);
  });
}
