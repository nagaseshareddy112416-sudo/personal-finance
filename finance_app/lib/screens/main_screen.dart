import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/finance_provider.dart';
import '../providers/statement_import_provider.dart';
import '../providers/theme_provider.dart';
import '../services/app_update_service.dart';
import '../utils/theme.dart';
import 'dashboard_screen.dart';
import 'transactions_screen.dart';
import 'budget_screen.dart';
import 'profile_screen.dart';
import 'add_expense_screen.dart';
import 'add_income_screen.dart';
import 'add_savings_transaction_sheet.dart';
import 'login_screen.dart';
import 'smart_import_screen.dart';

class MainScreen extends StatefulWidget {
  final int initialTab;

  const MainScreen({super.key, this.initialTab = 0});

  @override
  State<MainScreen> createState() => MainScreenState();
}

class MainScreenState extends State<MainScreen> {
  late int _currentNavIndex;
  DateTime? _lastBackPressTime;

  @override
  void initState() {
    super.initState();
    _currentNavIndex = (widget.initialTab >= 0 && widget.initialTab <= 4) ? widget.initialTab : 0;

    // Load initial financial records and check for app updates
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FinanceProvider>().refreshAll();
      AppUpdateService.checkForUpdate(context);
    });
  }

  void switchTab(int index) {
    if (index == 2) {
      _showQuickAddSheet();
      return;
    }
    if (index >= 0 && index <= 4) {
      setState(() {
        _currentNavIndex = index;
      });
    }
  }

  int _getStackIndex(int navIndex) {
    switch (navIndex) {
      case 0:
        return 0;
      case 1:
        return 1;
      case 3:
        return 2;
      case 4:
        return 3;
      default:
        return 0;
    }
  }

  void _handleBackPress() {
    // 1. If inside a tab other than Home, return to Home (index 0)
    if (_currentNavIndex != 0) {
      setState(() {
        _currentNavIndex = 0;
      });
      return;
    }

    // 2. If on Home (index 0), first press refreshes Dashboard from backend and notifies user
    final now = DateTime.now();
    if (_lastBackPressTime == null || now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      // Refresh backend financial records immediately
      context.read<FinanceProvider>().refreshAll();
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Dashboard refreshed. Press back again to exit.'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // 3. Second press within 2 seconds: close application
    SystemNavigator.pop();
  }

  void _showQuickAddSheet() {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        decoration: BoxDecoration(
          color: AppTheme.getCardColor(isDark),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: AppTheme.getBorderColor(isDark)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.getBorderColor(isDark),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Quick Add Transaction',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.getTextPrimaryColor(isDark),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Select the transaction type to record',
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.getTextSecondaryColor(isDark),
              ),
            ),
            const SizedBox(height: 20),
            InkWell(
              onTap: () async {
                Navigator.of(ctx).pop();
                final res = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
                );
                if (res == true && mounted) {
                  context.read<FinanceProvider>().refreshAll();
                }
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF201625) : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? const Color(0xFF4A1E28) : const Color(0xFFFECACA),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.dangerRed.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.remove_circle_outline_rounded,
                        color: AppTheme.dangerRed,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Add Expense',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.getTextPrimaryColor(isDark),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Food, rent, bills, travel, shopping & more',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.getTextSecondaryColor(isDark),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: AppTheme.getTextMutedColor(isDark)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () async {
                Navigator.of(ctx).pop();
                final res = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const AddIncomeScreen()),
                );
                if (res == true && mounted) {
                  context.read<FinanceProvider>().refreshAll();
                }
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF102520) : const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? const Color(0xFF16523E) : const Color(0xFFBBF7D0),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.successGreen.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.add_circle_outline_rounded,
                        color: AppTheme.successGreen,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Add Income',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.getTextPrimaryColor(isDark),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Salary, allowance, pocket money, freelance & gifts',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.getTextSecondaryColor(isDark),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: AppTheme.getTextMutedColor(isDark)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () async {
                Navigator.of(ctx).pop();
                await AddSavingsTransactionSheet.show(context, isWithdrawal: false);
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF262010) : const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? const Color(0xFF5A4418) : const Color(0xFFFDE68A),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.gold.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.savings_rounded,
                        color: AppTheme.gold,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Add to Savings',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.getTextPrimaryColor(isDark),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Deposit funds into goals, emergency fund or investments',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.getTextSecondaryColor(isDark),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: AppTheme.getTextMutedColor(isDark)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () async {
                Navigator.of(ctx).pop();
                final res = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const SmartImportScreen()),
                );
                if (res == true && mounted) {
                  context.read<FinanceProvider>().refreshAll();
                }
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF262010) : const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? const Color(0xFF5A4418) : const Color(0xFFFDE68A),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.gold.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppTheme.gold,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Smart Bank Import',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.getTextPrimaryColor(isDark),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: AppTheme.gold,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'AI Auto',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Import PDF, Excel or CSV & auto-categorize',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.getTextSecondaryColor(isDark),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: AppTheme.getTextMutedColor(isDark)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final isDark = context.read<ThemeProvider>().isDarkMode(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.getCardColor(isDark),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Sign Out',
          style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.getTextPrimaryColor(isDark)),
        ),
        content: Text(
          'Are you sure you want to sign out from your MoneyWise account?',
          style: TextStyle(fontSize: 13, color: AppTheme.getTextSecondaryColor(isDark)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel', style: TextStyle(color: AppTheme.getTextSecondaryColor(isDark))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () async {
              Navigator.of(ctx).pop();
              this.context.read<FinanceProvider>().clear();
              this.context.read<StatementImportProvider>().clear();
              await auth.logout();
              if (mounted) {
                Navigator.of(this.context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            child: const Text('Sign Out', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode(context);

    final List<Widget> screens = [
      DashboardScreen(
        onNavigateToTab: switchTab,
        onLogout: () => _confirmLogout(context),
      ),
      const TransactionsScreen(),
      const BudgetScreen(),
      const ProfileScreen(),
    ];

    final stackIndex = _getStackIndex(_currentNavIndex);

    final selectedColor = isDark ? AppTheme.goldLight : AppTheme.primaryNavy;
    final unselectedColor = isDark ? AppTheme.textMutedDark : AppTheme.textSecondaryLight;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackPress();
      },
      child: Scaffold(
        body: IndexedStack(
          index: stackIndex,
          children: screens,
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppTheme.getCardColor(isDark),
            border: Border(
              top: BorderSide(color: AppTheme.getBorderColor(isDark), width: 1),
            ),
            boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
          ),
          child: BottomNavigationBar(
            currentIndex: _currentNavIndex,
            onTap: switchTab,
            type: BottomNavigationBarType.fixed,
            backgroundColor: AppTheme.getCardColor(isDark),
            selectedItemColor: selectedColor,
            unselectedItemColor: unselectedColor,
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
            elevation: 0,
            items: [
              const BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long_outlined),
                activeIcon: Icon(Icons.receipt_long_rounded),
                label: 'Transactions',
              ),
              BottomNavigationBarItem(
                icon: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: AppTheme.goldGradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.gold.withValues(alpha: 0.4),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
                ),
                label: 'Add',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.pie_chart_outline_rounded),
                activeIcon: Icon(Icons.pie_chart_rounded),
                label: 'Budget',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.person_outline_rounded),
                activeIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
