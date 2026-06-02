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
    // Định danh người dùng trên PostHog để theo dõi DAU/MAU
    Posthog().identify(userId: uuid);
    await fetchUserProfile(uuid);
  }

  Future<void> fetchUserProfile(String uuid) async {
    try {
      final data = await _authService.getUserProfile(uuid);
      if (data != null) {
        _userProfile = UserProfile.fromJson(data);
        
        // Gửi thông tin thuộc tính người dùng để phân tích sâu hơn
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
        // THEO DÕI: Đăng nhập thành công
        Posthog().capture(eventName: 'user_login', properties: {'method': 'email'});
      }
      return true;
    } on AuthException catch (e) {
      _errorMessage = _translateAuthError(e.message);
      // THEO DÕI: Đăng nhập thất bại
      Posthog().capture(eventName: 'user_login_failed', properties: {'error': e.message});
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signInWithGoogle() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final response = await _authService.signInWithGoogle();
      if (response == null) return false;
      _user = response.user;
      if (_user != null) {
        await _authService.createUserProfile(
          uuid: _user!.id,
          email: _user!.email ?? '',
          fullname: _user!.userMetadata?['full_name'] ?? 'User HES',
        );
        await fetchUserProfile(_user!.id);
        // THEO DÕI: Đăng nhập Google thành công
        Posthog().capture(eventName: 'user_login', properties: {'method': 'google'});
      }
      return true;
    } catch (e) {
      _errorMessage = 'Đăng nhập Google thất bại';
      // THEO DÕI: Lỗi đăng nhập Google
      Posthog().capture(eventName: 'user_login_failed', properties: {'method': 'google', 'error': e.toString()});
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
      final response = await _authService.signUp(
        email: email, 
        password: password, 
        fullname: fullname
      );
      _user = response.user;
      
      // THEO DÕI: Bắt đầu đăng ký
      Posthog().capture(eventName: 'user_signup_attempt', properties: {'email': email});

      if (response.session == null) {
        _needsEmailConfirmation = true;
      }
      return true;
    } on AuthException catch (e) {
      _errorMessage = _translateAuthError(e.message);
      // THEO DÕI: Lỗi đăng ký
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
        // THEO DÕI: Xác thực OTP thành công
        Posthog().capture(eventName: 'user_verify_otp_success');
        await signOut();
      }
      return true;
    } on AuthException catch (e) {
      _errorMessage = 'Mã xác thực không chính xác hoặc đã hết hạn';
      // THEO DÕI: Lỗi xác thực OTP
      Posthog().capture(eventName: 'user_verify_otp_failed', properties: {'error': e.message});
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- QUÊN MẬT KHẨU ---

  Future<bool> sendPasswordReset(String email) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _authService.sendPasswordResetEmail(email);
      // THEO DÕI: Yêu cầu quên mật khẩu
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
      // THEO DÕI: Xác thực OTP khôi phục thành công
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
      // THEO DÕI: Đổi mật khẩu thành công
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
    // THEO DÕI: Đăng xuất
    Posthog().capture(eventName: 'user_logout');
    await _authService.signOut();
    _user = null;
    _userProfile = null;
    _emergencyContacts = [];
    Posthog().reset();
    notifyListeners();
  }
}
