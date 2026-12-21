import 'dart:async';
import 'package:flutter/material.dart';
import '../models/income.dart';
import '../models/expense.dart';
import '../models/budget.dart';
import '../models/savings_goal.dart';
import '../models/savings_transaction.dart';
import '../models/dashboard_summary.dart';
import '../models/savings_summary.dart';
import '../models/reports_summary.dart';
import '../models/loan.dart';
import '../models/purchase_plan.dart';
import '../models/notification_item.dart';
import '../models/bill_reminder.dart';
import '../models/notification_preferences.dart';
import '../services/api_service.dart';
import '../services/push_notification_service.dart';

class FinanceProvider with ChangeNotifier {
  final ApiService _api = ApiService();

  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;

  int get selectedYear => _selectedYear;
  int get selectedMonth => _selectedMonth;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  DashboardSummary _dashboard = DashboardSummary.empty();
  DashboardSummary get dashboard => _dashboard;

  List<Income> _incomes = [];
  List<Income> get incomes => _incomes;

  List<Expense> _expenses = [];
  List<Expense> get expenses => _expenses;

  BudgetSummary _budgetSummary = BudgetSummary(
    month: DateTime.now().month,
    year: DateTime.now().year,
    totalBudget: 0,
    totalSpent: 0,
    totalRemaining: 0,
    totalUtilizationPercentage: 0,
    isAlert80: false,
    isExceeded: false,
    budgets: [],
  );
  BudgetSummary get budgetSummary => _budgetSummary;

  List<SavingsGoal> _savingsGoals = [];
  List<SavingsGoal> get savingsGoals => _savingsGoals;

  SavingsSummary _savings = SavingsSummary.empty();
  SavingsSummary get savings => _savings;

  List<SavingsTransaction> _savingsTransactions = [];
  List<SavingsTransaction> get savingsTransactions => _savingsTransactions;

  ReportsSummary _reports = ReportsSummary.empty();
  ReportsSummary get reports => _reports;

  // Smart Notifications & Reminders State
  List<NotificationItem> _notifications = [];
  List<NotificationItem> get notifications => _notifications;

  final Set<int> _knownNotificationIds = <int>{};
  bool _notificationsInitialized = false;

  int _unreadNotificationCount = 0;
  int get unreadNotificationCount => _unreadNotificationCount;

  List<BillReminder> _reminders = [];
  List<BillReminder> get reminders => _reminders;

  NotificationPreferences _notificationPreferences = NotificationPreferences();
  NotificationPreferences get notificationPreferences => _notificationPreferences;

  // Preserved for backward compatibility with existing tests
  final List<Loan> _loans = [];
  List<Loan> get loans => _loans;
  final List<PurchasePlan> _purchasePlans = [];
  List<PurchasePlan> get purchasePlans => _purchasePlans;

  /// Resets all financial state to fresh empty user defaults (called on logout/account switch)
  void clear() {
    _dashboard = DashboardSummary.empty();
    _incomes = [];
    _expenses = [];
    _budgetSummary = BudgetSummary(
      month: DateTime.now().month,
      year: DateTime.now().year,
      totalBudget: 0,
      totalSpent: 0,
      totalRemaining: 0,
      totalUtilizationPercentage: 0,
      isAlert80: false,
      isExceeded: false,
      budgets: [],
    );
    _savingsGoals = [];
    _savings = SavingsSummary.empty();
    _savingsTransactions = [];
    _reports = ReportsSummary.empty();
    _notifications = [];
    _unreadNotificationCount = 0;
    _reminders = [];
    _notificationPreferences = NotificationPreferences();
    _loans.clear();
    _purchasePlans.clear();
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }

  void setSelectedMonth(int year, int month) {
    _selectedYear = year;
    _selectedMonth = month;
    notifyListeners();
    refreshAll();
  }

  void previousMonth() {
    if (_selectedMonth == 1) {
      _selectedMonth = 12;
      _selectedYear--;
    } else {
      _selectedMonth--;
    }
    notifyListeners();
    refreshAll();
  }

