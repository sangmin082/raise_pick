import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../core/big_number.dart';
import '../data/achievements.dart';
import '../data/balance.dart';
import 'game_state.dart';

/// UI 에 알리는 일회성 이벤트.
sealed class GameEvent {}

class RockBrokenEvent extends GameEvent {
  final BigNumber gold;
  final bool wasBoss;
  RockBrokenEvent(this.gold, this.wasBoss);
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

/// 게임 규칙을 모두 담당. UI 와 독립적이라 테스트·시뮬레이션에서 그대로 쓴다.
class GameController extends ChangeNotifier {
  GameState state;
  final math.Random _random;
  final DateTime Function() _now;

  final StreamController<GameEvent> _events = StreamController.broadcast();
  Stream<GameEvent> get events => _events.stream;

  /// 보스 남은 시간(초). 보스 층이 아니면 null.
  double? bossTimeLeft;

  /// 다음 화면 갱신에서 보여줄 오프라인 보상.
  OfflineReward? pendingOffline;

  GameController({GameState? state, math.Random? random, DateTime Function()? now})
      : state = state ?? GameState(),
        _random = random ?? math.Random(),
        _now = now ?? DateTime.now {
    _resetBossTimer();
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

  // ================================================================ 배율

  bool get boostActive =>
      state.boostUntil != null && state.boostUntil!.isAfter(_now());

  Duration get boostRemaining =>
      boostActive ? state.boostUntil!.difference(_now()) : Duration.zero;

  double get _heldRuneMultiplier => 1 + Balance.runeHeldBonus * state.runes;

  double get achievementMultiplier =>
      1 + Balance.achievementBonus * state.achievements.length;

  double get _globalMultiplier {
    var m = _heldRuneMultiplier * achievementMultiplier;
    if (boostActive) m *= Balance.adBoostMultiplier;
    if (state.permanentDouble) m *= 2;
    return m;
  }

  BigNumber get tapDamage => Balance.pickBaseDamage(state.pickLevel) *
      Balance.tierDamageMultiplier(state.pickTier) *
      BigNumber((1 + 0.5 * state.runeSkill('tap')) * _globalMultiplier);

  BigNumber get dps {
    var total = BigNumber.zero;
    for (var i = 0; i < state.minerLevels.length; i++) {
      total += Balance.minerDps(i, state.minerLevels[i]);
    }
    return total.times((1 + 0.5 * state.runeSkill('dps')) * _globalMultiplier);
  }

  double get goldMultiplier {
    var m = (1 + 0.25 * state.runeSkill('gold')) * _heldRuneMultiplier;
    if (boostActive) m *= Balance.adBoostMultiplier;
    if (state.permanentDouble) m *= 2;
    return m;
  }

  double get critChance => Balance.critChance(state.critChanceLevel);
  double get critMultiplier => Balance.critMultiplier(state.critDamageLevel);

  double get bossTimeLimit =>
      Balance.bossTimeLimit + 5 * state.runeSkill('boss');

  BigNumber get rockMaxHp => Balance.rockHp(state.floor);
  BigNumber get rockGold => Balance.rockGold(state.floor).times(goldMultiplier);
  bool get onBossFloor => Balance.isBossFloor(state.floor);

  int get rocksNeeded => onBossFloor ? 1 : Balance.rocksPerFloor;

  // ================================================================ 채굴

  TapResult tap() {
    final crit = _random.nextDouble() < critChance;
    var dmg = tapDamage;
    if (crit) dmg = dmg.times(critMultiplier);
    state.stats.totalTaps++;
    _questProgress(QuestType.taps);
    if (crit) {
      state.stats.totalCrits++;
      _questProgress(QuestType.crits);
    }
    _applyDamage(dmg);
    notifyListeners();
    return TapResult(dmg, crit);
  }

  /// 매 프레임 호출. [dt] 초 만큼 자동 채굴과 보스 타이머를 진행한다.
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
    _notifyAccum += dt;
    if (_notifyAccum >= 0.1) {
      _notifyAccum = 0;
      notifyListeners();
    }
  }

  double _notifyAccum = 0;

  void _applyDamage(BigNumber dmg) {
    state.rockHp = (state.rockHp - dmg).clampMinZero();
    if (state.rockHp.isZero) _breakRock();
  }

  void _breakRock() {
    final wasBoss = onBossFloor;
    final gold = rockGold;
    _earnGold(gold);
    state.stats.totalRocks++;
    _questProgress(QuestType.rocks);
    state.rocksBrokenOnFloor++;
    _emit(RockBrokenEvent(gold, wasBoss));

    if (wasBoss) {
      state.stats.bossesDefeated++;
      _questProgress(QuestType.bosses);
    }

    if (state.rocksBrokenOnFloor >= rocksNeeded &&
        state.floor == state.maxFloor) {
      state.maxFloor = state.floor + 1;
      state.stats.bestFloorEver =
          math.max(state.stats.bestFloorEver, state.maxFloor);
      if (state.autoAdvance || wasBoss) {
        _setFloor(state.maxFloor);
        _checkAchievements();
        return;
      }
    } else if (wasBoss) {
      // 이미 깬 보스 층에서 농사 중이면 보스 타이머만 다시 시작
      _resetBossTimer();
    }
    state.rockHp = rockMaxHp;
    _checkAchievements();
  }

