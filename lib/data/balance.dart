import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/big_number.dart';

/// 게임 밸런스 수치. 숫자를 바꿀 때는 `dart run tool/simulate.dart` 로
/// 진행 속도를 확인한다.
class Balance {
  Balance._();

  // ------------------------------------------------------------ 곡괭이 강화
  static const double pickBaseCost = 10;
  static const double pickCostGrowth = 1.087;

  /// 강화 레벨 [level] 에서 다음 레벨로 올리는 비용.
  static BigNumber pickUpgradeCost(int level) =>
      BigNumber.pow(pickCostGrowth, level).times(pickBaseCost);

  /// 레벨 25 마다 공격력 ×2 마일스톤.
  static const int pickMilestoneEvery = 25;

  /// 곡괭이 기본 공격력 (진화·룬·업적 배율 제외).
  static BigNumber pickBaseDamage(int level) =>
      BigNumber.pow(2, level ~/ pickMilestoneEvery).times(1 + level);

  // ------------------------------------------------------------ 치명타
  static const int critChanceMaxLevel = 40;
  static double critChance(int level) => 0.05 + 0.01 * level; // 최대 45%
  static double critMultiplier(int level) => 2.0 + 0.25 * level;
  static BigNumber critChanceCost(int level) =>
      BigNumber.pow(1.55, level).times(200);
  static BigNumber critDamageCost(int level) =>
      BigNumber.pow(1.5, level).times(500);

  // ------------------------------------------------------------ 진화
  static const List<PickTier> tiers = [
    PickTier('나무 곡괭이', Color(0xFF9C6B3C), Color(0xFF6D4524)),
    PickTier('돌 곡괭이', Color(0xFF9E9E9E), Color(0xFF616161)),
    PickTier('구리 곡괭이', Color(0xFFD9824B), Color(0xFF9A4F23)),
    PickTier('철 곡괭이', Color(0xFFCFD8DC), Color(0xFF78909C)),
    PickTier('금 곡괭이', Color(0xFFFFD54F), Color(0xFFF9A825)),
    PickTier('루비 곡괭이', Color(0xFFFF5370), Color(0xFFB71C1C)),
    PickTier('다이아몬드 곡괭이', Color(0xFF80DEEA), Color(0xFF00ACC1)),
    PickTier('미스릴 곡괭이', Color(0xFFB2EBF2), Color(0xFF5C6BC0)),
    PickTier('아다만티움 곡괭이', Color(0xFFA5D6A7), Color(0xFF2E7D32)),
    PickTier('오리하르콘 곡괭이', Color(0xFFFFAB40), Color(0xFFD84315)),
    PickTier('별빛 곡괭이', Color(0xFFE1BEE7), Color(0xFF8E24AA)),
    PickTier('공허의 곡괭이', Color(0xFF7C4DFF), Color(0xFF1A0033)),
  ];

  /// 진화 한 단계마다 공격력 배율.
  static const double tierMultiplier = 3;

  /// 다음 단계로 진화하려면 필요한 강화 레벨.
  static int evolveRequiredLevel(int tier) => 40 * (tier + 1);

  /// 진화 비용 = 요구 레벨에서의 강화 비용 × 15.
  static BigNumber evolveCost(int tier) =>
      pickUpgradeCost(evolveRequiredLevel(tier)).times(15);

  static BigNumber tierDamageMultiplier(int tier) =>
      BigNumber.pow(tierMultiplier, tier);

  // ------------------------------------------------------------ 광부
  static const List<MinerType> miners = [
    MinerType('견습 광부', Icons.person, 1, 40),
    MinerType('숙련 광부', Icons.engineering, 9, 700),
    MinerType('광산 수레', Icons.shopping_cart, 80, 12000),
    MinerType('굴착 드릴', Icons.hardware, 700, 2.0e5),
    MinerType('다이너마이트 팀', Icons.local_fire_department, 6500, 3.5e6),
    MinerType('거대 굴착기', Icons.agriculture, 6.0e4, 6.0e7),
    MinerType('지저 골렘', Icons.smart_toy, 5.5e5, 1.1e9),
    MinerType('드워프 왕국', Icons.castle, 5.0e6, 2.0e10),
  ];
  static const double minerCostGrowth = 1.08;

  static BigNumber minerCost(int index, int level) =>
      BigNumber.pow(minerCostGrowth, level).times(miners[index].baseCost);

  static BigNumber minerDps(int index, int level) {
    if (level <= 0) return BigNumber.zero;
    return BigNumber.pow(2, level ~/ 25)
        .times(miners[index].baseDps * level);
  }

  /// 광부 해금 조건: 이전 광부를 1명 이상 고용.
  static bool minerUnlocked(int index, List<int> levels) =>
      index == 0 || levels[index - 1] > 0;

  // ------------------------------------------------------------ 광산
  static const int rocksPerFloor = 10;
  static const int bossEvery = 10;
  static const double bossTimeLimit = 30; // 초
  static const double bossHpMultiplier = 10;
  static const double bossGoldMultiplier = 8;

