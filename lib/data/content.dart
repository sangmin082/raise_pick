import 'package:material_ui/material_ui.dart';

import '../game/game_state.dart';

// ======================================================================= 스킬

@immutable
class SkillDef {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final Duration duration;
  final Duration cooldown;
  final int unlockFloor; // 역대 최고 층 기준
  const SkillDef(this.id, this.name, this.description, this.icon, this.color,
      this.duration, this.cooldown, this.unlockFloor);
}

const skills = [
  SkillDef('storm', '곡괭이 폭풍', '15초 동안 초당 10번 자동 타격', Icons.cyclone,
      Color(0xFF4FC3F7), Duration(seconds: 15), Duration(minutes: 3), 15),
  SkillDef('midas', '황금 손', '30초 동안 골드 x3', Icons.savings, Color(0xFFFFC94A),
      Duration(seconds: 30), Duration(minutes: 5), 30),
  SkillDef('rally', '광부 독려', '20초 동안 자동 채굴 x5', Icons.campaign,
      Color(0xFF81C784), Duration(seconds: 20), Duration(minutes: 4), 45),
];

SkillDef skillById(String id) => skills.firstWhere((s) => s.id == id);

/// 곡괭이 폭풍 초당 타격 수
const double stormTapsPerSecond = 10;
const double midasGoldMultiplier = 3;
const double rallyDpsMultiplier = 5;

// ======================================================================= 피버

const double feverPerTap = 0.03; // 약 34번 빠르게 탭하면 가득
const double feverDecayPerSecond = 0.12;
const double feverBaseSeconds = 10;
const double feverDamageMultiplier = 3;

// ======================================================================= 랜덤 이벤트

const double goldenRockBaseChance = 0.03;
const double goldenRockGoldMultiplier = 10;
const double chestMinInterval = 70; // 초
const double chestMaxInterval = 150;
const double chestVisibleSeconds = 7;

// ======================================================================= 유물

@immutable
class RelicDef {
  final String id;
  final String name;
  final IconData icon;
  final Color color;

  /// 레벨당 효과 설명 (예: '탭 공격력 +20%')
  final String perLevel;
  const RelicDef(this.id, this.name, this.icon, this.color, this.perLevel);
}

const int relicMaxLevel = 10;
const double relicDropChance = 0.25; // 보스 처치 시

const relics = [
  RelicDef('hammer', '고대 망치', Icons.gavel, Color(0xFFFFB74D), '탭 공격력 +20%'),
  RelicDef('lamp', '광부의 등불', Icons.light, Color(0xFFFFF176), '자동 채굴 +20%'),
  RelicDef('tooth', '황금 이빨', Icons.sentiment_very_satisfied, Color(0xFFFFC94A),
      '골드 +10%'),
  RelicDef('clover', '행운의 클로버', Icons.spa, Color(0xFF81C784), '황금 바위 확률 +0.5%p'),
  RelicDef('eye', '매의 눈', Icons.visibility, Color(0xFF4FC3F7), '치명타 확률 +1%p'),
  RelicDef('fist', '거인의 주먹', Icons.back_hand, Color(0xFFFF8A65), '치명타 피해 +0.2'),
  RelicDef('hourglass', '모래시계', Icons.hourglass_bottom, Color(0xFFD7CCC8),
      '보스 제한 시간 +2초'),
  RelicDef('map', '보물 지도', Icons.map, Color(0xFFBCAAA4), '보물 상자 간격 -5%'),
  RelicDef('pillow', '깃털 베개', Icons.bed, Color(0xFFB39DDB), '오프라인 효율 +3%p'),
  RelicDef('ember', '꺼지지 않는 불씨', Icons.local_fire_department, Color(0xFFFF7043),
      '피버 지속 +1초'),
  RelicDef('runestone', '룬 조각', Icons.diamond, Color(0xFFD69CFF), '환생 룬 +5%'),
  RelicDef('gear', '태엽 장치', Icons.settings_suggest, Color(0xFF90A4AE),
      '스킬 쿨타임 -4%'),
];

RelicDef relicById(String id) => relics.firstWhere((r) => r.id == id);

// ======================================================================= 출석

enum LoginRewardKind { gold, boost, runesAndRelic }

@immutable
class LoginReward {
  final LoginRewardKind kind;

  /// gold: 현재 층 바위 몇 개 분량, boost: 분, runes: 개수
  final int amount;
  const LoginReward(this.kind, this.amount);

  String get label => switch (kind) {
        LoginRewardKind.gold => '골드 (바위 $amount개 분량)',
        LoginRewardKind.boost => '2배 부스트 $amount분',
        LoginRewardKind.runesAndRelic => '고대 룬 $amount개 + 유물 1개',
      };

  IconData get icon => switch (kind) {
        LoginRewardKind.gold => Icons.monetization_on,
        LoginRewardKind.boost => Icons.bolt,
        LoginRewardKind.runesAndRelic => Icons.auto_awesome,
      };
}

const loginRewards = [
  LoginReward(LoginRewardKind.gold, 100),
  LoginReward(LoginRewardKind.boost, 30),
  LoginReward(LoginRewardKind.gold, 200),
  LoginReward(LoginRewardKind.boost, 60),
  LoginReward(LoginRewardKind.gold, 400),
  LoginReward(LoginRewardKind.boost, 90),
  LoginReward(LoginRewardKind.runesAndRelic, 3),
];

