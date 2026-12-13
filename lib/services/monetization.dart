import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../game/game_controller.dart';
import '../ui/style.dart';

/// 보상형 광고. 모바일은 [AdMobService], 웹·개발용은 [MockAdService].
abstract class AdService {
  /// 광고를 끝까지 보면 true.
  Future<bool> showRewarded(BuildContext context, String placement);
}

/// 개발용 가짜 광고: 3초 카운트다운 후 보상 지급.
class MockAdService implements AdService {
  @override
  Future<bool> showRewarded(BuildContext context, String placement) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _MockAdDialog(),
    );
    return result ?? false;
  }
}

class _MockAdDialog extends StatefulWidget {
  const _MockAdDialog();

  @override
  State<_MockAdDialog> createState() => _MockAdDialogState();
}

class _MockAdDialogState extends State<_MockAdDialog> {
  int _left = 3;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _left--);
      if (_left <= 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('광고 (테스트)'),
      content: SizedBox(
        height: 120,
        child: Center(
          child: Text(
            _left > 0 ? '$_left초 후 보상을 받을 수 있어요' : '시청 완료!',
            textAlign: TextAlign.center,
          ),
        ),
      ),
      actions: [
        GameButton.secondary(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('닫기'),
        ),
        GameButton(
          onPressed: _left > 0 ? null : () => Navigator.pop(context, true),
          child: const Text('보상 받기'),
        ),
      ],
    );
  }
}

enum StoreProduct { noAds, permanentDouble, starterPack }

extension StoreProductInfo on StoreProduct {
  /// App Store Connect / Play Console 에 등록할 상품 ID. 셋 다 "비소모성" 상품.
  /// App Store 상품 ID 는 같은 개발자 계정의 다른 앱과 겹치면 안 되므로 번들 ID 를 앞에 붙인다.
  /// (scripts/asc.py 의 IAPS 와 같아야 한다)
  String get id => switch (this) {
        StoreProduct.noAds => 'com.raisepick.game.no_ads',
        StoreProduct.permanentDouble => 'com.raisepick.game.permanent_double',
        StoreProduct.starterPack => 'com.raisepick.game.starter_pack',
      };

  static StoreProduct? fromId(String id) {
    for (final p in StoreProduct.values) {
      if (p.id == id) return p;
    }
    return null;
  }

  String get title => switch (this) {
        StoreProduct.noAds => '광고 제거',
        StoreProduct.permanentDouble => '영구 2배',
        StoreProduct.starterPack => '스타터 팩',
      };

  String get description => switch (this) {
        StoreProduct.noAds => '광고 없이 모든 광고 보상을 바로 받아요',
        StoreProduct.permanentDouble => '공격력, 자동 채굴, 골드 영구 2배',
        StoreProduct.starterPack => '2배 부스트 4시간 + 광고 제거',
      };

  String get price => switch (this) {
        StoreProduct.noAds => '5,500원',
        StoreProduct.permanentDouble => '11,000원',
        StoreProduct.starterPack => '3,300원',
      };
}

/// 구매(또는 복원)가 확정됐을 때 게임에 반영하는 함수.
typedef PurchaseHandler = void Function(StoreProduct product, {required bool restored});

/// 인앱 결제. 모바일은 [IapStoreService], 웹·개발용은 [MockStoreService].
abstract class StoreService {
  /// 결제 창을 띄우고, 구매가 완료되면 true.
  Future<bool> buy(BuildContext context, StoreProduct product);

  /// 스토어에서 받아온 현지 가격. 없으면 기본 표기.
  String priceOf(StoreProduct product) => product.price;

  /// 이전에 산 상품 복원. 복원된 상품은 등록된 [PurchaseHandler] 로 전달된다.
  Future<void> restore(BuildContext context);

  /// 테스트용 가짜 결제인지 (상점 안내 문구용)
  bool get isMock => false;
}

/// 개발용 가짜 결제: 확인 창만 띄우고 바로 성공 처리.
class MockStoreService extends StoreService {
  @override
  bool get isMock => true;

  @override
  Future<void> restore(BuildContext context) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('테스트 버전: 복원할 구매 내역이 없어요')),
    );
  }

  @override
  Future<bool> buy(BuildContext context, StoreProduct product) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${product.title} 구매 (테스트)'),
        content: Text('실제 결제는 이루어지지 않아요.\n${product.description}'),
        actions: [
          GameButton.secondary(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('취소')),
          GameButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('${product.price} 구매')),
        ],
      ),
    );
    return ok ?? false;
  }
}

/// 구매한 상품을 게임에 반영한다. 복원일 때는 일회성 보상(부스트)은 다시 주지 않는다.
void applyPurchase(GameController game, StoreProduct product,
    {required bool restored}) {
  game.analytics.log(restored ? 'purchase_restored' : 'purchase',
      {'product': product.id});
  switch (product) {
    case StoreProduct.noAds:
      game.setPurchased(noAds: true);
    case StoreProduct.permanentDouble:
      game.setPurchased(permanentDouble: true);
    case StoreProduct.starterPack:
      game.setPurchased(noAds: true);
      if (!restored) {
        for (var i = 0; i < 8; i++) {
          game.activateBoost();
        }
      }
  }
}
