// 밸런스 시뮬레이션: 가상 플레이어가 초당 5번 탭하고, 매초 가장 효율 좋은
// 업그레이드를 산다. 진행 속도가 목표 범위를 벗어나면 실패한다.
//
// 실행: flutter test test/balance_simulation_test.dart
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:raise_pick/core/big_number.dart';
import 'package:raise_pick/data/balance.dart';
import 'package:raise_pick/data/content.dart';
import 'package:raise_pick/game/game_controller.dart';

const double tapsPerSecond = 5;
const double dt = 0.2;

class Sim {
  var now = DateTime(2026, 12, 12);
  late final GameController g =
      GameController(random: math.Random(7), now: () => now);
  double t = 0;

  double effectiveDps() {
    final crit = 1 + g.critChance * (g.critMultiplier - 1);
    return g.tapDamage.times(tapsPerSecond * crit).toDouble().clamp(0, 1e300) +
        g.dps.toDouble().clamp(0, 1e300);
  }

  /// 효율(증가 DPS / 비용)이 가장 좋은 구매 하나를 시도.
  bool buyBest() {
    if (g.canEvolve) return g.evolve();
    final base = effectiveDps();
    final s = g.state;
    double bestRatio = 0;
    bool Function()? best;
    BigNumber? bestCost;

    void consider(BigNumber cost, void Function() apply, void Function() undo,
        bool Function() buy) {
      apply();
      final gain = effectiveDps() - base;
      undo();
      final ratio = gain / cost.toDouble();
      if (ratio > bestRatio) {
        bestRatio = ratio;
        best = buy;
        bestCost = cost;
      }
    }

    consider(g.pickUpgradeCost, () => s.pickLevel++, () => s.pickLevel--,
        g.upgradePick);
    if (!g.critChanceMaxed) {
      consider(g.critChanceCost, () => s.critChanceLevel++,
          () => s.critChanceLevel--, g.upgradeCritChance);
    }
    consider(g.critDamageCost, () => s.critDamageLevel++,
        () => s.critDamageLevel--, g.upgradeCritDamage);
    for (var i = 0; i < Balance.miners.length; i++) {
      if (!g.minerUnlocked(i)) continue;
      consider(g.minerCost(i), () => s.minerLevels[i]++,
          () => s.minerLevels[i]--, () => g.hireMiner(i));
    }
    // 진화 레벨 직전이면 곡괭이 강화를 우선
    if (!g.isMaxTier &&
        s.pickLevel < g.evolveRequiredLevel &&
        s.pickLevel >= g.evolveRequiredLevel - 5) {
      best = g.upgradePick;
      bestCost = g.pickUpgradeCost;
    }
    if (best == null || s.gold < bestCost!) return false;
    return best!();
  }

  void run(double seconds) {
    final end = t + seconds;
    var tapAcc = 0.0;
    var buyAcc = 0.0;
    var retryAcc = 0.0;
    while (t < end) {
      t += dt;
      now = now.add(Duration(milliseconds: (dt * 1000).round()));
      tapAcc += tapsPerSecond * dt;
      while (tapAcc >= 1) {
        g.tap();
        tapAcc--;
      }
      g.tick(dt);
      buyAcc += dt;
      if (buyAcc >= 1) {
        buyAcc = 0;
        for (var i = 0; i < 50 && buyBest(); i++) {}
        // 실제 플레이어처럼: 스킬 사용, 상자 열기, 목표 보상 받기
        for (final sk in skills) {
          g.useSkill(sk);
        }
        if (g.chestVisible) g.openChest();
        if (g.goalComplete && g.goal.rewardRocks > 0) g.claimGoal();
      }
      // 보스에게 지면 60초 파밍 후 재도전
      retryAcc += dt;
      if (!g.state.autoAdvance && retryAcc >= 60) {
        retryAcc = 0;
        g.setAutoAdvance(true);
      }
    }
  }
}

void main() {
  test('first run pacing', () {
    final sim = Sim();
    final checkpoints = [1, 5, 10, 20, 30, 60, 90, 120, 180];
    final floors = <int, int>{};
    var elapsedMin = 0;
    // ignore: avoid_print
    print('분\t층\t곡괭이\t진화\tDPS(탭포함)\t골드');
    for (final m in checkpoints) {
      sim.run((m - elapsedMin) * 60.0);
      elapsedMin = m;
      final g = sim.g;
      floors[m] = g.state.maxFloor;
      // ignore: avoid_print
      print('$m\t${g.state.maxFloor}\tLv${g.state.pickLevel}\t'
          '${g.state.pickTier}\t${BigNumber(sim.effectiveDps()).format()}\t'
          '${g.state.gold.format()}');
    }
    // 목표: 10분에 15층 이상, 3시간 안에 환생 가능(50층),
    // 너무 빠르지 않게 30분에 150층 미만.
    expect(floors[10]!, greaterThanOrEqualTo(15));
    expect(floors[180]!, greaterThanOrEqualTo(Balance.prestigeMinFloor));
    expect(floors[30]!, lessThan(150));
    // 30분 이후에도 멈추지 않고 계속 내려가야 한다 (지루한 구간 방지)
    expect(floors[60]!, greaterThan(floors[30]!));
    expect(floors[120]!, greaterThan(floors[60]!));
  });

  test('second run is faster with runes', () {
    final first = Sim()..run(120 * 60);
    final runes = first.g.runesOnPrestige;
    expect(runes, greaterThan(0));
    first.g.prestige();
    final start = first.g.state.maxFloor;
    first.run(30 * 60);
    // ignore: avoid_print
    print('환생 룬 $runes개, 2회차 30분 후 ${first.g.state.maxFloor}층 (시작 $start층)');
    // 1회차는 30분에 약 50층 → 룬 덕분에 더 깊이 가야 한다
    expect(first.g.state.maxFloor, greaterThan(55));
  });
}
