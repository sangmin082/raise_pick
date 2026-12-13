import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../core/big_number.dart';
import '../data/achievements.dart';
import '../data/balance.dart';
import '../data/content.dart';
import '../services/analytics.dart';
import 'game_state.dart';

// ======================================================================= 이벤트

/// UI 에 알리는 일회성 이벤트.
sealed class GameEvent {}

class RockBrokenEvent extends GameEvent {
  final BigNumber gold;
  final bool wasBoss;
  final bool wasGolden;
  RockBrokenEvent(this.gold, this.wasBoss, this.wasGolden);
}

class RockSpawnedEvent extends GameEvent {
  final bool golden;
  final bool boss;
  RockSpawnedEvent({required this.golden, required this.boss});
}

class BossFailedEvent extends GameEvent {}

class FloorChangedEvent extends GameEvent {
  final int floor;
  FloorChangedEvent(this.floor);
}

class AchievementEvent extends GameEvent {
  final Achievement achievement;
  AchievementEvent(this.achievement);
}

class EvolvedEvent extends GameEvent {
  final int tier;
  EvolvedEvent(this.tier);
}

class FeverEvent extends GameEvent {
  final bool started;
  FeverEvent(this.started);
}

/// 곡괭이 폭풍 스킬의 자동 타격 한 번.
class AutoStrikeEvent extends GameEvent {
  final BigNumber damage;
  final bool crit;
  AutoStrikeEvent(this.damage, this.crit);
}

class SkillUsedEvent extends GameEvent {
  final SkillDef skill;
  SkillUsedEvent(this.skill);
}

class ChestSpawnedEvent extends GameEvent {}

class RelicDropEvent extends GameEvent {
  final RelicDef relic;
  final int level;
  RelicDropEvent(this.relic, this.level);
}

class GoalReadyEvent extends GameEvent {
  final GoalDef goal;
  GoalReadyEvent(this.goal);
}

class PrestigeHintEvent extends GameEvent {
  final int runes;
  final double speedup;
  PrestigeHintEvent(this.runes, this.speedup);
}

// ======================================================================= 결과 값

class TapResult {
  final BigNumber damage;
  final bool crit;
  const TapResult(this.damage, this.crit);
}

class OfflineReward {
  final Duration elapsed;
  final BigNumber gold;
  const OfflineReward(this.elapsed, this.gold);
}

enum ChestRewardKind { gold, fever, boost }

class ChestReward {
  final ChestRewardKind kind;
  final BigNumber gold;
  const ChestReward(this.kind, [this.gold = BigNumber.zero]);

  String get label => switch (kind) {
        ChestRewardKind.gold => '골드 +${gold.format()}',
        ChestRewardKind.fever => '피버 발동!',
        ChestRewardKind.boost => '2배 부스트 +3분',
      };
}

class LoginClaim {
  final LoginReward reward;
  final BigNumber gold;
  final RelicDef? relic;
  const LoginClaim(this.reward, this.gold, this.relic);
}

/// 게임 규칙을 모두 담당. UI 와 독립적이라 테스트·시뮬레이션에서 그대로 쓴다.
class GameController extends ChangeNotifier {
  GameState state;
  final math.Random _random;
  final DateTime Function() _now;
  final Analytics analytics;
  final Leaderboard leaderboard;

  final StreamController<GameEvent> _events = StreamController.broadcast();
  Stream<GameEvent> get events => _events.stream;

  /// 보스 남은 시간(초). 보스 층이 아니면 null.
  double? bossTimeLeft;

  /// 다음 화면 갱신에서 보여줄 오프라인 보상.
  OfflineReward? pendingOffline;

  // 일시적인 상태 (저장하지 않음)
  double feverGauge = 0; // 0..1
  double feverTimeLeft = 0; // > 0 이면 피버 중
  double chestTimeLeft = 0; // > 0 이면 상자가 화면에 있음
  double _chestCountdown = 0;
  double _stormAccumulator = 0;
  double _secondsSinceProgress = 0;
  int _bossFailStreak = 0;
  double _notifyAccum = 0;
  int _goalNotifiedFor = -1;