  static bool isBossFloor(int floor) => floor % bossEvery == 0;

  static const double rockHpGrowth = 1.255;
  static const double rockGoldGrowth = 1.147;

  static BigNumber rockHp(int floor) {
    final hp = BigNumber.pow(rockHpGrowth, floor - 1).times(10);
    return isBossFloor(floor) ? hp.times(bossHpMultiplier) : hp;
  }

  static BigNumber rockGold(int floor) {
    final g = BigNumber.pow(rockGoldGrowth, floor - 1).times(3);
    return isBossFloor(floor) ? g.times(bossGoldMultiplier) : g;
  }

  static const List<Biome> biomes = [
    Biome('흙 동굴', Color(0xFF3E2A1E), Color(0xFF1B120C), Color(0xFF8D6E63),
        Color(0xFF5D4037)),
    Biome('회색 암반', Color(0xFF37474F), Color(0xFF15191C), Color(0xFF90A4AE),
        Color(0xFF546E7A)),
    Biome('구리 광맥', Color(0xFF4E2A1A), Color(0xFF1A0D07), Color(0xFFBF7A4A),
        Color(0xFF7A3E1D)),
    Biome('수정 동굴', Color(0xFF1A2F4F), Color(0xFF070D1A), Color(0xFF7FB3FF),
        Color(0xFF3A5BA0)),
    Biome('이끼 동굴', Color(0xFF1E3B26), Color(0xFF07130A), Color(0xFF81C784),
        Color(0xFF2E6B3A)),
    Biome('용암 지대', Color(0xFF4A1410), Color(0xFF140504), Color(0xFFFF7043),
        Color(0xFF8E2A12)),
    Biome('얼음 심층', Color(0xFF1C3D4F), Color(0xFF06121A), Color(0xFFB3E5FC),
        Color(0xFF4F8FAF)),
    Biome('고대 유적', Color(0xFF3F3520), Color(0xFF15110A), Color(0xFFD4C08A),
        Color(0xFF8A7A4A)),
    Biome('심연', Color(0xFF241238), Color(0xFF07030D), Color(0xFFB388FF),
        Color(0xFF4A2A7A)),
  ];
  static const int floorsPerBiome = 25;

  static Biome biomeFor(int floor) =>
      biomes[((floor - 1) ~/ floorsPerBiome) % biomes.length];

  // ------------------------------------------------------------ 환생
  static const int prestigeMinFloor = 50;

  /// 최고 층 기준 환생 시 얻는 룬. 50층 2개, 80층 15개, 100층 25개, 200층 90개.
  static int runesForFloor(int maxFloor) {
    if (maxFloor < prestigeMinFloor) return 0;
    return math.pow((maxFloor - 40) / 5, 1.3).floor();
  }

  /// 보유(미사용) 룬 하나당 공격력·골드 +10%.
  static const double runeHeldBonus = 0.10;

  static const List<RuneSkill> runeSkills = [
    RuneSkill('tap', '강인한 손', '탭 공격력 +50%', 1, 25),
    RuneSkill('dps', '광부 조합', '자동 채굴 +50%', 1, 25),
    RuneSkill('gold', '황금 감각', '골드 획득 +25%', 2, 25),
    RuneSkill('offline', '꿀잠', '오프라인 보상 +1시간, 효율 +5%', 3, 8),
    RuneSkill('start', '지름길', '환생 후 시작 층 +5', 5, 10),
    RuneSkill('boss', '보스 사냥꾼', '보스 제한 시간 +5초', 4, 6),
  ];

  /// 룬 스킬 다음 레벨 비용.
  static int runeSkillCost(RuneSkill skill, int level) =>
      skill.baseCost * (level + 1);

  // ------------------------------------------------------------ 오프라인
  static const double offlineBaseHours = 8;
  static const double offlineBaseEfficiency = 0.5;

  // ------------------------------------------------------------ 부스트
  static const Duration adBoostDuration = Duration(minutes: 30);
  static const double adBoostMultiplier = 2;

  /// 업적 하나당 전체 공격력 +3%.
  static const double achievementBonus = 0.03;
}

@immutable
class PickTier {
  final String name;
  final Color head;
  final Color headDark;
  const PickTier(this.name, this.head, this.headDark);
}

@immutable
class MinerType {
  final String name;
  final IconData icon;
  final double baseDps;
  final double baseCost;
  const MinerType(this.name, this.icon, this.baseDps, this.baseCost);
}

@immutable
class Biome {
  final String name;
  final Color bgTop;
  final Color bgBottom;
  final Color rockLight;
  final Color rockDark;
  const Biome(
      this.name, this.bgTop, this.bgBottom, this.rockLight, this.rockDark);
}

@immutable
class RuneSkill {
  final String id;
  final String name;
  final String description;
  final int baseCost;
  final int maxLevel;
  const RuneSkill(
      this.id, this.name, this.description, this.baseCost, this.maxLevel);
}