// ======================================================================= 스킨

@immutable
class SkinDef {
  final String id;
  final String name;
  final String condition;
  final List<Color>? colors; // null 이면 진화 단계 색
  final bool Function(GameState s) unlocked;
  const SkinDef(this.id, this.name, this.condition, this.colors, this.unlocked);
}

final skins = <SkinDef>[
  SkinDef('tier', '기본', '진화 단계에 따라 바뀜', null, (_) => true),
  SkinDef('candy', '사탕 곡괭이', '업적 10개 달성',
      const [Color(0xFFFFC1E3), Color(0xFFFF4FA3)], (s) => s.achievements.length >= 10),
  SkinDef('bone', '해골 곡괭이', '보스 50마리 처치',
      const [Color(0xFFF5F5F0), Color(0xFF9E9E8E)], (s) => s.stats.bossesDefeated >= 50),
  SkinDef('ice', '얼음 곡괭이', '역대 최고 100층',
      const [Color(0xFFE1F5FE), Color(0xFF29B6F6)], (s) => s.stats.bestFloorEver >= 100),
  SkinDef('golden', '황금 곡괭이', '황금 바위 50개 캐기',
      const [Color(0xFFFFF59D), Color(0xFFFFA000)], (s) => s.stats.goldenRocks >= 50),
  SkinDef('dragon', '용의 곡괭이', '유물 8종 모으기',
      const [Color(0xFFFF8A65), Color(0xFF6A1B1B)], (s) => s.relics.length >= 8),
  SkinDef('rainbow', '무지개 곡괭이', '환생 3회',
      const [Color(0xFFFF5252), Color(0xFFFFEB3B), Color(0xFF69F0AE), Color(0xFF40C4FF), Color(0xFFE040FB)],
      (s) => s.stats.prestigeCount >= 3),
];

SkinDef skinById(String id) =>
    skins.firstWhere((s) => s.id == id, orElse: () => skins.first);

// ======================================================================= 목표 (튜토리얼)

@immutable
class GoalDef {
  final String text;
  final int Function(GameState s) progress;
  final int target;

  /// 보상: 현재 층 바위 몇 개 분량의 골드
  final int rewardRocks;
  final String? hint;
  const GoalDef(this.text, this.progress, this.target, this.rewardRocks,
      {this.hint});
}

/// 처음 플레이하는 사람이 자연스럽게 시스템을 배우는 순서.
final tutorialGoals = <GoalDef>[
  GoalDef('바위를 10번 탭하기', (s) => s.stats.totalTaps, 10, 5,
      hint: '화면 위쪽 바위를 탭하세요'),
  GoalDef('곡괭이 강화 Lv.3', (s) => s.pickLevel, 3, 8, hint: '아래 곡괭이 탭에서 강화'),
  GoalDef('지하 3층 도달', (s) => s.maxFloor, 3, 10),
  GoalDef('견습 광부 고용', (s) => s.minerLevels[0], 1, 10,
      hint: '광부 탭에서 고용하면 자동으로 캐요'),
  GoalDef('곡괭이 강화 Lv.10', (s) => s.pickLevel, 10, 15),
  GoalDef('빠르게 탭해서 피버 발동', (s) => s.stats.fevers, 1, 15,
      hint: '연속으로 빠르게 탭하면 왼쪽 게이지가 차요'),
  GoalDef('10층 보스 처치', (s) => s.stats.bossesDefeated, 1, 25,
      hint: '보스는 30초 안에 부숴야 해요'),
  GoalDef('치명타 확률 강화', (s) => s.critChanceLevel, 1, 20),
  GoalDef('숙련 광부 고용', (s) => s.minerLevels[1], 1, 25),
  GoalDef('지하 15층 도달 (스킬 해금)', (s) => s.maxFloor, 15, 30),
  GoalDef('스킬 사용하기', (s) => s.stats.skillsUsed, 1, 30,
      hint: '오른쪽 스킬 버튼을 누르세요'),
  GoalDef('보물 상자 열기', (s) => s.stats.chestsOpened, 1, 30,
      hint: '가끔 지나가는 상자를 탭하세요'),
  GoalDef('곡괭이 첫 진화', (s) => s.pickTier, 1, 40),
  GoalDef('지하 30층 도달', (s) => s.maxFloor, 30, 50),
  GoalDef('지하 50층 도달', (s) => s.maxFloor, 50, 80),
  GoalDef('첫 환생하기', (s) => s.stats.prestigeCount, 1, 0,
      hint: '환생 탭에서 룬을 받고 더 강해져요'),
];

/// 튜토리얼 이후 반복 목표: 다음 10단위 층. 목표 층은 상태에 저장해 둔다
/// (그때그때 계산하면 도달하는 순간 목표가 다음 층으로 바뀌어 버린다).
int nextEndlessTarget(int maxFloor) => ((maxFloor ~/ 10) + 1) * 10;

GoalDef endlessGoal(GameState s) {
  final target = s.endlessGoalTarget > 0
      ? s.endlessGoalTarget
      : nextEndlessTarget(s.maxFloor);
  return GoalDef('지하 $target층 도달', (st) => st.maxFloor, target, 40);
}

GoalDef currentGoal(GameState s) => s.goalIndex < tutorialGoals.length
    ? tutorialGoals[s.goalIndex]
    : endlessGoal(s);
