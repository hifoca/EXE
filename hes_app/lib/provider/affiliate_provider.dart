import 'package:flutter/material.dart';
import 'package:posthog_flutter/posthog_flutter.dart'; // 1. Import PostHog
import '../models/affiliate_product.dart';
import '../service/affiliate_service.dart';

class AffiliateProvider extends ChangeNotifier {
  final AffiliateService _service = AffiliateService();
  List<AffiliateProduct> _products = [];
  bool _isLoading = false;

  List<AffiliateProduct> get products => _products;
  bool get isLoading => _isLoading;

  Future<void> fetchProducts() async {
    _isLoading = true;
    notifyListeners();

    try {
      _products = await _service.getProducts();
      
      // 2. THEO DÕI: Tải danh sách sản phẩm thành công
      Posthog().capture(
        eventName: 'affiliate_products_loaded',
        properties: {'product_count': _products.length},
      );
    } catch (e) {
      // THEO DÕI: Lỗi khi tải sản phẩm
      Posthog().capture(
        eventName: 'affiliate_products_load_failed',
        properties: {'error': e.toString()},
      );
    }
    
    _isLoading = false;
    notifyListeners();
  }

  // 3. THEO DÕI: Khi người dùng nhấn vào một sản phẩm
  void trackProductClick(AffiliateProduct product) {
    Posthog().capture(
      eventName: 'affiliate_product_clicked',
      properties: {
        'product_id': product.productId,
        'product_name': product.productName,
        'affiliate_link': product.affiliateLink,
      },
    );
  }
}
