import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/affiliate_product.dart';

class AffiliateService {
  final _supabase = Supabase.instance.client;

  Future<List<AffiliateProduct>> getProducts() async {
    try {
      final response = await _supabase
          .from('affiliate_products')
          .select()
          .order('created_at', ascending: false);
      
      return (response as List).map((json) => AffiliateProduct.fromJson(json)).toList();
    } catch (e) {
      print('Error fetching affiliate products: $e');
      return [];
    }
  }
}