  GameController({
    GameState? state,
    math.Random? random,
    DateTime Function()? now,
    this.analytics = const NoAnalytics(),
    this.leaderboard = const NoLeaderboard(),
  })  : state = state ?? GameState(),
        _random = random ?? math.Random(),
        _now = now ?? DateTime.now {
    _resetBossTimer();
    _scheduleChest();
    refreshQuests();
  }

  @override
  void dispose() {
    _events.close();
    super.dispose();
  }

  void _emit(GameEvent e) {
    if (!_events.isClosed) _events.add(e);
  }

  DateTime get now => _now();

  // ================================================================ 배율

  bool get boostActive =>
      state.boostUntil != null && state.boostUntil!.isAfter(_now());

  Duration get boostRemaining =>
      boostActive ? state.boostUntil!.difference(_now()) : Duration.zero;

  bool get isWeekend => _now().weekday >= DateTime.saturday;
  bool get feverActive => feverTimeLeft > 0;

  double get _heldRuneMultiplier => 1 + Balance.runeHeldBonus * state.runes;

  double get achievementMultiplier =>
      1 + Balance.achievementBonus * state.achievements.length;

  /// 영구 배율 (룬·업적·구매).
  double get _permanentMultiplier {
    var m = _heldRuneMultiplier * achievementMultiplier;
    if (state.permanentDouble) m *= 2;
    return m;
  }

  double get _boostFactor => boostActive ? Balance.adBoostMultiplier : 1;

  BigNumber get tapDamage {
    var m = (1 + 0.5 * state.runeSkill('tap')) *
        (1 + 0.2 * state.relic('hammer')) *
        _permanentMultiplier *
        _boostFactor;
    if (feverActive) m *= feverDamageMultiplier;
    return Balance.pickBaseDamage(state.pickLevel) *
        Balance.tierDamageMultiplier(state.pickTier) *
        BigNumber(m);
  }

  BigNumber _dps({required bool temporary}) {
    var total = BigNumber.zero;
    for (var i = 0; i < state.minerLevels.length; i++) {
      total += Balance.minerDps(i, state.minerLevels[i]);
    }
    var m = (1 + 0.5 * state.runeSkill('dps')) *
        (1 + 0.2 * state.relic('lamp')) *
        _permanentMultiplier;
    if (temporary) {
      m *= _boostFactor;
      if (skillActive('rally')) m *= rallyDpsMultiplier;
    }
    return total.times(m);
  }

  BigNumber get dps => _dps(temporary: true);

  double get _baseGoldMultiplier {
    var m = (1 + 0.25 * state.runeSkill('gold')) *
        (1 + 0.1 * state.relic('tooth')) *
        _heldRuneMultiplier;
    if (state.permanentDouble) m *= 2;
    if (isWeekend) m *= 2;
    return m;
  }

  double get goldMultiplier {
    var m = _baseGoldMultiplier * _boostFactor;
    if (skillActive('midas')) m *= midasGoldMultiplier;
    return m;
  }

  double get critChance => math.min(0.9,
      Balance.critChance(state.critChanceLevel) + 0.01 * state.relic('eye'));
  double get critMultiplier =>
      Balance.critMultiplier(state.critDamageLevel) + 0.2 * state.relic('fist');

  double get bossTimeLimit =>
      Balance.bossTimeLimit +
      5 * state.runeSkill('boss') +
      2 * state.relic('hourglass');

  double get goldenRockChance =>
      goldenRockBaseChance + 0.005 * state.relic('clover');

  double get feverDuration => feverBaseSeconds + state.relic('ember');

  BigNumber get rockMaxHp => Balance.rockHp(state.floor);
  BigNumber get rockGold {
    var g = Balance.rockGold(state.floor).times(goldMultiplier);
    if (state.rockGolden) g = g.times(goldenRockGoldMultiplier);
    return g;
  }

