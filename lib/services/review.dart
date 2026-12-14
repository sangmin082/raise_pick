import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 스토어 별점 요청. 즐거운 순간(곡괭이 3단계 진화 이후)에 한 번만 띄운다.
///
/// 실제로 창을 띄울지는 iOS/Android 가 정한다 (1년에 몇 번으로 제한).
/// 그래서 "요청했다"만 기록하고, 다시 조르지 않는다.
class ReviewService {
  static const _askedKey = 'review_asked_v1';
  static const minTier = 2; // 0 나무, 1 돌, 2 구리 → 세 번째 곡괭이부터

  Future<void> maybeAsk({required int tier}) async {
    if (kIsWeb || tier < minTier) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_askedKey) ?? false) return;
      final review = InAppReview.instance;
      if (!await review.isAvailable()) return;
      await prefs.setBool(_askedKey, true);
      await review.requestReview();
    } catch (e) {
      debugPrint('[review] $e');
    }
  }
}
