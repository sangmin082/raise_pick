import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// 보상형 광고. 실제 출시 때는 google_mobile_ads 로 구현한 클래스로 교체한다.
/// (README 의 "광고/결제 연동" 참고)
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
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('닫기'),
        ),
        FilledButton(
          onPressed: _left > 0 ? null : () => Navigator.pop(context, true),
          child: const Text('보상 받기'),
        ),
      ],
    );
  }
}

enum StoreProduct { noAds, permanentDouble, starterPack }

extension StoreProductInfo on StoreProduct {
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

/// 인앱 결제. 실제 출시 때는 in_app_purchase 로 구현한 클래스로 교체한다.
abstract class StoreService {
  Future<bool> buy(BuildContext context, StoreProduct product);
}

/// 개발용 가짜 결제: 확인 창만 띄우고 바로 성공 처리.
class MockStoreService implements StoreService {
  @override
  Future<bool> buy(BuildContext context, StoreProduct product) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${product.title} 구매 (테스트)'),
        content: Text('실제 결제는 이루어지지 않아요.\n${product.description}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('취소')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('${product.price} 구매')),
        ],
      ),
    );
    return ok ?? false;
  }
}
