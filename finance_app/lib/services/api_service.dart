import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/income.dart';
import '../models/expense.dart';
import '../models/budget.dart';
import '../models/savings_goal.dart';
import '../models/savings_transaction.dart';
import '../models/dashboard_summary.dart';
import '../models/savings_summary.dart';
import '../models/reports_summary.dart';
import '../models/notification_item.dart';
import '../models/bill_reminder.dart';
import '../models/notification_preferences.dart';
import '../models/bank_account.dart';
import '../models/statement_import_batch.dart';
import '../models/user_merchant_rule.dart';
import '../config/supabase_config.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  static const String _savedUrlKey = 'custom_api_base_url';

  static const String activeTunnelUrl = 'https://rubber-times-differently-state.trycloudflare.com/api';
  static const String localLanUrl = 'http://10.246.242.44:5000/api';

  /// Default API base URL using our active Cloudflare tunnel for external access
  static String get defaultBaseUrl => activeTunnelUrl;

  String baseUrl = activeTunnelUrl;
  String? authToken;
  String? refreshTokenString;

  Future<void> loadBaseUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_savedUrlKey);

      // 1. Check Supabase app_config for dynamic 24/7 backend URL
      if (SupabaseConfig.isConfigured) {
        try {
          final headers = <String, String>{'apikey': SupabaseConfig.supabaseAnonKey};
          if (SupabaseConfig.supabaseAnonKey.startsWith('eyJ')) {
            headers['Authorization'] = 'Bearer ${SupabaseConfig.supabaseAnonKey}';
          }
          final cfgRes = await http
              .get(
                Uri.parse('${SupabaseConfig.supabaseUrl}/rest/v1/app_config?key=eq.api_base_url&select=value&limit=1'),
                headers: headers,
              )
              .timeout(const Duration(milliseconds: 2500));
          if (cfgRes.statusCode == 200) {
            final rows = jsonDecode(cfgRes.body) as List<dynamic>;
            if (rows.isNotEmpty) {
              final remoteUrl = (rows.first as Map<String, dynamic>)['value']?.toString().trim() ?? '';
              if (remoteUrl.isNotEmpty) {
                final ping = await http
                    .get(Uri.parse('$remoteUrl/dashboard/summary'))
                    .timeout(const Duration(milliseconds: 2500));
                if (ping.statusCode == 200 || ping.statusCode == 401) {
                  baseUrl = remoteUrl;
                  await prefs.setString(_savedUrlKey, baseUrl);
                  return;
                }
              }
            }
          }
        } catch (_) {}
      }

      // 2. If user saved a custom non-ephemeral URL (e.g. self-hosted LAN IP or dedicated domain), verify it
      if (saved != null && 
          saved.isNotEmpty && 
          !saved.contains('trycloudflare.com')) {
        try {
          final ping = await http
              .get(Uri.parse('$saved/dashboard/summary'))
              .timeout(const Duration(milliseconds: 2500));
          if (ping.statusCode == 200 || ping.statusCode == 401) {
            baseUrl = saved;
            return;
          }
        } catch (_) {}
      }

      // Check active cloud tunnel first (works seamlessly on 4G/5G cellular + Wi-Fi)
      try {
        final ping = await http
            .get(Uri.parse('$activeTunnelUrl/dashboard/summary'))
            .timeout(const Duration(milliseconds: 3000));
        if (ping.statusCode == 200 || ping.statusCode == 401) {
          baseUrl = activeTunnelUrl;
          await prefs.setString(_savedUrlKey, baseUrl);
          return;
        }
      } catch (_) {}

      // Fallback to local LAN if tunnel is unreachable but on same local Wi-Fi
      try {
        final ping = await http
            .get(Uri.parse('$localLanUrl/dashboard/summary'))
            .timeout(const Duration(milliseconds: 1000));
        if (ping.statusCode == 200 || ping.statusCode == 401) {
          baseUrl = localLanUrl;
          await prefs.setString(_savedUrlKey, baseUrl);
          return;
        }
      } catch (_) {}

      baseUrl = activeTunnelUrl;
      await prefs.setString(_savedUrlKey, baseUrl);
    } catch (_) {
      baseUrl = activeTunnelUrl;
    }
  }

  Future<void> saveBaseUrl(String url) async {
    baseUrl = url;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_savedUrlKey, url);
    } catch (_) {}
  }

  String formatNetworkError(dynamic e) {
    final str = e.toString();
    if (str.contains('TimeoutException') ||
        str.contains('SocketException') ||
        str.contains('Connection refused') ||
        str.contains('Failed host lookup')) {
      return 'Unable to reach backend server. Please check your network connection.';
    }
    if (str.contains('502') || str.contains('Bad Gateway') || str.contains('Unexpected character')) {
      return 'Server is reconnecting. Please wait a moment and try again.';
    }
    return str.replaceAll('Exception:', '').trim();
  }

  Map<String, String> get _headers {
    final map = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (authToken != null && authToken!.isNotEmpty) {
      map['Authorization'] = 'Bearer $authToken';
    }
    return map;
  }

  // --- Authentication ---

  /// Sign in with username (or email) and password
  Future<Map<String, dynamic>> login(String usernameOrEmail, String password) async {
    try {
      final uri = Uri.parse('$baseUrl/auth/login');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': usernameOrEmail.trim(),
          'email': usernameOrEmail.contains('@') ? usernameOrEmail.trim() : null,
          'password': password,
        }),
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['success'] == true) {
        authToken = data['token'] as String?;
        refreshTokenString = data['refreshToken'] as String?;
        return data;
      } else {
        throw Exception(data['message'] ?? 'Invalid username or password.');
      }
    } catch (e) {
      throw Exception(formatNetworkError(e));
    }
  }

  /// Register new user with username and password (NO OTP)
  Future<Map<String, dynamic>> register({
    required String fullName,
    required String username,
    String? email,
    required String password,
    required String confirmPassword,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/auth/register');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'fullName': fullName.trim(),
          'username': username.trim(),
          'email': (email != null && email.trim().isNotEmpty) ? email.trim() : null,
          'password': password,
          'confirmPassword': confirmPassword,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 502 || response.statusCode == 503 || response.statusCode == 504) {
        throw Exception('Server is temporarily reconnecting. Please wait a few seconds and try again.');
      }

      Map<String, dynamic> data;
      try {
        data = jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {
        throw Exception('Registration failed (HTTP ${response.statusCode}). Please try again.');
      }

      if (response.statusCode == 200 && data['success'] == true) {
        authToken = data['token'] as String?;
        refreshTokenString = data['refreshToken'] as String?;
        return data;
      } else {
        throw Exception(data['message'] ?? 'Registration failed.');
      }
    } catch (e) {
      throw Exception(formatNetworkError(e));
    }
  }

  /// Request password reset for username
  Future<Map<String, dynamic>> forgotPassword(String username) async {
    try {
      final uri = Uri.parse('$baseUrl/auth/forgot-password');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username.trim()}),
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['success'] != false) {
        return data;
      } else {
        throw Exception(data['message'] ?? 'User account not found.');
      }
    } catch (e) {
      throw Exception(formatNetworkError(e));
    }
  }

  /// Reset password without OTP
  Future<Map<String, dynamic>> resetPassword({
    required String username,
    required String newPassword,
    required String confirmPassword,
    String? resetToken,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/auth/reset-password');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username.trim(),
          'newPassword': newPassword,
          'confirmPassword': confirmPassword,
          'resetToken': resetToken,
        }),
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['success'] != false) {
        return data;
      } else {
        throw Exception(data['message'] ?? 'Failed to reset password.');
      }
    } catch (e) {
      throw Exception(formatNetworkError(e));
    }
  }

  /// Automatically refreshes the session token using the refresh token.
  Future<Map<String, dynamic>?> refreshSession() async {
    if (refreshTokenString == null || refreshTokenString!.isEmpty) return null;

    try {
      final uri = Uri.parse('$baseUrl/auth/refresh-token');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'token': authToken ?? '',
          'refreshToken': refreshTokenString,
        }),
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        authToken = data['token'] as String?;
        refreshTokenString = data['refreshToken'] as String?;
        return data;
      }
    } catch (_) {}
    return null;
  }

  /// Explicitly signs out and revokes the session on the backend.
  Future<void> logout() async {
    try {
      if (refreshTokenString != null && refreshTokenString!.isNotEmpty) {
        final uri = Uri.parse('$baseUrl/auth/logout');
        await http.post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'token': authToken ?? '',
            'refreshToken': refreshTokenString,
          }),
        ).timeout(const Duration(seconds: 4));
      }
    } catch (_) {}
    authToken = null;
    refreshTokenString = null;
  }

  /// Fetches user profile
  Future<Map<String, dynamic>> getProfile() async {
    final uri = Uri.parse('$baseUrl/auth/profile');
    final response = await http.get(uri, headers: _headers);
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Failed to load profile.');
    }
  }

  /// Updates user profile
  Future<Map<String, dynamic>> updateProfile(String fullName, String? email) async {
    final uri = Uri.parse('$baseUrl/auth/profile');
    final response = await http.put(
      uri,
      headers: _headers,
      body: jsonEncode({'fullName': fullName, 'email': email}),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Failed to update profile.');
    }
  }

  /// Fetches monthly salary configuration
  Future<Map<String, dynamic>> getSalary() async {
    try {
      final uri = Uri.parse('$baseUrl/auth/salary');
      final response = await http.get(uri, headers: _headers);
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['success'] != false) {
        return data;
      } else {
        throw Exception(data['message'] ?? 'Failed to load salary');
      }
    } catch (e) {
      throw Exception(formatNetworkError(e));
    }
  }

  /// Updates recurring monthly salary and credit day
  Future<Map<String, dynamic>> updateSalary({
    required double monthlySalary,
    int salaryCreditDay = 1,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/auth/salary');
      final response = await http.post(
        uri,
        headers: _headers,
        body: jsonEncode({
          'monthlySalary': monthlySalary,
          'salaryCreditDay': salaryCreditDay,
        }),
      );
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['success'] != false) {
        return data;
      } else {
        throw Exception(data['message'] ?? 'Failed to update salary');
      }
    } catch (e) {
      throw Exception(formatNetworkError(e));
    }
  }

  Future<bool> verifySession(String token) async {
    try {
      final uri = Uri.parse('$baseUrl/auth/verify');
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // --- Notifications & Smart Alerts ---

  Future<Map<String, dynamic>> getNotifications() async {
    try {
      final uri = Uri.parse('$baseUrl/notifications');
      final response = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final list = (data['notifications'] as List<dynamic>?)
                ?.map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [];
        return {
          'unreadCount': data['unreadCount'] as int? ?? 0,
          'notifications': list,
        };
      } else {
        throw Exception('Failed to load notifications.');
      }
    } catch (e) {
      throw Exception(formatNetworkError(e));
    }
  }

  Future<bool> markNotificationAsRead(int id) async {
    try {
      final uri = Uri.parse('$baseUrl/notifications/$id/read');
      final response = await http.put(uri, headers: _headers);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<bool> markAllNotificationsAsRead() async {
    try {
      final uri = Uri.parse('$baseUrl/notifications/read-all');
      final response = await http.put(uri, headers: _headers);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteNotification(int id) async {
    try {
      final uri = Uri.parse('$baseUrl/notifications/$id');
      final response = await http.delete(uri, headers: _headers);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<NotificationPreferences> getNotificationPreferences() async {
    try {
      final uri = Uri.parse('$baseUrl/notifications/preferences');
      final response = await http.get(uri, headers: _headers);
      if (response.statusCode == 200) {
        return NotificationPreferences.fromJson(jsonDecode(response.body));
      }
      return NotificationPreferences();
    } catch (_) {
      return NotificationPreferences();
    }
  }

  Future<NotificationPreferences> updateNotificationPreferences(NotificationPreferences prefs) async {
    try {
      final uri = Uri.parse('$baseUrl/notifications/preferences');
      final response = await http.put(
        uri,
        headers: _headers,
        body: jsonEncode(prefs.toJson()),
      );
      if (response.statusCode == 200) {
        return NotificationPreferences.fromJson(jsonDecode(response.body));
      }
      return prefs;
    } catch (e) {
      throw Exception(formatNetworkError(e));
    }
  }

  // --- Bill Reminders ---

  Future<List<BillReminder>> getBillReminders() async {
    try {
      final uri = Uri.parse('$baseUrl/reminders');
      final response = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final List<dynamic> list = jsonDecode(response.body);
        return list.map((e) => BillReminder.fromJson(e as Map<String, dynamic>)).toList();
      } else {
        throw Exception('Failed to load bill reminders.');
      }
    } catch (e) {
      throw Exception(formatNetworkError(e));
    }
  }

  Future<BillReminder> createBillReminder(BillReminder reminder) async {
    try {
      final uri = Uri.parse('$baseUrl/reminders');
      final response = await http.post(
        uri,
        headers: _headers,
        body: jsonEncode(reminder.toJson()),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return BillReminder.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('Failed to save bill reminder.');
      }
    } catch (e) {
      throw Exception(formatNetworkError(e));
    }
  }

  Future<BillReminder> updateBillReminder(BillReminder reminder) async {
    try {
      final uri = Uri.parse('$baseUrl/reminders/${reminder.id}');
      final response = await http.put(
        uri,
        headers: _headers,
        body: jsonEncode(reminder.toJson()),
      );
      if (response.statusCode == 200) {
        return BillReminder.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('Failed to update bill reminder.');
      }
    } catch (e) {
      throw Exception(formatNetworkError(e));
    }
  }

  Future<bool> deleteBillReminder(int id) async {
    try {
      final uri = Uri.parse('$baseUrl/reminders/$id');
      final response = await http.delete(uri, headers: _headers);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // --- Dashboard Summary ---
  Future<DashboardSummary> getDashboardSummary({int? year, int? month}) async {
    final queryParams = <String, String>{};
    if (year != null) queryParams['year'] = year.toString();
    if (month != null) queryParams['month'] = month.toString();

    final uri = Uri.parse('$baseUrl/dashboard/summary').replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
    final response = await http.get(uri, headers: _headers);

    if (response.statusCode == 200) {
      return DashboardSummary.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load dashboard summary: ${response.body}');
    }
  }

  // --- Incomes ---
  Future<List<Income>> getIncomes({int? year, int? month}) async {
    final queryParams = <String, String>{};
    if (year != null) queryParams['year'] = year.toString();
    if (month != null) queryParams['month'] = month.toString();

    final uri = Uri.parse('$baseUrl/incomes').replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
    final response = await http.get(uri, headers: _headers);

    if (response.statusCode == 200) {
      final List<dynamic> list = jsonDecode(response.body);
      return list.map((e) => Income.fromJson(e as Map<String, dynamic>)).toList();
    } else {
      throw Exception('Failed to load incomes: ${response.body}');
    }
  }

  Future<Income> createIncome(Income income) async {
    final uri = Uri.parse('$baseUrl/incomes');
    final response = await http.post(
      uri,
      headers: _headers,
      body: jsonEncode(income.toJson()),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Income.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to create income: ${response.body}');
    }
  }

  Future<Income> updateIncome(Income income) async {
    final uri = Uri.parse('$baseUrl/incomes/${income.id}');
    final response = await http.put(
      uri,
      headers: _headers,
      body: jsonEncode(income.toJson()),
    );

    if (response.statusCode == 200) {
      return Income.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to update income: ${response.body}');
    }
  }

  Future<bool> deleteIncome(int id) async {
    final uri = Uri.parse('$baseUrl/incomes/$id');
    final response = await http.delete(uri, headers: _headers);
    return response.statusCode == 200;
  }

  // --- Expenses ---
  Future<List<Expense>> getExpenses({int? year, int? month, String? category}) async {
    final queryParams = <String, String>{};
    if (year != null) queryParams['year'] = year.toString();
    if (month != null) queryParams['month'] = month.toString();
    if (category != null && category.isNotEmpty) queryParams['category'] = category;

    final uri = Uri.parse('$baseUrl/expenses').replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
    final response = await http.get(uri, headers: _headers);

    if (response.statusCode == 200) {
      final List<dynamic> list = jsonDecode(response.body);
      return list.map((e) => Expense.fromJson(e as Map<String, dynamic>)).toList();
    } else {
      throw Exception('Failed to load expenses: ${response.body}');
    }
  }

  Future<Expense> createExpense(Expense expense) async {
    final uri = Uri.parse('$baseUrl/expenses');
    final response = await http.post(
      uri,
      headers: _headers,
      body: jsonEncode(expense.toJson()),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Expense.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to create expense: ${response.body}');
    }
  }

  Future<Expense> updateExpense(Expense expense) async {
    final uri = Uri.parse('$baseUrl/expenses/${expense.id}');
    final response = await http.put(
      uri,
      headers: _headers,
      body: jsonEncode(expense.toJson()),
    );

    if (response.statusCode == 200) {
      return Expense.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to update expense: ${response.body}');
    }
  }

  Future<bool> deleteExpense(int id) async {
    final uri = Uri.parse('$baseUrl/expenses/$id');
    final response = await http.delete(uri, headers: _headers);
    return response.statusCode == 200;
  }

  // --- Savings ---
  Future<SavingsSummary> getSavingsSummary({int? year, int? month}) async {
    final queryParams = <String, String>{};
    if (year != null) queryParams['year'] = year.toString();
    if (month != null) queryParams['month'] = month.toString();

    final uri = Uri.parse('$baseUrl/savings/summary').replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
    final response = await http.get(uri, headers: _headers);

    if (response.statusCode == 200) {
      return SavingsSummary.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load savings summary: ${response.body}');
    }
  }

  // --- Savings Transactions ---
  Future<List<SavingsTransaction>> getSavingsTransactions({int? year, int? month}) async {
    final queryParams = <String, String>{};
    if (year != null) queryParams['year'] = year.toString();
    if (month != null) queryParams['month'] = month.toString();

    final uri = Uri.parse('$baseUrl/savings/transactions').replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
    final response = await http.get(uri, headers: _headers);

    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list.map((e) => SavingsTransaction.fromJson(e as Map<String, dynamic>)).toList();
    } else {
      throw Exception('Failed to load savings transactions: ${response.body}');
    }
  }

  Future<SavingsTransaction> createSavingsTransaction(SavingsTransaction tx) async {
    final uri = Uri.parse('$baseUrl/savings/transactions');
    final response = await http.post(
      uri,
      headers: _headers,
      body: jsonEncode(tx.toJson()),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return SavingsTransaction.fromJson(jsonDecode(response.body));
    } else {
      try {
        final err = jsonDecode(response.body);
        throw Exception(err['message'] ?? 'Failed to save savings transaction');
      } catch (e) {
        throw Exception(response.body);
      }
    }
  }

  Future<SavingsTransaction> updateSavingsTransaction(SavingsTransaction tx) async {
    final uri = Uri.parse('$baseUrl/savings/transactions/${tx.id}');
    final response = await http.put(
      uri,
      headers: _headers,
      body: jsonEncode(tx.toJson()),
    );

    if (response.statusCode == 200) {
      return SavingsTransaction.fromJson(jsonDecode(response.body));
    } else {
      try {
        final err = jsonDecode(response.body);
        throw Exception(err['message'] ?? 'Failed to update savings transaction');
      } catch (e) {
        throw Exception(response.body);
      }
    }
  }

  Future<bool> deleteSavingsTransaction(int id) async {
    final uri = Uri.parse('$baseUrl/savings/transactions/$id');
    final response = await http.delete(uri, headers: _headers);
    return response.statusCode == 200;
  }

  // --- Budget Management ---
  Future<BudgetSummary> getBudgets({int? month, int? year}) async {
    final queryParams = <String, String>{};
    if (month != null) queryParams['month'] = month.toString();
    if (year != null) queryParams['year'] = year.toString();

    final uri = Uri.parse('$baseUrl/budgets').replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
    final response = await http.get(uri, headers: _headers);

    if (response.statusCode == 200) {
      return BudgetSummary.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load budgets: ${response.body}');
    }
  }

  Future<BudgetItem> setBudget({
    required String category,
    required double monthlyLimit,
    int? month,
    int? year,
  }) async {
    final uri = Uri.parse('$baseUrl/budgets');
    final response = await http.post(
      uri,
      headers: _headers,
      body: jsonEncode({
        'category': category,
        'monthlyLimit': monthlyLimit,
        'month': month ?? DateTime.now().month,
        'year': year ?? DateTime.now().year,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return BudgetItem.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to save budget: ${response.body}');
    }
  }

  Future<bool> deleteBudget(int id) async {
    final uri = Uri.parse('$baseUrl/budgets/$id');
    final response = await http.delete(uri, headers: _headers);
    return response.statusCode == 200;
  }

  // --- Savings Goals ---
  Future<List<SavingsGoal>> getSavingsGoals() async {
    final uri = Uri.parse('$baseUrl/savings/goals');
    final response = await http.get(uri, headers: _headers);

    if (response.statusCode == 200) {
      final List<dynamic> list = jsonDecode(response.body);
      return list.map((e) => SavingsGoal.fromJson(e as Map<String, dynamic>)).toList();
    } else {
      throw Exception('Failed to load savings goals: ${response.body}');
    }
  }

  Future<SavingsGoal> createSavingsGoal(SavingsGoal goal) async {
    final uri = Uri.parse('$baseUrl/savings/goals');
    final response = await http.post(
      uri,
      headers: _headers,
      body: jsonEncode(goal.toJson()),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return SavingsGoal.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to create savings goal: ${response.body}');
    }
  }

  Future<SavingsGoal> updateSavingsGoal(SavingsGoal goal) async {
    final uri = Uri.parse('$baseUrl/savings/goals/${goal.id}');
    final response = await http.put(
      uri,
      headers: _headers,
      body: jsonEncode(goal.toJson()),
    );

    if (response.statusCode == 200) {
      return SavingsGoal.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to update savings goal: ${response.body}');
    }
  }

  Future<bool> deleteSavingsGoal(int id) async {
    final uri = Uri.parse('$baseUrl/savings/goals/$id');
    final response = await http.delete(uri, headers: _headers);
    return response.statusCode == 200;
  }

  // --- Reports ---
  Future<ReportsSummary> getReportsSummary({int? year, int? month}) async {
    final queryParams = <String, String>{};
    if (year != null) queryParams['year'] = year.toString();
    if (month != null) queryParams['month'] = month.toString();

    final uri = Uri.parse('$baseUrl/reports/summary').replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
    final response = await http.get(uri, headers: _headers);

    if (response.statusCode == 200) {
      return ReportsSummary.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load reports: ${response.body}');
    }
  }

  // --- Smart Bank Statement Import APIs ---

  /// Upload statement file (bytes + filename) with multipart/form-data
  Future<Map<String, dynamic>> uploadStatementFile({
    required List<int> bytes,
    required String fileName,
    int? bankAccountId,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/StatementImport/upload');
      final request = http.MultipartRequest('POST', uri);

      if (authToken != null && authToken!.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $authToken';
      }

      final multipartFile = http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: fileName,
      );
      request.files.add(multipartFile);

      if (bankAccountId != null) {
        request.fields['bankAccountId'] = bankAccountId.toString();
      }

      final streamedResponse = await request.send().timeout(const Duration(seconds: 60));
      final responseBody = await streamedResponse.stream.bytesToString();

      if (streamedResponse.statusCode == 502 || streamedResponse.statusCode == 503 || streamedResponse.statusCode == 504) {
        throw Exception('Server is temporarily reconnecting. Please wait a few seconds and try again.');
      }

      Map<String, dynamic> data;
      try {
        data = jsonDecode(responseBody) as Map<String, dynamic>;
      } catch (_) {
        throw Exception('Server returned HTTP ${streamedResponse.statusCode}. Please try again.');
      }

      if (streamedResponse.statusCode == 200 && data['success'] == true) {
        return data;
      } else {
        throw Exception(data['message'] ?? 'Failed to process statement: HTTP ${streamedResponse.statusCode}');
      }
    } catch (e) {
      throw Exception(formatNetworkError(e));
    }
  }

  /// Submit custom column mapping for unfamiliar statement formats
  Future<Map<String, dynamic>> mapStatementColumns({
    required int batchId,
    required Map<String, dynamic> mapping,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/StatementImport/map-columns');
      final body = {'batchId': batchId, ...mapping};
      final response = await http.post(
        uri,
        headers: _headers,
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 30));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['success'] != false) {
        return data;
      } else {
        throw Exception(data['message'] ?? 'Failed to apply column mapping.');
      }
    } catch (e) {
      throw Exception(formatNetworkError(e));
    }
  }

  /// Confirm and atomically commit selected transactions into Incomes, Expenses, and Bank Accounts
  Future<Map<String, dynamic>> confirmStatementImport({
    required int batchId,
    int? bankAccountId,
    List<int>? selectedTransactionIds,
    List<Map<String, dynamic>>? newRules,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/StatementImport/confirm');
      final body = {
        'batchId': batchId,
        'bankAccountId': bankAccountId,
        'selectedTransactionIds': selectedTransactionIds,
        'newRulesToLearn': newRules,
      };

      final response = await http.post(
        uri,
        headers: _headers,
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 30));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['success'] != false) {
        return data;
      } else {
        throw Exception(data['message'] ?? 'Failed to confirm import.');
      }
    } catch (e) {
      throw Exception(formatNetworkError(e));
    }
  }

  /// Fetch past statement import history
  Future<List<StatementImportBatch>> getStatementImportHistory() async {
    try {
      final uri = Uri.parse('$baseUrl/StatementImport/history');
      final response = await http.get(uri, headers: _headers);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final list = data['data'] as List<dynamic>? ?? [];
        return list.map((e) => StatementImportBatch.fromJson(e as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  /// Fetch batch details with all review transactions
  Future<StatementImportBatch?> getStatementBatchDetails(int batchId) async {
    try {
      final uri = Uri.parse('$baseUrl/StatementImport/batches/$batchId');
      final response = await http.get(uri, headers: _headers);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['data'] != null) {
          return StatementImportBatch.fromJson(data['data'] as Map<String, dynamic>);
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Get associated transaction counts before deleting an import batch
  Future<Map<String, int>?> getDeleteStatementImpact(int batchId) async {
    try {
      final uri = Uri.parse('$baseUrl/StatementImport/batches/$batchId/impact');
      final response = await http.get(uri, headers: _headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return {
          'expenses': data['associatedExpensesCount'] as int? ?? 0,
          'incomes': data['associatedIncomesCount'] as int? ?? 0,
          'total': data['totalAssociatedTransactions'] as int? ?? 0,
        };
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Delete an import batch with option to delete associated transactions
  Future<Map<String, dynamic>> deleteStatementBatch(int batchId, {bool deleteTransactions = false}) async {
    try {
      final uri = Uri.parse('$baseUrl/StatementImport/batches/$batchId?deleteTransactions=$deleteTransactions');
      final response = await http.delete(uri, headers: _headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return {
          'success': true,
          'message': data['message'] ?? 'Statement deleted successfully.',
          'totalDeleted': data['totalDeleted'] ?? 0,
        };
      }
      final data = jsonDecode(response.body);
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to delete statement.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error: $e',
      };
    }
  }

  /// Update an extracted transaction before confirming
  Future<bool> updateImportedTransaction(int txnId, Map<String, dynamic> updateData) async {
    try {
      final uri = Uri.parse('$baseUrl/StatementImport/transactions/$txnId');
      final response = await http.put(
        uri,
        headers: _headers,
        body: jsonEncode(updateData),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Get smart import reports (top merchants, breakdown)
  Future<Map<String, dynamic>?> getStatementImportReports() async {
    try {
      final uri = Uri.parse('$baseUrl/StatementImport/reports');
      final response = await http.get(uri, headers: _headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['data'] as Map<String, dynamic>?;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // --- Bank Accounts Management ---
  Future<List<BankAccount>> getBankAccounts() async {
    try {
      final uri = Uri.parse('$baseUrl/BankAccounts');
      final response = await http.get(uri, headers: _headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final list = data['data'] as List<dynamic>? ?? [];
        return list.map((e) => BankAccount.fromJson(e as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<bool> createBankAccount(Map<String, dynamic> accountData) async {
    try {
      final uri = Uri.parse('$baseUrl/BankAccounts');
      final response = await http.post(uri, headers: _headers, body: jsonEncode(accountData));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteBankAccount(int id) async {
    try {
      final uri = Uri.parse('$baseUrl/BankAccounts/$id');
      final response = await http.delete(uri, headers: _headers);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // --- User Merchant Categorization Rules ---
  Future<List<UserMerchantRule>> getMerchantRules() async {
    try {
      final uri = Uri.parse('$baseUrl/MerchantRules');
      final response = await http.get(uri, headers: _headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final list = data['data'] as List<dynamic>? ?? [];
        return list.map((e) => UserMerchantRule.fromJson(e as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<bool> createMerchantRule(Map<String, dynamic> ruleData) async {
    try {
      final uri = Uri.parse('$baseUrl/MerchantRules');
      final response = await http.post(uri, headers: _headers, body: jsonEncode(ruleData));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteMerchantRule(int id) async {
    try {
      final uri = Uri.parse('$baseUrl/MerchantRules/$id');
      final response = await http.delete(uri, headers: _headers);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Checks for the latest APK release from the backend
  Future<Map<String, dynamic>?> getLatestAppRelease() async {
    try {
      final uri = Uri.parse('$baseUrl/app/latest-release');
      final response = await http.get(uri).timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
