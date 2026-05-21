import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/subscription_package.dart';

class SubscriptionService {
  final _supabase = Supabase.instance.client;

  Future<List<SubscriptionPackage>> getPackages() async {
    try {
      final response = await _supabase.from('subscription_packages').select();
      return (response as List).map((e) => SubscriptionPackage.fromJson(e)).toList();
    } catch (e) {
      return [];
    }
  }

  // HÀM KIỂM TRA TRẠNG THÁI PREMIUM TRỰC TIẾP TỪ DATABASE
  Future<bool> checkUserSubscription(String uuid) async {
    try {
      final response = await _supabase
          .from('users')
          .select('is_premium')
          .eq('uuid', uuid)
          .maybeSingle();
      
      if (response != null) {
        return response['is_premium'] == true;
      }
      return false;
    } catch (e) {
      print('Lỗi truy vấn Premium: $e');
      return false;
    }
  }

  Future<bool> subscribeUser(String uuid, int packageId) async {
    try {
      await _supabase
          .from('users')
          .update({'is_premium': true})
          .eq('uuid', uuid);
      return true;
    } catch (e) {
      return false;
    }
  }
}
