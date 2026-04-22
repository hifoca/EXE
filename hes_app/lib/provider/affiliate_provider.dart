import 'package:flutter/material.dart';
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

    _products = await _service.getProducts();
    
    _isLoading = false;
    notifyListeners();
  }
}
