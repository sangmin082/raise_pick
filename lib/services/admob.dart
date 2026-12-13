import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import 'monetization.dart';

/// Google AdMob 보상형 광고.
///
/// 광고 단위 ID 는 빌드할 때 넣는다. 넣지 않으면 Google 공식 **테스트 광고**가 나온다.
/// ```
/// flutter build appbundle \
///   --dart-define=ADMOB_REWARDED_ANDROID=ca-app-pub-xxxx/yyyy \
///   --dart-define=ADMOB_REWARDED_IOS=ca-app-pub-xxxx/zzzz
/// ```
/// 앱 ID 는 android/gradle.properties 의 admobAppId, ios/Flutter/*.xcconfig 의 ADMOB_APP_ID.
class AdMobService implements AdService {
  static const _androidUnit = String.fromEnvironment('ADMOB_REWARDED_ANDROID',
      defaultValue: 'ca-app-pub-3940256099942544/5224354917');
  // iOS: 릴리스 빌드는 실제 광고, 디버그 빌드는 테스트 광고 (본인 클릭으로 계정이 정지되지 않게)
  static const _iosUnit = String.fromEnvironment('ADMOB_REWARDED_IOS',
      defaultValue: kReleaseMode
          ? 'ca-app-pub-1063542820867439/4136149451'
          : 'ca-app-pub-3940256099942544/1712485313');

  String get _unitId => Platform.isIOS ? _iosUnit : _androidUnit;

  RewardedAd? _ad;
  Completer<void>? _loading;
  int _retry = 0;

  Future<void> init() async {
    await MobileAds.instance.initialize();
    _load();
  }

  Future<void> _load() {
    if (_ad != null) return Future.value();
    if (_loading != null) return _loading!.future;
    final done = _loading = Completer<void>();
    RewardedAd.load(
      adUnitId: _unitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _ad = ad;
          _retry = 0;
          _loading = null;
          done.complete();
        },
        onAdFailedToLoad: (error) {
          debugPrint('[ads] load failed: $error');
          _loading = null;
          done.complete();
          // 실패하면 점점 길게 기다렸다 다시 시도 (최대 1분)
          _retry++;
          Timer(Duration(seconds: (5 * _retry).clamp(5, 60)), _load);
        },
      ),
    );
    return done.future;
  }

  @override
  Future<bool> showRewarded(BuildContext context, String placement) async {
    final messenger = ScaffoldMessenger.of(context);
    if (_ad == null) {
      messenger.showSnackBar(
          const SnackBar(content: Text('광고를 불러오는 중이에요...'), duration: Duration(seconds: 2)));
      await _load().timeout(const Duration(seconds: 6), onTimeout: () {});
    }
    final ad = _ad;
    if (ad == null) {
      messenger.showSnackBar(
          const SnackBar(content: Text('지금은 광고가 없어요. 잠시 후 다시 시도해 주세요')));
      return false;
    }
    _ad = null;

    final result = Completer<bool>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!result.isCompleted) result.complete(earned);
        _load();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('[ads] show failed: $error');
        ad.dispose();
        if (!result.isCompleted) result.complete(false);
        _load();
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => earned = true);
    return result.future;
  }
}