  bool get onBossFloor => Balance.isBossFloor(state.floor);
  int get rocksNeeded => onBossFloor ? 1 : Balance.rocksPerFloor;

  // ================================================================ 채굴

  TapResult tap() {
    final result = _strike();
    state.stats.totalTaps++;
    _questProgress(QuestType.taps);
    if (!feverActive) {
      feverGauge += feverPerTap;
      if (feverGauge >= 1) _startFever();
    }
    notifyListeners();
    return result;
  }

  TapResult _strike() {
    final crit = _random.nextDouble() < critChance;
    var dmg = tapDamage;
    if (crit) {
      dmg = dmg.times(critMultiplier);
      state.stats.totalCrits++;
      _questProgress(QuestType.crits);
    }
    _applyDamage(dmg);
    return TapResult(dmg, crit);
  }

  void _startFever() {
    feverGauge = 1;
    feverTimeLeft = feverDuration;
    state.stats.fevers++;
    _emit(FeverEvent(true));
    _checkAchievements();
  }

  /// 매 프레임 호출. [dt] 초 만큼 시간을 흘린다.
  ///
  /// 매 프레임 UI 전체를 다시 그리지 않도록 알림은 0.1초에 한 번만 보낸다.
  /// (채굴 화면은 자체 Ticker 로 매 프레임 상태를 직접 읽는다.)
  void tick(double dt) {
    final d = dps;
    if (!d.isZero) _applyDamage(d.times(dt));

    if (bossTimeLeft != null) {
      bossTimeLeft = bossTimeLeft! - dt;
      if (bossTimeLeft! <= 0) _failBoss();
    }

    // 피버
    if (feverActive) {
      feverTimeLeft -= dt;
      feverGauge = (feverTimeLeft / feverDuration).clamp(0.0, 1.0);
      if (feverTimeLeft <= 0) {
        feverTimeLeft = 0;
        feverGauge = 0;
        _emit(FeverEvent(false));
      }
    } else {
      feverGauge = math.max(0, feverGauge - feverDecayPerSecond * dt);
    }

    // 곡괭이 폭풍
    if (skillActive('storm')) {
      _stormAccumulator += stormTapsPerSecond * dt;
      while (_stormAccumulator >= 1) {
        _stormAccumulator -= 1;
        final r = _strike();
        _emit(AutoStrikeEvent(r.damage, r.crit));
      }
    } else {
      _stormAccumulator = 0;
    }

    // 보물 상자
    if (chestTimeLeft > 0) {
      chestTimeLeft -= dt;
      if (chestTimeLeft <= 0) {
        chestTimeLeft = 0;
        _scheduleChest();
      }
    } else {
      _chestCountdown -= dt;
      if (_chestCountdown <= 0) {
        chestTimeLeft = chestVisibleSeconds;
        _emit(ChestSpawnedEvent());
      }
    }

    // 환생 안내
    _secondsSinceProgress += dt;
    _maybeHintPrestige();

    _notifyAccum += dt;
    if (_notifyAccum >= 0.1) {
      _notifyAccum = 0;
      _checkGoalReady();
      notifyListeners();
    }
  }

  void _applyDamage(BigNumber dmg) {
    state.rockHp = (state.rockHp - dmg).clampMinZero();
    if (state.rockHp.isZero) _breakRock();
  }

  void _breakRock() {
    final wasBoss = onBossFloor;
    final wasGolden = state.rockGolden;
    final gold = rockGold;
    _earnGold(gold);
    state.stats.totalRocks++;
    if (wasGolden) state.stats.goldenRocks++;
    _questProgress(QuestType.rocks);
    state.rocksBrokenOnFloor++;
    _emit(RockBrokenEvent(gold, wasBoss, wasGolden));

    if (wasBoss) {
      state.stats.bossesDefeated++;
      _bossFailStreak = 0;
      _questProgress(QuestType.bosses);
      if (state.stats.bossesDefeated == 1 ||
          _random.nextDouble() < relicDropChance) {
        _grantRandomRelic();
      }
    }

    if (state.rocksBrokenOnFloor >= rocksNeeded &&
        state.floor == state.maxFloor) {
      _unlockNextFloor();
      if (state.autoAdvance || wasBoss) {
        _setFloor(state.maxFloor);
        _checkAchievements();
        return;
      }
    } else if (wasBoss) {
      _resetBossTimer();
    }
    _spawnRock();
    _checkAchievements();
  }