  void nextMonth() {
    if (_selectedMonth == 12) {
      _selectedMonth = 1;
      _selectedYear++;
    } else {
      _selectedMonth++;
    }
    notifyListeners();
    refreshAll();
  }

  void resetToCurrentMonth() {
    final now = DateTime.now();
    if (_selectedYear != now.year || _selectedMonth != now.month) {
      _selectedYear = now.year;
      _selectedMonth = now.month;
      notifyListeners();
      refreshAll();
    }
  }

  Future<void> refreshAll() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await Future.wait([
        loadDashboard(),
        loadIncomes(),
        loadExpenses(),
        loadBudgets(),
        loadSavings(),
        loadSavingsGoals(),
        loadSavingsTransactions(),
        loadReports(),
        fetchNotifications(),
        fetchReminders(),
      ]);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- Dashboard ---
  Future<void> loadDashboard() async {
    try {
      _dashboard = await _api.getDashboardSummary(
        year: _selectedYear,
        month: _selectedMonth,
      );
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  // --- Incomes ---
  Future<void> loadIncomes() async {
    try {
      _incomes = await _api.getIncomes(
        year: _selectedYear,
        month: _selectedMonth,
      );
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<bool> addIncome(Income income) async {
    try {
      await _api.createIncome(income);
      unawaited(fetchNotifications());
      unawaited(refreshAll());
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateIncome(Income income) async {
    try {
      await _api.updateIncome(income);
      unawaited(fetchNotifications());
      unawaited(refreshAll());
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteIncome(int id) async {
    try {
      final ok = await _api.deleteIncome(id);
      if (ok) unawaited(refreshAll());
      return ok;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // --- Expenses ---
  Future<void> loadExpenses({DateTime? filterDate, String? filterCategory}) async {
    try {
      _expenses = await _api.getExpenses(
        year: _selectedYear,
        month: _selectedMonth,
        category: filterCategory,
      );
      if (filterDate != null) {
        _expenses = _expenses.where((e) =>
          e.date.year == filterDate.year &&
          e.date.month == filterDate.month &&
          e.date.day == filterDate.day
        ).toList();
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<bool> addExpense(Expense expense) async {
    try {
      await _api.createExpense(expense);
      unawaited(fetchNotifications());
      unawaited(refreshAll());
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateExpense(Expense expense) async {
    try {
      await _api.updateExpense(expense);
      unawaited(fetchNotifications());
      unawaited(refreshAll());
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteExpense(int id) async {
    try {
      final ok = await _api.deleteExpense(id);
      if (ok) unawaited(refreshAll());
      return ok;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // --- Budget Management ---
  Future<void> loadBudgets() async {
    try {
      _budgetSummary = await _api.getBudgets(
        year: _selectedYear,
        month: _selectedMonth,
      );
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<bool> setBudget({
    required String category,
    required double monthlyLimit,
  }) async {
    try {
      await _api.setBudget(
        category: category,
        monthlyLimit: monthlyLimit,
        year: _selectedYear,
        month: _selectedMonth,
      );
      await loadBudgets();
      await loadDashboard();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteBudget(int id) async {
    try {
      final ok = await _api.deleteBudget(id);
      if (ok) await loadBudgets();
      return ok;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // --- Savings & Savings Goals ---
  Future<void> loadSavings() async {
    try {
      _savings = await _api.getSavingsSummary(
        year: _selectedYear,
        month: _selectedMonth,
      );
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> loadSavingsGoals() async {
    try {
      _savingsGoals = await _api.getSavingsGoals();
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<bool> createSavingsGoal(SavingsGoal goal) async {
    try {
      await _api.createSavingsGoal(goal);
      await loadSavingsGoals();
      await fetchNotifications();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateSavingsGoal(SavingsGoal goal) async {
    try {
      await _api.updateSavingsGoal(goal);
      await loadSavingsGoals();
      await fetchNotifications();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteSavingsGoal(int id) async {
    try {
      final ok = await _api.deleteSavingsGoal(id);
      if (ok) await loadSavingsGoals();
      return ok;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // --- Savings Transactions ---
  Future<void> loadSavingsTransactions({int? year, int? month}) async {
    try {
      _savingsTransactions = await _api.getSavingsTransactions(
        year: year ?? _selectedYear,
        month: month ?? _selectedMonth,
      );
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<bool> addSavingsTransaction(SavingsTransaction tx) async {
    try {
      await _api.createSavingsTransaction(tx);
      await refreshAll();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateSavingsTransaction(SavingsTransaction tx) async {
    try {
      await _api.updateSavingsTransaction(tx);
      await refreshAll();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteSavingsTransaction(int id) async {
    try {
      final ok = await _api.deleteSavingsTransaction(id);
      if (ok) await refreshAll();
      return ok;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // --- Reports ---
  Future<void> loadReports() async {
    try {
      _reports = await _api.getReportsSummary(
        year: _selectedYear,
        month: _selectedMonth,
      );
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  // --- Smart Notifications ---
  Future<void> fetchNotifications() async {
    try {
      final res = await _api.getNotifications();
      _unreadNotificationCount = res['unreadCount'] as int? ?? 0;
      final incoming = res['notifications'] as List<NotificationItem>? ?? [];

      if (!_notificationsInitialized) {
        for (final n in incoming) {
          _knownNotificationIds.add(n.id);
        }
        _notificationsInitialized = true;
      } else {
        for (final n in incoming) {
          if (!_knownNotificationIds.contains(n.id)) {
            _knownNotificationIds.add(n.id);
            if (!n.isRead) {
              PushNotificationService.showNotification(
                id: n.id,
                title: n.title,
                body: n.description,
              );
            }
          }
        }
      }

      _notifications = incoming;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> markNotificationRead(int id) async {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx != -1 && !_notifications[idx].isRead) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: true);
      if (_unreadNotificationCount > 0) _unreadNotificationCount--;
      notifyListeners();
    }
    try {
      await _api.markNotificationAsRead(id);
    } catch (_) {}
  }

  Future<void> markAllNotificationsRead() async {
    _unreadNotificationCount = 0;
    _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
    notifyListeners();
    unawaited(PushNotificationService.cancelAll());
    try {
      await _api.markAllNotificationsAsRead();
    } catch (_) {}
  }

  Future<void> deleteNotification(int id) async {
    try {
      final ok = await _api.deleteNotification(id);
      if (ok) {
        final item = _notifications.firstWhere((n) => n.id == id, orElse: () => _notifications.first);
        if (!item.isRead && _unreadNotificationCount > 0) {
          _unreadNotificationCount--;
        }
        _notifications.removeWhere((n) => n.id == id);
        notifyListeners();
      }
    } catch (_) {}
  }

  // --- Bill Reminders ---
  Future<void> fetchReminders() async {
    try {
      _reminders = await _api.getBillReminders();
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> addReminder(BillReminder reminder) async {
    try {
      final created = await _api.createBillReminder(reminder);
      _reminders.add(created);
      notifyListeners();
      await fetchNotifications();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateReminder(BillReminder reminder) async {
    try {
      final updated = await _api.updateBillReminder(reminder);
      final idx = _reminders.indexWhere((r) => r.id == reminder.id);
      if (idx != -1) {
        _reminders[idx] = updated;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteReminder(int id) async {
    try {
      final ok = await _api.deleteBillReminder(id);
      if (ok) {
        _reminders.removeWhere((r) => r.id == id);
        notifyListeners();
      }
      return ok;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // --- Notification Preferences ---
  Future<void> fetchNotificationPreferences() async {
    try {
      _notificationPreferences = await _api.getNotificationPreferences();
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> updateNotificationPreferences(NotificationPreferences prefs) async {
    try {
      _notificationPreferences = await _api.updateNotificationPreferences(prefs);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Deprecated stubs to preserve any test compatibility
  Future<void> loadLoans() async {}
  Future<bool> addLoan(Loan loan) async => true;
  Future<bool> deleteLoan(int id) async => true;
  Future<void> loadPurchasePlans() async {}
  Future<bool> addPurchasePlan(PurchasePlan plan) async => true;
  Future<bool> deletePurchasePlan(int id) async => true;
}
