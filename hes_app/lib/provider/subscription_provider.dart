import 'package:flutter/material.dart';
import '../models/subscription_package.dart';
import '../service/subscription_service.dart';

class SubscriptionProvider extends ChangeNotifier {
  final SubscriptionService _service = SubscriptionService();
  List<SubscriptionPackage> _packages = [];
  bool _isLoading = false;
  bool _isPremium = false;

  List<SubscriptionPackage> get packages => _packages;
  bool get isLoading => _isLoading;
  bool get isPremium => _isPremium;

  Future<void> fetchPackages() async {
    _isLoading = true;
    notifyListeners();
    _packages = await _service.getPackages();
    _isLoading = false;
    notifyListeners();
  }

  // KIỂM TRA TRẠNG THÁI PREMIUM TRỰC TIẾP TỪ DATABASE
  Future<bool> checkStatus(String uuid) async {
    debugPrint('--- [DATABASE CHECK] Đang kiểm tra Premium cho UUID: $uuid ---');
    final bool status = await _service.checkUserSubscription(uuid);
    _isPremium = status;
    debugPrint('--- [RESULT] Trạng thái Premium hiện tại: $_isPremium ---');
    notifyListeners();
    return _isPremium;
  }

  Future<bool> subscribe(String uuid, int packageId) async {
    final success = await _service.subscribeUser(uuid, packageId);
    if (success) {
      _isPremium = true;
      notifyListeners();
    }
    return success;
  }
}