  void _unlockNextFloor() {
    state.maxFloor = state.floor + 1;
    _secondsSinceProgress = 0;
    if (state.maxFloor > state.stats.bestFloorEver) {
      state.stats.bestFloorEver = state.maxFloor;
      leaderboard.submit('best_floor', state.stats.bestFloorEver);
    }
    if (state.maxFloor % 10 == 0) {
      analytics.log('floor_reached', {
        'floor': state.maxFloor,
        'prestige_count': state.stats.prestigeCount,
      });
    }
  }

  void _spawnRock() {
    state.rockHp = rockMaxHp;
    state.rockGolden =
        !onBossFloor && _random.nextDouble() < goldenRockChance;
    _emit(RockSpawnedEvent(golden: state.rockGolden, boss: onBossFloor));
  }

  void _failBoss() {
    state.autoAdvance = false;
    _bossFailStreak++;
    analytics.log('boss_failed', {'floor': state.floor});
    _emit(BossFailedEvent());
    _setFloor(math.max(1, state.floor - 1));
  }

  void _setFloor(int floor) {
    state.floor = floor.clamp(1, state.maxFloor);
    state.rocksBrokenOnFloor = 0;
    _spawnRock();
    _resetBossTimer();
    _emit(FloorChangedEvent(state.floor));
  }

  void _resetBossTimer() {
    // 이미 깬 보스 층(농사용)에서는 시간 제한 없음
    bossTimeLeft =
        onBossFloor && state.floor == state.maxFloor ? bossTimeLimit : null;
  }

  bool get canGoUp => state.floor < state.maxFloor;
  bool get canGoDown => state.floor > 1;

  void goUp() {
    if (!canGoUp) return;
    _setFloor(state.floor + 1);
    notifyListeners();
  }

  void goDown() {
    if (!canGoDown) return;
    _setFloor(state.floor - 1);
    notifyListeners();
  }

  void setAutoAdvance(bool value) {
    state.autoAdvance = value;
    if (value && canGoUp) _setFloor(state.maxFloor);
    notifyListeners();
  }

  void _earnGold(BigNumber amount) {
    state.gold += amount;
    state.stats.totalGoldEarned += amount;
  }

  /// 지금 층 바위 [rocks] 개 분량의 골드 (보상 계산용, 일시 배율 제외).
  BigNumber rocksWorthOfGold(num rocks) =>
      Balance.rockGold(math.max(1, state.maxFloor - 1))
          .times(rocks * _baseGoldMultiplier);

  // ================================================================ 보물 상자

  void _scheduleChest() {
    final span = chestMaxInterval - chestMinInterval;
    _chestCountdown = (chestMinInterval + _random.nextDouble() * span) *
        (1 - 0.05 * state.relic('map'));
  }

  bool get chestVisible => chestTimeLeft > 0;

  ChestReward? openChest() {
    if (!chestVisible) return null;
    chestTimeLeft = 0;
    _scheduleChest();
    state.stats.chestsOpened++;
    final roll = _random.nextDouble();
    late ChestReward reward;
    if (roll < 0.6) {
      final gold = rocksWorthOfGold(30);
      _earnGold(gold);
      reward = ChestReward(ChestRewardKind.gold, gold);
    } else if (roll < 0.85 && !feverActive) {
      _startFever();
      reward = const ChestReward(ChestRewardKind.fever);
    } else {
      _addBoost(const Duration(minutes: 3));
      reward = const ChestReward(ChestRewardKind.boost);
    }
    analytics.log('chest_opened', {'reward': reward.kind.name});
    _checkAchievements();
    notifyListeners();
    return reward;
  }