  void _failBoss() {
    state.autoAdvance = false;
    _emit(BossFailedEvent());
    _setFloor(math.max(1, state.floor - 1));
  }

  void _setFloor(int floor) {
    state.floor = floor.clamp(1, state.maxFloor);
    state.rocksBrokenOnFloor = 0;
    state.rockHp = rockMaxHp;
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

  /// 살 수 있는 만큼 연속 강화. 구매 횟수 반환.
  int upgradePickMax() {
    var n = 0;
    while (n < 1000 && upgradePick()) {
      n++;
    }
    return n;
  }

  bool get critChanceMaxed => state.critChanceLevel >= Balance.critChanceMaxLevel;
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

  int hireMinerMax(int i) {
    var n = 0;
    while (n < 1000 && hireMiner(i)) {
      n++;
    }
    return n;
  }

  void _afterPurchase() {
    _checkAchievements();
    notifyListeners();
  }

  // ================================================================ 환생

  int get runesOnPrestige => Balance.runesForFloor(state.maxFloor);
  bool get canPrestige => runesOnPrestige > 0;

  void prestige() {
    if (!canPrestige) return;
    final s = state;
    s.runes += runesOnPrestige;
    s.stats.prestigeCount++;
    s.gold = BigNumber.zero;
    s.pickLevel = 0;
    s.pickTier = 0;
    s.critChanceLevel = 0;
    s.critDamageLevel = 0;
    s.minerLevels = List.filled(Balance.miners.length, 0);
    final start = 1 + 5 * s.runeSkill('start');
    s.maxFloor = start;
    s.autoAdvance = true;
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

  // ================================================================ 업적

  void _checkAchievements() {
    for (final a in achievements) {
      if (!state.achievements.contains(a.id) && a.isMet(state)) {
        state.achievements.add(a.id);
        _emit(AchievementEvent(a));
      }
    }
  }

  // ================================================================ 일일 퀘스트

  static String _dateKey(DateTime t) =>
      '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

  /// 날짜가 바뀌었으면 퀘스트 3개를 새로 뽑는다.
  void refreshQuests() {
    final today = _dateKey(_now());
    if (state.questDate == today && state.quests.isNotEmpty) return;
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
  BigNumber get questReward =>
      Balance.rockGold(math.max(1, state.maxFloor - 1)).times(60 * goldMultiplier);

  bool claimQuest(Quest q) {
    if (!q.isComplete || q.claimed) return false;
    q.claimed = true;
    _earnGold(questReward);
    notifyListeners();
    return true;
  }

  // ================================================================ 부스트·오프라인

  void activateBoost() {
    final base = boostActive ? state.boostUntil! : _now();
    var until = base.add(Balance.adBoostDuration);
    final cap = _now().add(const Duration(hours: 4));
    if (until.isAfter(cap)) until = cap;
    state.boostUntil = until;
    notifyListeners();
  }

  double get offlineCapHours =>
      Balance.offlineBaseHours + state.runeSkill('offline');
  double get offlineEfficiency =>
      Balance.offlineBaseEfficiency + 0.05 * state.runeSkill('offline');

  /// 현재 층에서 자동 채굴로 초당 버는 골드(부스트 제외 추정치).
  BigNumber get idleGoldPerSecond {
    final farmFloor = onBossFloor ? math.max(1, state.floor - 1) : state.floor;
    final d = dps;
    if (d.isZero) return BigNumber.zero;
    var rocksPerSec = (d / Balance.rockHp(farmFloor)).toDouble();
    rocksPerSec = math.min(rocksPerSec, 10); // 초당 최대 10개
    return Balance.rockGold(farmFloor).times(rocksPerSec * goldMultiplier);
  }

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

  void markSeen() => state.lastSeen = _now();

  // ================================================================ 기타

  void setHaptics(bool v) {
    state.haptics = v;
    notifyListeners();
  }

  void setPurchased({bool? noAds, bool? permanentDouble}) {
    if (noAds != null) state.noAds = noAds;
    if (permanentDouble != null) state.permanentDouble = permanentDouble;
    notifyListeners();
  }

  /// 저장 데이터를 불러온 뒤 호출.
  void loaded(GameState s) {
    state = s;
    if (state.rockHp > rockMaxHp || state.rockHp.isZero) {
      state.rockHp = rockMaxHp;
    }
    _resetBossTimer();
    refreshQuests();
    pendingOffline = computeOfflineReward();
    markSeen();
    _checkAchievements();
    notifyListeners();
  }

  void resetAll() {
    state = GameState();
    _resetBossTimer();
    refreshQuests();
    notifyListeners();
  }
}
