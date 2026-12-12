import 'package:flutter/foundation.dart';

/// 플레이 분석 이벤트. 출시 때 Firebase Analytics 로 구현한 클래스로 교체한다
/// (README 의 "분석 연동" 참고). 이벤트 이름은 Firebase 규칙(영문 소문자·밑줄)을 따른다.
abstract class Analytics {
  void log(String name, [Map<String, Object> params = const {}]);
}

/// 아무것도 하지 않음 (테스트·시뮬레이션용).
class NoAnalytics implements Analytics {
  const NoAnalytics();
  @override
  void log(String name, [Map<String, Object> params = const {}]) {}
}

/// 개발 중 콘솔에 찍기.
class DebugAnalytics implements Analytics {
  @override
  void log(String name, [Map<String, Object> params = const {}]) {
    if (kDebugMode) debugPrint('[analytics] $name $params');
  }
}

/// 리더보드. 출시 때 Game Center / Google Play Games 로 구현한 클래스로 교체한다.
abstract class Leaderboard {
  void submit(String board, int score);
}

class NoLeaderboard implements Leaderboard {
  const NoLeaderboard();
  @override
  void submit(String board, int score) {}
}