  // ================================================================ 스킬

  bool skillUnlocked(SkillDef s) => state.stats.bestFloorEver >= s.unlockFloor;

  bool skillActive(String id) {
    final until = state.skillActiveUntil[id];
    return until != null && until.isAfter(_now());
  }

  Duration skillActiveLeft(String id) {
    final until = state.skillActiveUntil[id];
    if (until == null) return Duration.zero;
    final d = until.difference(_now());
    return d.isNegative ? Duration.zero : d;
  }

  Duration skillCooldownLeft(String id) {
    final ready = state.skillReadyAt[id];
    if (ready == null) return Duration.zero;
    final d = ready.difference(_now());
    return d.isNegative ? Duration.zero : d;
  }

  Duration skillCooldown(SkillDef s) =>
      s.cooldown * (1 - 0.04 * state.relic('gear'));

  bool skillReady(SkillDef s) =>
      skillUnlocked(s) && skillCooldownLeft(s.id) == Duration.zero;

  bool useSkill(SkillDef s) {
    if (!skillReady(s)) return false;
    final t = _now();
    state.skillActiveUntil[s.id] = t.add(s.duration);
    state.skillReadyAt[s.id] = t.add(skillCooldown(s));
    state.stats.skillsUsed++;
    analytics.log('skill_used', {'skill': s.id});
    _emit(SkillUsedEvent(s));
    notifyListeners();
    return true;
  }

  // ================================================================ 구매

  bool _spend(BigNumber cost) {
    if (state.gold < cost) return false;
    state.gold = (state.gold - cost).clampMinZero();
    state.stats.upgradesBought++;
    _questProgress(QuestType.upgrades);
    return true;
  }

  BigNumber get pickUpgradeCost => Balance.pickUpgradeCost(state.pickLevel);

  bool upgradePick() {
    if (!_spend(pickUpgradeCost)) return false;
    state.pickLevel++;
    _afterPurchase();
    return true;
  }

  bool get critChanceMaxed =>
      state.critChanceLevel >= Balance.critChanceMaxLevel;
  BigNumber get critChanceCost => Balance.critChanceCost(state.critChanceLevel);
  BigNumber get critDamageCost => Balance.critDamageCost(state.critDamageLevel);

  bool upgradeCritChance() {
    if (critChanceMaxed || !_spend(critChanceCost)) return false;
    state.critChanceLevel++;
    _afterPurchase();
    return true;
  }

  bool upgradeCritDamage() {
    if (!_spend(critDamageCost)) return false;
    state.critDamageLevel++;
    _afterPurchase();
    return true;
  }

  bool get isMaxTier => state.pickTier >= Balance.tiers.length - 1;
  int get evolveRequiredLevel => Balance.evolveRequiredLevel(state.pickTier);
  BigNumber get evolveCost => Balance.evolveCost(state.pickTier);
  bool get canEvolve =>
      !isMaxTier &&
      state.pickLevel >= evolveRequiredLevel &&
      state.gold >= evolveCost;

  bool evolve() {
    if (!canEvolve || !_spend(evolveCost)) return false;
    state.pickTier++;
    analytics.log('evolve', {'tier': state.pickTier});
    _emit(EvolvedEvent(state.pickTier));
    _afterPurchase();
    return true;
  }

  BigNumber minerCost(int i) => Balance.minerCost(i, state.minerLevels[i]);
  bool minerUnlocked(int i) => Balance.minerUnlocked(i, state.minerLevels);

  bool hireMiner(int i) {
    if (!minerUnlocked(i) || !_spend(minerCost(i))) return false;
    state.minerLevels[i]++;
    _afterPurchase();
    return true;
  }

  void _afterPurchase() {
    _checkAchievements();
    notifyListeners();
  }

  // ================================================================ 환생

  int get runesOnPrestige {
    final base = Balance.runesForFloor(state.maxFloor);
    if (base == 0) return 0;
    return (base * (1 + 0.05 * state.relic('runestone'))).floor();
  }

