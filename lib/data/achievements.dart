import '../game/game_state.dart';

class Achievement {
  final String id;
  final String name;
  final String description;
  final bool Function(GameState s) isMet;
  const Achievement(this.id, this.name, this.description, this.isMet);
}

List<Achievement> _series(String id, String name, String unit,
    List<int> goals, int Function(GameState s) value) {
  return [
    for (final g in goals)
      Achievement('$id$g', '$name ${_short(g)}', '$unit ${_short(g)} 달성',
          (s) => value(s) >= g),
  ];
}

String _short(int n) {
  if (n >= 1000000) return '${n ~/ 1000000}M';
  if (n >= 1000) return '${n ~/ 1000}K';
  return '$n';
}

final List<Achievement> achievements = [
  ..._series('taps', '부지런한 손', '누적 탭', [100, 1000, 10000, 100000, 1000000],
      (s) => s.stats.totalTaps),
  ..._series('rocks', '바위 파괴자', '파괴한 바위', [50, 500, 5000, 50000],
      (s) => s.stats.totalRocks),
  ..._series('floor', '깊은 곳으로', '최고 층',
      [10, 25, 50, 100, 150, 200, 300], (s) => s.stats.bestFloorEver),
  ..._series('boss', '보스 사냥', '처치한 보스', [1, 10, 50, 200],
      (s) => s.stats.bossesDefeated),
  ..._series('tier', '대장장이', '곡괭이 진화 단계', [1, 3, 5, 8, 11],
      (s) => s.pickTier),
  ..._series('miners', '광산 사장', '총 광부 레벨', [10, 100, 500, 1000],
      (s) => s.minerLevels.fold(0, (a, b) => a + b)),
  ..._series('prestige', '윤회', '환생 횟수', [1, 5, 20],
      (s) => s.stats.prestigeCount),
  ..._series('crit', '급소 공략', '치명타 횟수', [100, 5000, 100000],
      (s) => s.stats.totalCrits),
  ..._series('golden', '황금 사냥꾼', '황금 바위', [1, 10, 50, 200],
      (s) => s.stats.goldenRocks),
  ..._series('chest', '보물 사냥꾼', '연 보물 상자', [1, 20, 100],
      (s) => s.stats.chestsOpened),
  ..._series('fever', '불타는 손가락', '피버 발동', [1, 25, 200],
      (s) => s.stats.fevers),
  ..._series('login', '성실한 광부', '출석', [3, 7, 30],
      (s) => s.stats.loginDays),
  ..._series('relic', '수집가', '모은 유물 종류', [3, 8, 12],
      (s) => s.relics.length),
];
