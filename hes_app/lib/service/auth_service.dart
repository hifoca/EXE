import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  User? get currentUser => _supabase.auth.currentUser;
  String? get currentToken => _supabase.auth.currentSession?.accessToken;
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  // 1. Đăng nhập Email/Password
  Future<AuthResponse> signIn({required String email, required String password}) async {
    return await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  // 2. Đăng ký tài khoản (Gửi mã OTP)
  Future<AuthResponse> signUp({
    required String email, 
    required String password, 
    required String fullname
  }) async {
    return await _supabase.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullname},
    );
  }

  // 3. Xác thực mã OTP (Đăng ký)
  Future<AuthResponse> verifyEmailOTP({required String email, required String token}) async {
    return await _supabase.auth.verifyOTP(
      type: OtpType.signup,
      email: email,
      token: token,
    );
  }

  // 4. Quên mật khẩu - Gửi mail
  Future<void> sendPasswordResetEmail(String email) async {
    await _supabase.auth.resetPasswordForEmail(email);
  }

  // 5. Quên mật khẩu - Xác thực OTP
  Future<AuthResponse> verifyRecoveryOTP({required String email, required String token}) async {
    return await _supabase.auth.verifyOTP(
      type: OtpType.recovery,
      email: email,
      token: token,
    );
  }

  // 6. Cập nhật mật khẩu mới
  Future<UserResponse> updatePassword(String newPassword) async {
    return await _supabase.auth.updateUser(
      UserAttributes(password: newPassword),
    );
  }

  // 7. Gửi lại mã OTP
  Future<void> resendOTP(String email) async {
    await _supabase.auth.resend(
      type: OtpType.signup,
      email: email,
    );
  }

  // 8. Đăng nhập bằng Google
  Future<AuthResponse?> signInWithGoogle() async {
    try {
      final webClientId = dotenv.get('GOOGLE_WEB_CLIENT_ID', fallback: '');
      if (webClientId.isEmpty) throw 'Chưa cấu hình Web Client ID trong .env';

      final GoogleSignIn googleSignIn = GoogleSignIn(serverClientId: webClientId);
      
      // Xóa cache cũ để tránh lỗi 10
      await googleSignIn.signOut().catchError((_) => null);

      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) return null;

      final googleAuth = await googleUser.authentication;
      final String? idToken = googleAuth.idToken;

      if (idToken == null) {
        throw 'Không lấy được ID Token từ Google.';
      }

      return await _supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: googleAuth.accessToken,
      );
    } catch (e) {
      rethrow;
    }
  }

  // 9. Tạo/Cập nhật Profile người dùng trong Database
  Future<void> createUserProfile({
    required String uuid,
    required String email,
    required String fullname,
  }) async {
    try {
      final existingUser = await _supabase.from('users').select().eq('uuid', uuid).maybeSingle();
      if (existingUser == null) {
        await _supabase.from('users').insert({
          'uuid': uuid,
          'email': email,
          'fullname': fullname,
          'total_points': 0,
          'is_premium': false,
        });
      } else {
        await _supabase.from('users').update({'fullname': fullname}).eq('uuid', uuid);
      }
    } catch (e) {
      debugPrint('Lỗi createUserProfile: $e');
    }
  }

  // 10. Lấy thông tin Profile
  Future<Map<String, dynamic>?> getUserProfile(String uuid) async {
    try {
      return await _supabase.from('users').select().eq('uuid', uuid).maybeSingle();
    } catch (e) {
      return null;
    }
  }

  // 11. Quản lý liên hệ khẩn cấp
  Future<List<Map<String, dynamic>>> getEmergencyContacts(int userId) async {
    try {
      final data = await _supabase.from('user_emergency_contacts').select().eq('user_id', userId);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      return [];
    }
  }

  Future<bool> addEmergencyContact(int userId, String name, String phone) async {
    try {
      await _supabase.from('user_emergency_contacts').insert({
        'user_id': userId,
        'contact_name': name,
        'phone_number': phone,
      });
      return true;
    } catch (e) { return false; }
  }

  Future<bool> deleteEmergencyContact(int contactId) async {
    try {
      await _supabase.from('user_emergency_contacts').delete().eq('contact_id', contactId);
      return true;
    } catch (e) { return false; }
  }

  Future<void> signOut() async {
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    await _supabase.auth.signOut();
  }
}