  bool get canPrestige => runesOnPrestige > 0;

  /// 환생하면 보유 룬 보너스가 몇 배가 되는지.
  double get prestigeSpeedup =>
      (1 + Balance.runeHeldBonus * (state.runes + runesOnPrestige)) /
      _heldRuneMultiplier;

  void _maybeHintPrestige() {
    if (state.prestigeHintShown || !canPrestige) return;
    if (_secondsSinceProgress < 90 && _bossFailStreak < 2) return;
    state.prestigeHintShown = true;
    _emit(PrestigeHintEvent(runesOnPrestige, prestigeSpeedup));
  }

  void prestige() {
    if (!canPrestige) return;
    final s = state;
    final gained = runesOnPrestige;
    analytics.log('prestige', {
      'max_floor': s.maxFloor,
      'runes': gained,
      'count': s.stats.prestigeCount + 1,
    });
    s.runes += gained;
    s.stats.prestigeCount++;
    leaderboard.submit('prestige_count', s.stats.prestigeCount);
    s.gold = BigNumber.zero;
    s.pickLevel = 0;
    s.pickTier = 0;
    s.critChanceLevel = 0;
    s.critDamageLevel = 0;
    s.minerLevels = List.filled(Balance.miners.length, 0);
    final start = 1 + 5 * s.runeSkill('start');
    s.maxFloor = start;
    s.autoAdvance = true;
    s.prestigeHintShown = false;
    if (s.goalIndex >= tutorialGoals.length) {
      s.endlessGoalTarget = nextEndlessTarget(start);
    }
    _secondsSinceProgress = 0;
    _bossFailStreak = 0;
    _setFloor(start);
    _checkAchievements();
    notifyListeners();
  }

  int runeSkillCost(RuneSkill skill) =>
      Balance.runeSkillCost(skill, state.runeSkill(skill.id));

  bool runeSkillMaxed(RuneSkill skill) =>
      state.runeSkill(skill.id) >= skill.maxLevel;

  bool buyRuneSkill(RuneSkill skill) {
    if (runeSkillMaxed(skill)) return false;
    final cost = runeSkillCost(skill);
    if (state.runes < cost) return false;
    state.runes -= cost;
    state.runeSkills[skill.id] = state.runeSkill(skill.id) + 1;
    if (skill.id == 'boss' && bossTimeLeft != null) {
      bossTimeLeft = bossTimeLeft! + 5;
    }
    notifyListeners();
    return true;
  }

  // ================================================================ 유물

  RelicDef? _grantRandomRelic() {
    final candidates =
        relics.where((r) => state.relic(r.id) < relicMaxLevel).toList();
    if (candidates.isEmpty) return null;
    final r = candidates[_random.nextInt(candidates.length)];
    final level = state.relic(r.id) + 1;
    state.relics[r.id] = level;
    analytics.log('relic_drop', {'relic': r.id, 'level': level});
    _emit(RelicDropEvent(r, level));
    return r;
  }

  // ================================================================ 목표

  GoalDef get goal => currentGoal(state);
  int get goalProgress => math.min(goal.progress(state), goal.target);
  bool get goalComplete => goal.progress(state) >= goal.target;
  bool get inTutorial => state.goalIndex < tutorialGoals.length;

  BigNumber get goalReward => goal.rewardRocks == 0
      ? BigNumber.zero
      : BigNumber.max(BigNumber(10), rocksWorthOfGold(goal.rewardRocks));

  void _checkGoalReady() {
    final key = state.goalIndex * 100000 + state.endlessGoalTarget;
    if (_goalNotifiedFor != key && goalComplete) {
      _goalNotifiedFor = key;
      _emit(GoalReadyEvent(goal));
    }
  }

