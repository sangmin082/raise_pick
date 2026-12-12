import '../core/big_number.dart';
import '../data/balance.dart';

/// 누적 통계 (환생해도 유지).
class Stats {
  int totalTaps = 0;
  int totalRocks = 0;
  int totalCrits = 0;
  int bestFloorEver = 1;
  int bossesDefeated = 0;
  int prestigeCount = 0;
  int upgradesBought = 0;
  BigNumber totalGoldEarned = BigNumber.zero;

  Map<String, dynamic> toJson() => {
        'totalTaps': totalTaps,
        'totalRocks': totalRocks,
        'totalCrits': totalCrits,
        'bestFloorEver': bestFloorEver,
        'bossesDefeated': bossesDefeated,
        'prestigeCount': prestigeCount,
        'upgradesBought': upgradesBought,
        'totalGoldEarned': totalGoldEarned.serialize(),
      };

  static Stats fromJson(Map<String, dynamic> j) => Stats()
    ..totalTaps = j['totalTaps'] ?? 0
    ..totalRocks = j['totalRocks'] ?? 0
    ..totalCrits = j['totalCrits'] ?? 0
    ..bestFloorEver = j['bestFloorEver'] ?? 1
    ..bossesDefeated = j['bossesDefeated'] ?? 0
    ..prestigeCount = j['prestigeCount'] ?? 0
    ..upgradesBought = j['upgradesBought'] ?? 0
    ..totalGoldEarned = BigNumber.parse(j['totalGoldEarned'] ?? '0');
}

enum QuestType { taps, rocks, upgrades, bosses, crits }

class Quest {
  final QuestType type;
  final int target;
  int progress;
  bool claimed;

  Quest(this.type, this.target, {this.progress = 0, this.claimed = false});

  bool get isComplete => progress >= target;

  String get title => switch (type) {
        QuestType.taps => '바위를 $target번 탭하기',
        QuestType.rocks => '바위 $target개 파괴하기',
        QuestType.upgrades => '강화/고용 $target회 하기',
        QuestType.bosses => '보스 $target마리 처치하기',
        QuestType.crits => '치명타 $target회 터뜨리기',
      };

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'target': target,
        'progress': progress,
        'claimed': claimed,
      };

  static Quest fromJson(Map<String, dynamic> j) => Quest(
        QuestType.values.byName(j['type']),
        j['target'],
        progress: j['progress'] ?? 0,
        claimed: j['claimed'] ?? false,
      );
}

/// 저장되는 게임 전체 상태.
class GameState {
  // 재화
  BigNumber gold = BigNumber.zero;
  int runes = 0;

  // 곡괭이
  int pickLevel = 0;
  int pickTier = 0;
  int critChanceLevel = 0;
  int critDamageLevel = 0;

  // 광부
  List<int> minerLevels = List.filled(Balance.miners.length, 0);

  // 광산 진행
  int floor = 1;
  int maxFloor = 1; // 이번 회차에서 해금된 최고 층
  int rocksBrokenOnFloor = 0;
  BigNumber rockHp = Balance.rockHp(1);
  bool autoAdvance = true;

  // 환생
  Map<String, int> runeSkills = {};

  // 업적·퀘스트
  Set<String> achievements = {};
  String questDate = '';
  List<Quest> quests = [];

  // 부스트·구매
  DateTime? boostUntil;
  bool noAds = false;
  bool permanentDouble = false;

  // 설정
  bool haptics = true;

  Stats stats = Stats();
  DateTime lastSeen = DateTime.now();

  int runeSkill(String id) => runeSkills[id] ?? 0;

  Map<String, dynamic> toJson() => {
        'version': 1,
        'gold': gold.serialize(),
        'runes': runes,
        'pickLevel': pickLevel,
        'pickTier': pickTier,
        'critChanceLevel': critChanceLevel,
        'critDamageLevel': critDamageLevel,
        'minerLevels': minerLevels,
        'floor': floor,
        'maxFloor': maxFloor,
        'rocksBrokenOnFloor': rocksBrokenOnFloor,
        'rockHp': rockHp.serialize(),
        'autoAdvance': autoAdvance,
        'runeSkills': runeSkills,
        'achievements': achievements.toList(),
        'questDate': questDate,
        'quests': quests.map((q) => q.toJson()).toList(),
        'boostUntil': boostUntil?.toIso8601String(),
        'noAds': noAds,
        'permanentDouble': permanentDouble,
        'haptics': haptics,
        'stats': stats.toJson(),
        'lastSeen': lastSeen.toIso8601String(),
      };

  static GameState fromJson(Map<String, dynamic> j) {
    final s = GameState();
    s.gold = BigNumber.parse(j['gold'] ?? '0');
    s.runes = j['runes'] ?? 0;
    s.pickLevel = j['pickLevel'] ?? 0;
    s.pickTier = (j['pickTier'] ?? 0).clamp(0, Balance.tiers.length - 1);
    s.critChanceLevel = j['critChanceLevel'] ?? 0;
    s.critDamageLevel = j['critDamageLevel'] ?? 0;
    final miners = (j['minerLevels'] as List?)?.cast<int>() ?? [];
    s.minerLevels = [
      for (var i = 0; i < Balance.miners.length; i++)
        i < miners.length ? miners[i] : 0,
    ];
    s.floor = j['floor'] ?? 1;
    s.maxFloor = j['maxFloor'] ?? 1;
    s.rocksBrokenOnFloor = j['rocksBrokenOnFloor'] ?? 0;
    s.rockHp = BigNumber.parse(j['rockHp'] ?? Balance.rockHp(s.floor).serialize());
    s.autoAdvance = j['autoAdvance'] ?? true;
    s.runeSkills = Map<String, int>.from(j['runeSkills'] ?? {});
    s.achievements = Set<String>.from(j['achievements'] ?? []);
    s.questDate = j['questDate'] ?? '';
    s.quests = ((j['quests'] as List?) ?? [])
        .map((q) => Quest.fromJson(Map<String, dynamic>.from(q)))
        .toList();
    s.boostUntil = j['boostUntil'] == null ? null : DateTime.tryParse(j['boostUntil']);
    s.noAds = j['noAds'] ?? false;
    s.permanentDouble = j['permanentDouble'] ?? false;
    s.haptics = j['haptics'] ?? true;
    s.stats = Stats.fromJson(Map<String, dynamic>.from(j['stats'] ?? {}));
    s.lastSeen = DateTime.tryParse(j['lastSeen'] ?? '') ?? DateTime.now();
    return s;
  }
}
