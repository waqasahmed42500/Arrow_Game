import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../progress/progress_service.dart';

/// "Remove Ads" is a one-time purchase. Create a product with the id
/// below in Google Play Console before testing on a real device.
class PurchaseService {
  PurchaseService._();
  static final instance = PurchaseService._();

  static const productId = 'remove_ads';
  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  ProgressService? _progress;
  bool _available = false;

  Future<void> start(ProgressService progress) async {
    _progress = progress;
    if (!supported) return;
    InAppPurchase.instance.purchaseStream
        .listen(_onUpdates, onError: (Object _) {});
    _available = await InAppPurchase.instance.isAvailable();
  }

  Future<void> _onUpdates(List<PurchaseDetails> updates) async {
    for (final purchase in updates) {
      final paid = purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored;
      if (purchase.productID == productId && paid) {
        _progress?.setAdsRemoved(true);
      }
      if (purchase.pendingCompletePurchase) {
        await InAppPurchase.instance.completePurchase(purchase);
      }
    }
  }

  /// Returns a message to show the player, or null if the sheet opened.
  Future<String?> buy() async {
    if (!_available) return 'Purchases need an Android phone with Google Play.';
    final found = await InAppPurchase.instance.queryProductDetails({productId});
    if (found.productDetails.isEmpty) {
      return 'Product "$productId" is not set up in Play Console yet.';
    }
    await InAppPurchase.instance.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: found.productDetails.first),
    );
    return null;
  }

  Future<void> restore() async {
    if (_available) await InAppPurchase.instance.restorePurchases();
  }
}
