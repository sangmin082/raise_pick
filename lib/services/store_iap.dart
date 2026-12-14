import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:material_ui/material_ui.dart';

import 'monetization.dart';

/// App Store / Google Play 인앱 결제 (in_app_purchase).
///
/// 스토어 콘솔에 [StoreProduct.id] 세 상품을 **비소모성**으로 등록해야 실제로 동작한다.
/// 스토어에 연결할 수 없거나 상품이 아직 없으면 안내만 하고 구매를 막는다.
///
/// 지금은 영수증을 기기에서만 확인한다. 매출이 커지면 서버 검증을 붙이는 것을 권장.
class IapStoreService extends StoreService {
  final PurchaseHandler onPurchase;
  IapStoreService({required this.onPurchase});

  final InAppPurchase _iap = InAppPurchase.instance;
  final Map<StoreProduct, ProductDetails> _details = {};
  StreamSubscription<List<PurchaseDetails>>? _sub;
  bool _available = false;

  StoreProduct? _pendingProduct;
  Completer<bool>? _pending;

  Future<void> init() async {
    _sub = _iap.purchaseStream.listen(_onPurchases, onError: (Object e) {
      debugPrint('[iap] stream error: $e');
      _finishPending(false);
    });
    await _loadProducts();
  }

  /// 스토어 연결과 상품 정보를 (다시) 불러온다. 앱을 켤 때 네트워크가 없었거나
  /// 상품 승인 전에 켰던 경우를 위해 구매·복원 때도 부족하면 다시 부른다.
  Future<void> _loadProducts() async {
    try {
      _available = await _iap.isAvailable();
      if (!_available) return;
      final res = await _iap
          .queryProductDetails({for (final p in StoreProduct.values) p.id});
      for (final d in res.productDetails) {
        final p = StoreProductInfo.fromId(d.id);
        if (p != null) _details[p] = d;
      }
      if (res.notFoundIDs.isNotEmpty) {
        debugPrint('[iap] 스토어에 없는 상품: ${res.notFoundIDs}');
      }
    } catch (e) {
      debugPrint('[iap] 상품 정보 불러오기 실패: $e');
    }
  }

  void dispose() => _sub?.cancel();

  @override
  String priceOf(StoreProduct product) =>
      _details[product]?.price ?? product.price;

  @override
  Future<bool> buy(BuildContext context, StoreProduct product) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!_available || _details[product] == null) await _loadProducts();
    final details = _details[product];
    if (!_available || details == null) {
      messenger.showSnackBar(const SnackBar(
          content: Text('스토어에 연결할 수 없어요. 잠시 후 다시 시도해 주세요')));
      return false;
    }
    if (_pending != null) return false;
    _pendingProduct = product;
    final done = _pending = Completer<bool>();
    final started = await _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: details));
    if (!started) _finishPending(false);
    return done.future;
  }

  @override
  Future<void> restore(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!_available) await _loadProducts();
    if (!_available) {
      messenger.showSnackBar(
          const SnackBar(content: Text('스토어에 연결할 수 없어요')));
      return;
    }
    await _iap.restorePurchases();
    messenger.showSnackBar(
        const SnackBar(content: Text('구매 내역을 확인했어요')));
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final pd in list) {
      final product = StoreProductInfo.fromId(pd.productID);
      switch (pd.status) {
        case PurchaseStatus.pending:
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (product != null) {
            final isThisBuy = _pendingProduct == product &&
                pd.status == PurchaseStatus.purchased;
            if (isThisBuy) {
              // 상점 화면이 결과를 받아 지급한다
              _finishPending(true);
            } else {
              onPurchase(product,
                  restored: pd.status == PurchaseStatus.restored);
            }
          }
        case PurchaseStatus.error:
          debugPrint('[iap] error: ${pd.error}');
          if (_pendingProduct == product) _finishPending(false);
        case PurchaseStatus.canceled:
          if (_pendingProduct == product) _finishPending(false);
      }
      if (pd.pendingCompletePurchase) {
        await _iap.completePurchase(pd);
      }
    }
  }

  void _finishPending(bool ok) {
    final c = _pending;
    _pending = null;
    _pendingProduct = null;
    if (c != null && !c.isCompleted) c.complete(ok);
  }
}
