import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:raise_pick/core/big_number.dart';
import 'package:raise_pick/data/balance.dart';
import 'package:raise_pick/data/content.dart';
import 'package:raise_pick/game/game_controller.dart';
import 'package:raise_pick/game/game_state.dart';
import 'package:raise_pick/game/save_service.dart';

class _Clock {
  DateTime now = DateTime(2026, 12, 14, 9); // 월요일 (주말 보너스 없음)
  DateTime call() => now;
  void advance(Duration d) => now = now.add(d);
}

GameController _game({GameState? state, _Clock? clock, int seed = 1}) {
  final c = clock ?? _Clock();
  final s = (state ?? GameState())..lastSeen = c.now;
  return GameController(state: s, random: math.Random(seed), now: c.call);
}

void main() {
  test('fast tapping fills fever, which triples tap damage then ends', () {
    final g = _game();
    final normal = g.tapDamage;
    var taps = 0;
    while (!g.feverActive && taps < 100) {
      g.tap();
      taps++;
    }
    expect(g.feverActive, isTrue);
    expect(taps, lessThanOrEqualTo((1 / feverPerTap).ceil()));
    g.state.achievements.clear(); // 도중에 달성된 업적 보너스는 빼고 비교
    expect((g.tapDamage / normal).toDouble(), closeTo(feverDamageMultiplier, 0.01));
    g.tick(feverBaseSeconds + 0.1);
    expect(g.feverActive, isFalse);
    expect(g.state.stats.fevers, 1);
  });

  test('fever gauge decays when not tapping', () {
    final g = _game();
    for (var i = 0; i < 10; i++) {
      g.tap();
    }
    final before = g.feverGauge;
    g.tick(1);
    expect(g.feverGauge, lessThan(before));
  });

  test('golden rock pays 10x', () {
    final g = _game();
    g.state.pickLevel = 300;
    g.state.rockGolden = true;
    final expected = Balance.rockGold(1).times(goldenRockGoldMultiplier * g.goldMultiplier);
    g.tap();
    expect(g.state.gold, expected);
    expect(g.state.stats.goldenRocks, 1);
  });

  test('chest appears within the max interval and can be opened once', () {
    final g = _game();
    var t = 0.0;
    while (!g.chestVisible && t < chestMaxInterval + 1) {
      g.tick(0.5);
      t += 0.5;
    }
    expect(g.chestVisible, isTrue);
    expect(g.openChest(), isNotNull);
    expect(g.chestVisible, isFalse);
    expect(g.openChest(), isNull);
    expect(g.state.stats.chestsOpened, 1);
  });

  test('chest disappears if not tapped', () {
    final g = _game();
    while (!g.chestVisible) {
      g.tick(1);
    }
    g.tick(chestVisibleSeconds + 0.1);
    expect(g.chestVisible, isFalse);
  });

  test('skills unlock by floor, run for their duration, then cool down', () {
    final clock = _Clock();
    final g = _game(clock: clock);
    final midas = skillById('midas');
    expect(g.useSkill(midas), isFalse); // 잠김
    g.state.stats.bestFloorEver = midas.unlockFloor;
    final before = g.goldMultiplier;
    expect(g.useSkill(midas), isTrue);
    expect(g.goldMultiplier, closeTo(before * midasGoldMultiplier, 1e-9));
    expect(g.useSkill(midas), isFalse); // 쿨타임
    clock.advance(midas.duration + const Duration(seconds: 1));
    expect(g.skillActive('midas'), isFalse);
    clock.advance(midas.cooldown);
    expect(g.skillReady(midas), isTrue);
  });

  test('storm skill strikes automatically', () {
    final clock = _Clock();
    final g = _game(clock: clock);
    g.state.stats.bestFloorEver = 100;
    final hp = g.state.rockHp;
    g.useSkill(skillById('storm'));
    g.tick(0.5);
    expect(g.state.rockHp < hp || g.state.stats.totalRocks > 0, isTrue);
    expect(g.state.stats.totalTaps, 0); // 자동 타격은 탭 횟수에 안 들어감
  });

  test('first boss kill always drops a relic; relics boost stats', () {
    final s = GameState()
      ..floor = 10
      ..maxFloor = 10
      ..pickLevel = 400
      ..rockHp = Balance.rockHp(10);
    final g = _game(state: s);
    final events = <GameEvent>[];
    g.events.listen(events.add);
    g.tap();
    expect(g.state.relics.length, 1);
    g.state.relics = {'hammer': 2};
    final withRelic = g.tapDamage;
    g.state.relics = {};
    expect((withRelic / g.tapDamage).toDouble(), closeTo(1.4, 1e-6));
  });

  test('daily login advances one step per day, without reset after a gap', () {
    final clock = _Clock();
    final g = _game(clock: clock);
    expect(g.loginAvailable, isTrue);
    expect(g.claimLogin(), isNotNull);
    expect(g.loginAvailable, isFalse);
    expect(g.claimLogin(), isNull);
    clock.advance(const Duration(days: 3)); // 이틀 빠짐
    expect(g.state.loginIndex, 1);
    g.claimLogin();
    expect(g.state.loginIndex, 2); // 처음으로 돌아가지 않음
  });

  test('day 7 login gives runes and a relic', () {
    final g = _game();
    g.state.loginIndex = 6;
    final claim = g.claimLogin()!;
    expect(claim.reward.kind, LoginRewardKind.runesAndRelic);
    expect(g.state.runes, 3);
    expect(claim.relic, isNotNull);
    expect(g.state.loginIndex, 0);
  });

  test('tutorial goals advance and pay out', () {
    final g = _game();
    expect(g.goal.text, tutorialGoals.first.text);
    expect(g.goalComplete, isFalse);
    for (var i = 0; i < 10; i++) {
      g.tap();
    }
    expect(g.goalComplete, isTrue);
    final gold = g.state.gold;
    g.claimGoal();
    expect(g.state.goalIndex, 1);
    expect(g.state.gold > gold, isTrue);
  });

  test('endless goal keeps its target until claimed', () {
    final s = GameState()
      ..goalIndex = tutorialGoals.length
      ..maxFloor = 23
      ..endlessGoalTarget = 30;
    final g = _game(state: s);
    expect(g.goal.target, 30);
    g.state.maxFloor = 31;
    expect(g.goalComplete, isTrue);
    g.claimGoal();
    expect(g.goal.target, 40);
  });

  test('prestige hint fires once when progress stalls', () {
    final s = GameState()
      ..floor = 55
      ..maxFloor = 55
      ..rockHp = BigNumber.pow(10, 200); // 절대 못 깨는 바위
    final g = _game(state: s);
    final hints = <PrestigeHintEvent>[];
    g.events.listen((e) {
      if (e is PrestigeHintEvent) hints.add(e);
    });
    for (var i = 0; i < 200; i++) {
      g.tick(1);
    }
    return Future.delayed(Duration.zero, () {
      expect(hints, hasLength(1));
      expect(hints.first.speedup, greaterThan(1));
      expect(g.state.prestigeHintShown, isTrue);
    });
  });

  test('weekend doubles gold', () {
    final clock = _Clock();
    final g = _game(clock: clock);
    final weekday = g.goldMultiplier;
    clock.now = DateTime(2026, 12, 19, 12); // 토요일
    expect(g.goldMultiplier, closeTo(weekday * 2, 1e-9));
  });

  test('skins unlock by condition', () {
    final g = _game();
    final candy = skinById('candy');
    expect(g.skinUnlocked(candy), isFalse);
    g.selectSkin(candy);
    expect(g.state.skin, 'tier');
    g.state.achievements = {for (var i = 0; i < 10; i++) 'a$i'};
    g.selectSkin(candy);
    expect(g.state.skin, 'candy');
  });

  test('new fields survive save and backup code', () {
    final g = _game();
    g.state
      ..relics = {'gear': 3}
      ..goalIndex = 5
      ..loginIndex = 4
      ..skin = 'bone'
      ..music = false
      ..skillReadyAt = {'storm': DateTime(2027, 1, 1)}
      ..stats.goldenRocks = 7;
    final viaJson = GameState.fromJson(jsonDecode(jsonEncode(g.state.toJson())));
    final viaCode = SaveCode.decode(SaveCode.encode(g.state))!;
    for (final s in [viaJson, viaCode]) {
      expect(s.relic('gear'), 3);
      expect(s.goalIndex, 5);
      expect(s.loginIndex, 4);
      expect(s.skin, 'bone');
      expect(s.music, isFalse);
      expect(s.skillReadyAt['storm'], DateTime(2027, 1, 1));
      expect(s.stats.goldenRocks, 7);
    }
    expect(SaveCode.decode('garbage'), isNull);
    expect(SaveCode.decode('RP1:@@@'), isNull);
  });

  test('old saves without new fields still load', () {
    final old = {
      'version': 1,
      'gold': '1.5e3',
      'pickLevel': 12,
      'stats': {'totalTaps': 99},
    };
    final s = GameState.fromJson(old);
    expect(s.pickLevel, 12);
    expect(s.relics, isEmpty);
    expect(s.goalIndex, 0);
    expect(s.sound, isTrue);
  });
}
