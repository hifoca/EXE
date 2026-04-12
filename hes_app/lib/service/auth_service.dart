import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  User? get currentUser => _supabase.auth.currentUser;

  String? get currentToken => _supabase.auth.currentSession?.accessToken;

  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  Future<AuthResponse> signIn({required String email, required String password}) async {
    return await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<AuthResponse> signUp({required String email, required String password}) async {
    return await _supabase.auth.signUp(
      email: email,
      password: password,
    );
  }

  // Chèn dữ liệu vào bảng 'users' công khai
  Future<void> createUserProfile({
    required String uuid,
    required String email,
    required String fullname,
  }) async {
    await _supabase.from('users').insert({
      'uuid': uuid,
      'email': email,
      'fullname': fullname,
      'total_points': 0,
      'is_premium': false,
    });
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  // Lấy thông tin profile từ bảng 'users' dựa trên uuid của Auth
  Future<Map<String, dynamic>?> getUserProfile(String uuid) async {
    try {
      final data = await _supabase
          .from('users')
          .select()
          .eq('uuid', uuid)
          .maybeSingle();
      return data;
    } catch (e) {
      return null;
    }
  }
}
