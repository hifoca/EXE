import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:hes_app/service/auth_service.dart';
import 'package:hes_app/models/user_profile.dart';
import 'package:hes_app/models/emergency_contact.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  User? _user;
  UserProfile? _userProfile;
  List<EmergencyContact> _emergencyContacts = [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _needsEmailConfirmation = false;

  User? get user => _user;
  UserProfile? get userProfile => _userProfile;
  List<EmergencyContact> get emergencyContacts => _emergencyContacts;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get needsEmailConfirmation => _needsEmailConfirmation;

  AuthProvider() {
    _user = _authService.currentUser;
    if (_user != null) {
      _initData(_user!.id);
    }

    _authService.authStateChanges.listen((data) {
      final newUser = data.session?.user;
      if (newUser != null && newUser.id != _user?.id) {
        _user = newUser;
        _initData(newUser.id);
      } else if (newUser == null) {
        _user = null;
        _userProfile = null;
        _emergencyContacts = [];
        Posthog().reset(); 
        notifyListeners();
      }
    });
  }

  Future<void> _initData(String uuid) async {
    Posthog().identify(userId: uuid);
    await fetchUserProfile(uuid);
  }

  Future<void> fetchUserProfile(String uuid) async {
    try {
      final data = await _authService.getUserProfile(uuid);
      if (data != null) {
        _userProfile = UserProfile.fromJson(data);
        Posthog().identify(
          userId: uuid,
          userProperties: {
            'email': _userProfile!.email,
            'fullname': _userProfile!.fullname,
            'is_premium': _userProfile!.isPremium,
            'total_points': _userProfile!.totalPoints,
          },
        );
        await fetchEmergencyContacts();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Lỗi fetchUserProfile: $e');
    }
  }

  Future<void> fetchEmergencyContacts() async {
    if (_userProfile == null) return;
    try {
      final data = await _authService.getEmergencyContacts(_userProfile!.userId);
      _emergencyContacts = data.map<EmergencyContact>((e) => EmergencyContact.fromJson(e)).toList();
    } catch (_) {}
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final response = await _authService.signIn(email: email, password: password);
      _user = response.user;
      if (_user != null) {
        await fetchUserProfile(_user!.id);
        Posthog().capture(eventName: 'user_login', properties: {'method': 'email'});
      }
      return true;
    } on AuthException catch (e) {
      _errorMessage = _translateAuthError(e.message);
      Posthog().capture(eventName: 'user_login_failed', properties: {'error': e.message});
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signUp(String email, String password, String fullname) async {
    _isLoading = true;
    _errorMessage = null;
    _needsEmailConfirmation = false;
    notifyListeners();
    try {
      final response = await _authService.signUp(email: email, password: password, fullname: fullname);
      if (response.session != null) {
        _user = response.user;
      } else {
        _user = null;
        _needsEmailConfirmation = true;
      }
      Posthog().capture(eventName: 'user_signup_attempt', properties: {'email': email});
      return true;
    } on AuthException catch (e) {
      _errorMessage = _translateAuthError(e.message);
      Posthog().capture(eventName: 'user_signup_failed', properties: {'error': e.message});
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> verifyOTP(String email, String token, String fullname) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final response = await _authService.verifyEmailOTP(email: email, token: token);
      _user = response.user;
      if (_user != null) {
        await _authService.createUserProfile(uuid: _user!.id, email: email, fullname: fullname);
        Posthog().capture(eventName: 'user_verify_otp_success');
        await signOut();
      }
      return true;
    } on AuthException catch (e) {
      _errorMessage = 'Mã xác thực không chính xác hoặc đã hết hạn';
      Posthog().capture(eventName: 'user_verify_otp_failed', properties: {'error': e.message});
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _authService.sendPasswordResetEmail(email);
      Posthog().capture(eventName: 'password_reset_request', properties: {'email': email});
      return true;
    } catch (_) {
      _errorMessage = 'Không thể gửi yêu cầu khôi phục mật khẩu';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> verifyResetOTP(String email, String token) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _authService.verifyRecoveryOTP(email: email, token: token);
      Posthog().capture(eventName: 'password_reset_otp_success');
      return true;
    } on AuthException catch (_) {
      _errorMessage = 'Mã xác thực khôi phục không chính xác';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateNewPassword(String newPassword) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _authService.updatePassword(newPassword);
      Posthog().capture(eventName: 'password_update_success');
      await signOut(); 
      return true;
    } catch (_) {
      _errorMessage = 'Không thể cập nhật mật khẩu mới';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> resendOTP(String email) async {
    try {
      await _authService.resendOTP(email);
      Posthog().capture(eventName: 'otp_resend_clicked');
    } catch (_) {}
  }

  String _translateAuthError(String message) {
    if (message.contains('Invalid login credentials')) return 'Email hoặc mật khẩu không chính xác';
    if (message.contains('User already registered')) return 'Email này đã được đăng ký trước đó.';
    if (message.contains('Email confirmation required')) return 'Vui lòng xác nhận email trước khi đăng nhập.';
    return 'Lỗi: $message';
  }

  Future<void> signOut() async {
    Posthog().capture(eventName: 'user_logout');
    await _authService.signOut();
    _user = null;
    _userProfile = null;
    _emergencyContacts = [];
    Posthog().reset();
    notifyListeners();
  }

  Future<bool> deleteAccount() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      // 1. Xóa trên Server
      await _authService.deleteAccount();
      
      // 2. ÉP BUỘC xóa sạch Token ở bộ nhớ máy
      await _authService.signOut();
      
      // 3. Làm sạch trạng thái local
      _user = null;
      _userProfile = null;
      _emergencyContacts = [];
      Posthog().capture(eventName: 'user_account_deleted');
      Posthog().reset();
      
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Lỗi xóa tài khoản: $e');
      _isLoading = false;
      _errorMessage = 'Xóa thất bại. Bạn hãy thử đăng xuất rồi đăng nhập lại trước khi xóa.';
      notifyListeners();
      return false;
    }
  }
}
