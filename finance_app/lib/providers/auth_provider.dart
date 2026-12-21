import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_session.dart';
import '../services/api_service.dart';

class AuthProvider with ChangeNotifier {
  final ApiService _api = ApiService();

  UserSession? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isInitialized = false;
  bool _rememberMe = true;

  UserSession? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null && _currentUser!.token.isNotEmpty;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isInitialized => _isInitialized;
  bool get rememberMe => _rememberMe;

  static const String _sessionKey = 'auth_session_data';
  static const String _rememberMeKey = 'auth_remember_me';

  void setRememberMe(bool value) {
    _rememberMe = value;
    notifyListeners();
  }

  /// Check saved session on app launch (called by SplashScreen).
  Future<bool> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      _rememberMe = prefs.getBool(_rememberMeKey) ?? true;

      final sessionJson = prefs.getString(_sessionKey);
      if (sessionJson != null && sessionJson.isNotEmpty && _rememberMe) {
        final data = jsonDecode(sessionJson) as Map<String, dynamic>;
        final session = UserSession.fromJson(data);

        if (session.token.isNotEmpty) {
          _currentUser = session;
          _api.authToken = session.token;
          _api.refreshTokenString = session.refreshToken;

          // Silent background token verification / refresh
          _verifyOrRefreshSessionInBackground(session);

          _isInitialized = true;
          _isLoading = false;
          notifyListeners();
          return true; // Auto-login successful
        }
      }
    } catch (_) {
      // Local session reading error
    } finally {
      _isInitialized = true;
      _isLoading = false;
      notifyListeners();
    }

    return false;
  }

  /// Verifies token or automatically attempts refresh in background without blocking app startup.
  Future<void> _verifyOrRefreshSessionInBackground(UserSession session) async {
    try {
      final isValid = await _api.verifySession(session.token);
      if (!isValid && session.refreshToken.isNotEmpty) {
        final refreshRes = await _api.refreshSession();
        if (refreshRes != null && refreshRes['success'] == true) {
          final updatedSession = session.copyWith(
            token: refreshRes['token'] as String?,
            refreshToken: refreshRes['refreshToken'] as String?,
          );
          _currentUser = updatedSession;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_sessionKey, jsonEncode(updatedSession.toJson()));
          notifyListeners();
        } else if (refreshRes != null && refreshRes['success'] == false) {
          await logout();
        }
      }
    } catch (_) {
      // Offline / network drop: keep current session active
    }
  }

  /// Sign In with Username (or Email) and Password
  Future<bool> login(String usernameOrEmail, String password, {bool? rememberMe}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final shouldRemember = rememberMe ?? _rememberMe;

    try {
      final res = await _api.login(usernameOrEmail.trim(), password);

      final session = UserSession(
        userId: res['userId'] as int? ?? 1,
        fullName: res['fullName'] as String? ?? 'User',
        username: res['username'] as String? ?? usernameOrEmail.trim(),
        email: res['email'] as String?,
        phoneNumber: res['phoneNumber'] as String?,
        token: res['token'] as String? ?? '',
        refreshToken: res['refreshToken'] as String? ?? '',
        monthlySalary: (res['monthlySalary'] as num?)?.toDouble(),
        salaryCreditDay: res['salaryCreditDay'] as int? ?? 1,
      );

      _currentUser = session;
      _api.authToken = session.token;
      _api.refreshTokenString = session.refreshToken;
      _rememberMe = shouldRemember;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_rememberMeKey, shouldRemember);
      if (shouldRemember) {
        await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
      } else {
        await prefs.remove(_sessionKey);
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception:', '').trim();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Register new user with username and password
  Future<bool> register({
    required String fullName,
    required String username,
    String? email,
    required String password,
    required String confirmPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _api.register(
        fullName: fullName,
        username: username,
        email: email,
        password: password,
        confirmPassword: confirmPassword,
      );

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception:', '').trim();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Request password reset
  Future<Map<String, dynamic>?> forgotPassword(String username) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _api.forgotPassword(username.trim());
      _isLoading = false;
      notifyListeners();
      return res;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception:', '').trim();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  /// Complete password reset
  Future<bool> resetPassword({
    required String username,
    required String newPassword,
    required String confirmPassword,
    String? resetToken,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _api.resetPassword(
        username: username,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
        resetToken: resetToken,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception:', '').trim();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Update Profile
  Future<bool> updateProfile(String fullName, String? email) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _api.updateProfile(fullName, email);
      if (_currentUser != null) {
        _currentUser = _currentUser!.copyWith(
          fullName: res['fullName'] as String?,
          email: res['email'] as String?,
          monthlySalary: (res['monthlySalary'] as num?)?.toDouble(),
          salaryCreditDay: res['salaryCreditDay'] as int?,
        );
        final prefs = await SharedPreferences.getInstance();
        if (_rememberMe) {
          await prefs.setString(_sessionKey, jsonEncode(_currentUser!.toJson()));
        }
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception:', '').trim();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Update default recurring monthly salary and credit day
  Future<bool> updateSalary(double monthlySalary, {int salaryCreditDay = 1}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _api.updateSalary(
        monthlySalary: monthlySalary,
        salaryCreditDay: salaryCreditDay,
      );
      if (_currentUser != null) {
        _currentUser = _currentUser!.copyWith(
          monthlySalary: (res['monthlySalary'] as num?)?.toDouble() ?? monthlySalary,
          salaryCreditDay: res['salaryCreditDay'] as int? ?? salaryCreditDay,
        );
        final prefs = await SharedPreferences.getInstance();
        if (_rememberMe) {
          await prefs.setString(_sessionKey, jsonEncode(_currentUser!.toJson()));
        }
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception:', '').trim();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Refreshes user profile & salary from backend
  Future<void> refreshProfile() async {
    try {
      final res = await _api.getProfile();
      if (_currentUser != null) {
        _currentUser = _currentUser!.copyWith(
          fullName: res['fullName'] as String?,
          email: res['email'] as String?,
          monthlySalary: (res['monthlySalary'] as num?)?.toDouble(),
          salaryCreditDay: res['salaryCreditDay'] as int?,
        );
        final prefs = await SharedPreferences.getInstance();
        if (_rememberMe) {
          await prefs.setString(_sessionKey, jsonEncode(_currentUser!.toJson()));
        }
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Explicit user sign out
  Future<void> logout() async {
    try {
      await _api.logout();
    } catch (_) {}

    _currentUser = null;
    _api.authToken = null;
    _api.refreshTokenString = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);

    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
