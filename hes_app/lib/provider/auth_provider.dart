import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:hes_app/service/auth_service.dart';
import 'package:hes_app/models/user_profile.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  User? _user;
  UserProfile? _userProfile;
  String? _jwtToken;
  bool _isLoading = false;
  String? _errorMessage;

  User? get user => _user;
  UserProfile? get userProfile => _userProfile;
  String? get jwtToken => _jwtToken;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  AuthProvider() {
    _user = _authService.currentUser;
    _jwtToken = _authService.currentToken;
    
    if (_user != null) {
      fetchUserProfile(_user!.id);
    }

    _authService.authStateChanges.listen((data) {
      _user = data.session?.user;
      _jwtToken = data.session?.accessToken;
      if (_user != null) {
        fetchUserProfile(_user!.id);
      } else {
        _userProfile = null;
      }
      notifyListeners();
    });
  }

  Future<void> fetchUserProfile(String uuid) async {
    final data = await _authService.getUserProfile(uuid);
    if (data != null) {
      _userProfile = UserProfile.fromJson(data);
      notifyListeners();
    }
  }

  Future<bool> signIn(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _authService.signIn(email: email, password: password);
      _user = response.user;
      _jwtToken = response.session?.accessToken;
      
      if (_user != null) {
        await fetchUserProfile(_user!.id);
      }
      
      _isLoading = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _errorMessage = _translateAuthError(e.message);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Đã xảy ra lỗi không xác định';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signUp(String email, String password, String fullname) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _authService.signUp(email: email, password: password);
      _user = response.user;
      _jwtToken = response.session?.accessToken;
      
      if (_user != null) {
        // Sau khi Auth đăng ký thành công, ta chèn dữ liệu vào bảng users
        await _authService.createUserProfile(
          uuid: _user!.id,
          email: email,
          fullname: fullname,
        );
        await fetchUserProfile(_user!.id);
      }
      
      _isLoading = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _errorMessage = _translateAuthError(e.message);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Đăng ký thất bại. Vui lòng thử lại';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  String _translateAuthError(String message) {
    if (message.contains('Invalid login credentials')) {
      return 'Email hoặc mật khẩu không chính xác';
    }
    if (message.contains('User already registered')) {
      return 'Email này đã được đăng ký';
    }
    if (message.contains('Password should be at least')) {
      return 'Mật khẩu phải có ít nhất 6 ký tự';
    }
    return message;
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _user = null;
    _userProfile = null;
    _jwtToken = null;
    notifyListeners();
  }
}