  /// 목표 보상 받기. 보상이 골드가 아니면(첫 환생) 유물을 준다.
  RelicDef? claimGoal() {
    if (!goalComplete) return null;
    final g = goal;
    RelicDef? relic;
    if (g.rewardRocks == 0) {
      relic = _grantRandomRelic();
    } else {
      _earnGold(goalReward);
    }
    analytics.log('goal_claimed', {
      'index': state.goalIndex,
      'tutorial': inTutorial ? 1 : 0,
    });
    if (inTutorial) {
      state.goalIndex++;
      if (!inTutorial) {
        state.endlessGoalTarget = nextEndlessTarget(state.maxFloor);
      }
    } else {
      state.endlessGoalTarget = nextEndlessTarget(state.maxFloor);
    }
    notifyListeners();
    return relic;
  }

  // ================================================================ 업적

  void _checkAchievements() {
    for (final a in achievements) {
      if (!state.achievements.contains(a.id) && a.isMet(state)) {
        state.achievements.add(a.id);
        _emit(AchievementEvent(a));
      }
    }
  }

  // ================================================================ 일일 퀘스트·출석

  static String dateKey(DateTime t) =>
      '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

  /// 날짜가 바뀌었으면 퀘스트 3개를 새로 뽑는다.
  void refreshQuests() {
    final today = dateKey(_now());
    // 시계를 되돌려도 이미 지난 날짜의 퀘스트가 다시 열리지 않도록 '앞으로' 바뀐 경우만 갱신
    if (today.compareTo(state.questDate) <= 0 && state.quests.isNotEmpty) return;
    final rng = math.Random(today.hashCode);
    final types = [...QuestType.values]..shuffle(rng);
    final scale = 1 + state.stats.prestigeCount * 0.2;
    int target(QuestType t) => switch (t) {
          QuestType.taps => (500 * scale).round(),
          QuestType.rocks => (150 * scale).round(),
          QuestType.upgrades => (30 * scale).round(),
          QuestType.bosses => (3 * scale).round(),
          QuestType.crits => (60 * scale).round(),
        };
    state.questDate = today;
    state.quests = [for (final t in types.take(3)) Quest(t, target(t))];
  }

  void _questProgress(QuestType type, [int amount = 1]) {
    for (final q in state.quests) {
      if (q.type == type && !q.isComplete) q.progress += amount;
    }
  }

  /// 퀘스트 보상: 현재 최고 층 바위 60개 분량의 골드.
  BigNumber get questReward => rocksWorthOfGold(60);

  bool claimQuest(Quest q) {
    if (!q.isComplete || q.claimed) return false;
    q.claimed = true;
    _earnGold(questReward);
    notifyListeners();
    return true;
  }

  /// 오늘 출석 보상을 아직 안 받았는지. 빠진 날이 있어도 처음으로 돌아가지 않고
  /// 다음 칸부터 이어서 받는다.
  // 날짜 문자열(yyyy-mm-dd)은 사전순 = 시간순. 시계를 되돌려 다시 받는 것을 막는다.
  bool get loginAvailable =>
      dateKey(_now()).compareTo(state.lastLoginDate) > 0;

  LoginReward get nextLoginReward => loginRewards[state.loginIndex % 7];

  LoginClaim? claimLogin() {
    if (!loginAvailable) return null;
    final reward = nextLoginReward;
    var gold = BigNumber.zero;
    RelicDef? relic;
    switch (reward.kind) {
      case LoginRewardKind.gold:
        gold = BigNumber.max(BigNumber(50), rocksWorthOfGold(reward.amount));
        _earnGold(gold);
      case LoginRewardKind.boost:
        _addBoost(Duration(minutes: reward.amount));
      case LoginRewardKind.runesAndRelic:
        state.runes += reward.amount;
        relic = _grantRandomRelic();
    }
    analytics.log('login_reward', {'day': state.loginIndex + 1});
    state.loginIndex = (state.loginIndex + 1) % 7;
    state.lastLoginDate = dateKey(_now());
    state.stats.loginDays++;
    notifyListeners();
    return LoginClaim(reward, gold, relic);
  }

  // ================================================================ 부스트·오프라인

  void _addBoost(Duration d) {
    final base = boostActive ? state.boostUntil! : _now();
    var until = base.add(d);
    final cap = _now().add(const Duration(hours: 4));
    if (until.isAfter(cap)) until = cap;
    state.boostUntil = until;
  }

  void activateBoost() {
    _addBoost(Balance.adBoostDuration);
    notifyListeners();
  }

  double get offlineCapHours =>
      Balance.offlineBaseHours + state.runeSkill('offline');
  double get offlineEfficiency =>
      Balance.offlineBaseEfficiency +
      0.05 * state.runeSkill('offline') +
      0.03 * state.relic('pillow');

  /// 현재 층에서 자동 채굴로 초당 버는 골드 (부스트·스킬 제외).
  BigNumber get idleGoldPerSecond {
    final farmFloor = onBossFloor ? math.max(1, state.floor - 1) : state.floor;
    final d = _dps(temporary: false);
    if (d.isZero) return BigNumber.zero;
    var rocksPerSec = (d / Balance.rockHp(farmFloor)).toDouble();
    rocksPerSec = math.min(rocksPerSec, 10); // 초당 최대 10개
    return Balance.rockGold(farmFloor).times(rocksPerSec * _baseGoldMultiplier);
  }

  /// 오프라인 보상이 꽉 차는 시각 (알림 예약용).
  DateTime get offlineFullAt =>
      state.lastSeen.add(Duration(minutes: (offlineCapHours * 60).round()));

  /// 앱을 켰을 때 마지막 접속 이후 시간으로 오프라인 보상을 계산한다.
  OfflineReward? computeOfflineReward() {
    final now = _now();
    var elapsed = now.difference(state.lastSeen);
    if (elapsed.inSeconds < 60) return null;
    final cap = Duration(minutes: (offlineCapHours * 60).round());
    if (elapsed > cap) elapsed = cap;
    final gold = idleGoldPerSecond.times(elapsed.inSeconds * offlineEfficiency);
    if (gold.isZero) return null;
    return OfflineReward(elapsed, gold);
  }

  void claimOffline(OfflineReward reward, {double multiplier = 1}) {
    _earnGold(reward.gold.times(multiplier));
    pendingOffline = null;
    notifyListeners();
  }

  /// 마지막 접속 시각은 앞으로만 움직인다. 기기 시계를 미래로 돌려 보상을 받은 뒤
  /// 되돌려도, 실제 시간이 그 시각을 지나기 전까지는 오프라인 보상이 다시 쌓이지 않는다.
  void markSeen() {
    final now = _now();
    if (now.isAfter(state.lastSeen)) state.lastSeen = now;
  }

  // ================================================================ 설정·기타

  void update(void Function(GameState s) change) {
    change(state);
    notifyListeners();
  }

  void setPurchased({bool? noAds, bool? permanentDouble}) {
    if (noAds != null) state.noAds = noAds;
    if (permanentDouble != null) state.permanentDouble = permanentDouble;
    notifyListeners();
  }

  bool skinUnlocked(SkinDef s) => s.unlocked(state);

  void selectSkin(SkinDef s) {
    if (!skinUnlocked(s)) return;
    state.skin = s.id;
    notifyListeners();
  }

  /// 저장 데이터를 불러온 뒤 호출.
  void loaded(GameState s) {
    state = s;
    if (state.rockHp > rockMaxHp || state.rockHp.isZero) {
      state.rockHp = rockMaxHp;
    }
    if (!inTutorial && state.endlessGoalTarget == 0) {
      state.endlessGoalTarget = nextEndlessTarget(state.maxFloor);
    }
    feverGauge = 0;
    feverTimeLeft = 0;
    chestTimeLeft = 0;
    _scheduleChest();
    _resetBossTimer();
    refreshQuests();
    pendingOffline = computeOfflineReward();
    markSeen();
    _checkAchievements();
    notifyListeners();
  }

  void resetAll() {
    state = GameState();
    feverGauge = 0;
    feverTimeLeft = 0;
    chestTimeLeft = 0;
    _scheduleChest();
    _resetBossTimer();
    refreshQuests();
    notifyListeners();
  }
}
