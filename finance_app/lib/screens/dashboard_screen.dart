import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/dashboard_summary.dart';
import '../providers/auth_provider.dart';
import '../providers/finance_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/categories.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/chart_widget.dart';
import '../widgets/transaction_tile.dart';
import 'notifications_screen.dart';
import 'savings_screen.dart';
import 'smart_import_screen.dart';
import 'transactions_screen.dart';

class DashboardScreen extends StatefulWidget {
  final Function(int)? onNavigateToTab;
  final VoidCallback? onLogout;

  const DashboardScreen({
    super.key,
    this.onNavigateToTab,
    this.onLogout,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // 0 = By Categories, 1 = By Bank-Wise
  int _selectedBreakdownTab = 0;
  bool _showAllCategories = false;

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning!';
    if (hour < 17) return 'Good afternoon!';
    return 'Good evening!';
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final isDark = context.watch<ThemeProvider>().isDarkMode(context);

    final firstName = (user != null && user.fullName.isNotEmpty)
        ? user.fullName.trim().split(' ').first
        : 'User';

    final textPrimary = AppTheme.getTextPrimaryColor(isDark);
    final textSecondary = AppTheme.getTextSecondaryColor(isDark);
    final cardBg = AppTheme.getCardColor(isDark);
    final borderCol = AppTheme.getBorderColor(isDark);
    final bgCol = AppTheme.getBackgroundColor(isDark);

    return Consumer<FinanceProvider>(
      builder: (context, provider, _) {
        final dash = provider.dashboard;
        final selectedDate = DateTime(provider.selectedYear, provider.selectedMonth);
        final now = DateTime.now();
        final isCurrentMonth = provider.selectedYear == now.year && provider.selectedMonth == now.month;

        return Scaffold(
          backgroundColor: bgCol,
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: () => provider.refreshAll(),
              color: AppTheme.gold,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top App Bar Header: "Hello, Priya! 👋" and Notification Icon
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Hello, $firstName! ',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: textPrimary,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                                const Text('👋', style: TextStyle(fontSize: 20)),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _getGreeting(),
                              style: TextStyle(
                                fontSize: 13,
                                color: textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        // Notification Bell with Badge
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: cardBg,
                                shape: BoxShape.circle,
                                border: Border.all(color: borderCol, width: 1),
                                boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
                              ),
                              child: IconButton(
                                icon: Icon(
                                  Icons.notifications_none_rounded,
                                  color: textPrimary,
                                  size: 24,
                                ),
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                                  );
                                },
                              ),
                            ),
                            if (provider.unreadNotificationCount > 0)
                              Positioned(
                                top: 6,
                                right: 6,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: AppTheme.dangerRed,
                                    shape: BoxShape.circle,
                                  ),
                                  constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                                  child: Text(
                                    '${provider.unreadNotificationCount}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Month Selector Pill
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderCol),
                        boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: Icon(Icons.chevron_left_rounded, color: textPrimary),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () => provider.previousMonth(),
                          ),
                          Row(
                            children: [
                              const Icon(Icons.calendar_today_rounded, size: 14, color: AppTheme.gold),
                              const SizedBox(width: 8),
                              Text(
                                CurrencyFormatter.formatMonthYear(selectedDate),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: textPrimary,
                                ),
                              ),
                              if (!isCurrentMonth) ...[
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () => provider.resetToCurrentMonth(),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.gold.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'Current',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.goldDark,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          IconButton(
                            icon: Icon(Icons.chevron_right_rounded, color: textPrimary),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () => provider.nextMonth(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Remaining Balance Hero Card (Formula: Remaining Balance = Income - Expenses - Savings Deposits + Savings Withdrawals)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: AppTheme.goldCardGradient,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: AppTheme.goldButtonShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'TOTAL AVAILABLE BALANCE',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.6,
                                        color: Color(0xFF451A03), // Deep brown/navy on gold
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        CurrencyFormatter.format(dash.remainingBalance),
                                        style: const TextStyle(
                                          fontSize: 32,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF1E1B4B),
                                          letterSpacing: -0.8,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    if (dash.carriedForwardBalance != 0)
                                      Padding(
                                        padding: const EdgeInsets.only(bottom: 4),
                                        child: Text(
                                          dash.previousMonthName == 'Starting Balance'
                                              ? '⇄ Starting Balance: ${CurrencyFormatter.format(dash.carriedForwardBalance)}'
                                              : '⇄ Carried from ${dash.previousMonthName ?? 'prev month'}: ${CurrencyFormatter.format(dash.carriedForwardBalance)}',
                                          style: const TextStyle(
                                            color: Color(0xFF451A03),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: (dash.monthlyIncome == 0 && dash.monthlyExpenses == 0 && dash.remainingBalance == 0)
                                            ? const Color(0xFF1E1B4B).withValues(alpha: 0.12)
                                            : (dash.remainingBalance >= 0
                                                ? const Color(0xFF047857) // Forest green
                                                : const Color(0xFFD97706)), // Warm Amber instead of red
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            (dash.monthlyIncome == 0 && dash.monthlyExpenses == 0 && dash.remainingBalance == 0)
                                                ? Icons.calendar_today_rounded
                                                : (dash.remainingBalance >= 0
                                                    ? Icons.check_circle_rounded
                                                    : Icons.info_outline_rounded),
                                            size: 12,
                                            color: (dash.monthlyIncome == 0 && dash.monthlyExpenses == 0 && dash.remainingBalance == 0)
                                                ? const Color(0xFF451A03)
                                                : Colors.white,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            (dash.monthlyIncome == 0 && dash.monthlyExpenses == 0 && dash.remainingBalance == 0)
                                                ? 'No statement or entries for this month'
                                                : (dash.remainingBalance >= 0
                                                    ? (dash.monthlyNetSavings >= 0 
                                                        ? '+${CurrencyFormatter.format(dash.monthlyNetSavings)} Net Saved this month' 
                                                        : 'Healthy Balance')
                                                    : 'Starting balance not set'),
                                            style: TextStyle(
                                              color: (dash.monthlyIncome == 0 && dash.monthlyExpenses == 0 && dash.remainingBalance == 0)
                                                  ? const Color(0xFF451A03)
                                                  : Colors.white,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Wallet Icon in soft glass circle
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.28),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 1.5),
                                ),
                                child: const Icon(
                                  Icons.account_balance_wallet_rounded,
                                  color: Color(0xFF1E1B4B),
                                  size: 28,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          // Transparent calculation breakdown bar: Carried + Income - Expenses = Net Flow
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E1B4B).withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                if (dash.carriedForwardBalance != 0) ...[
                                  _buildBalanceEquationItem(
                                    label: dash.previousMonthName == 'Starting Balance' ? 'Starting' : 'Carried',
                                    amount: CurrencyFormatter.format(dash.carriedForwardBalance),
                                    color: const Color(0xFF1E1B4B),
                                  ),
                                  const Text('•', style: TextStyle(color: Color(0xFF451A03), fontWeight: FontWeight.bold)),
                                ],
                                _buildBalanceEquationItem(
                                  label: 'Income',
                                  amount: '+${CurrencyFormatter.format(dash.monthlyIncome)}',
                                  color: const Color(0xFF065F46),
                                ),
                                const Text('•', style: TextStyle(color: Color(0xFF451A03), fontWeight: FontWeight.bold)),
                                _buildBalanceEquationItem(
                                  label: 'Expenses',
                                  amount: '-${CurrencyFormatter.format(dash.monthlyExpenses)}',
                                  color: const Color(0xFF991B1B),
                                ),
                                const Text('•', style: TextStyle(color: Color(0xFF451A03), fontWeight: FontWeight.bold)),
                                _buildBalanceEquationItem(
                                  label: 'Month Net',
                                  amount: dash.monthlyNetSavings >= 0
                                      ? '+${CurrencyFormatter.format(dash.monthlyNetSavings)}'
                                      : '-${CurrencyFormatter.format(dash.monthlyNetSavings.abs())}',
                                  color: dash.monthlyNetSavings >= 0 ? const Color(0xFF065F46) : const Color(0xFF991B1B),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Three Summary Cards Below: Income, Expenses, Savings Deposits
                    Row(
                      children: [
                        // 1. Income Card
                        Expanded(
                          child: _buildStatCard(
                            isDark: isDark,
                            label: 'Income',
                            amount: CurrencyFormatter.format(dash.monthlyIncome),
                            badgeText: '↑',
                            badgeColor: AppTheme.successGreen,
                            icon: Icons.arrow_downward_rounded,
                            iconColor: AppTheme.successGreen,
                            iconBg: AppTheme.successGreen.withValues(alpha: 0.15),
                            onTap: () => widget.onNavigateToTab?.call(1),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // 2. Expenses Card
                        Expanded(
                          child: _buildStatCard(
                            isDark: isDark,
                            label: 'Expenses',
                            amount: CurrencyFormatter.format(dash.monthlyExpenses),
                            badgeText: '↓',
                            badgeColor: AppTheme.dangerRed,
                            icon: Icons.favorite_rounded,
                            iconColor: AppTheme.dangerRed,
                            iconBg: AppTheme.dangerRed.withValues(alpha: 0.15),
                            onTap: () => widget.onNavigateToTab?.call(1),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // 3. Savings Deposits Card
                        Expanded(
                          child: _buildStatCard(
                            isDark: isDark,
                            label: 'Savings',
                            amount: CurrencyFormatter.format(dash.monthlySavingsDeposits),
                            badgeText: '★',
                            badgeColor: AppTheme.gold,
                            icon: Icons.savings_rounded,
                            iconColor: AppTheme.gold,
                            iconBg: AppTheme.gold.withValues(alpha: 0.18),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const SavingsScreen()),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Smart Bank Statement Import Feature Card
                    InkWell(
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const SmartImportScreen()),
                        );
                        if (context.mounted) {
                          context.read<FinanceProvider>().refreshAll();
                        }
                      },
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppTheme.gold.withValues(alpha: 0.5),
                            width: 1.2,
                          ),
                          boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppTheme.gold.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.auto_awesome_rounded,
                                color: AppTheme.gold,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        'Smart Bank Import',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          color: textPrimary,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                        decoration: BoxDecoration(
                                          gradient: AppTheme.goldGradient,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: const Text(
                                          'NEW',
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w900,
                                            color: Color(0xFF1E1B4B),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Upload PDF / Excel / CSV & auto-categorize',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 14,
                              color: isDark ? AppTheme.goldLight : AppTheme.goldDark,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Income vs Expenses Chart Card (matching Reference)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: borderCol, width: 1),
                        boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'This Month - Income vs Expenses',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          MonthlyIncomeExpenseChart(
                            chartData: dash.monthlyChart,
                            isDark: isDark,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Unified Breakdown Section (2 Options: "By Category" and "Bank-Wise")
                    if (dash.categoryBreakdown.isNotEmpty || dash.bankBreakdown.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: borderCol, width: 1),
                          boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 2-Option Segmented Selector Header
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: borderCol.withValues(alpha: 0.5)),
                              ),
                              child: Row(
                                children: [
                                  // Option 1: Categories
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => setState(() => _selectedBreakdownTab = 0),
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 200),
                                        padding: const EdgeInsets.symmetric(vertical: 9),
                                        decoration: BoxDecoration(
                                          color: _selectedBreakdownTab == 0
                                              ? (isDark ? AppTheme.gold : AppTheme.goldDark)
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(10),
                                          boxShadow: _selectedBreakdownTab == 0
                                              ? [BoxShadow(color: AppTheme.gold.withValues(alpha: 0.3), blurRadius: 4, offset: const Offset(0, 2))]
                                              : null,
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.pie_chart_rounded,
                                              size: 15,
                                              color: _selectedBreakdownTab == 0
                                                  ? const Color(0xFF1E1B4B)
                                                  : textSecondary,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Categories (${dash.categoryBreakdown.length})',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: _selectedBreakdownTab == 0 ? FontWeight.w800 : FontWeight.w600,
                                                color: _selectedBreakdownTab == 0
                                                    ? const Color(0xFF1E1B4B)
                                                    : textPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  // Option 2: Bank-Wise
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => setState(() => _selectedBreakdownTab = 1),
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 200),
                                        padding: const EdgeInsets.symmetric(vertical: 9),
                                        decoration: BoxDecoration(
                                          color: _selectedBreakdownTab == 1
                                              ? (isDark ? AppTheme.gold : AppTheme.goldDark)
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(10),
                                          boxShadow: _selectedBreakdownTab == 1
                                              ? [BoxShadow(color: AppTheme.gold.withValues(alpha: 0.3), blurRadius: 4, offset: const Offset(0, 2))]
                                              : null,
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.account_balance_rounded,
                                              size: 15,
                                              color: _selectedBreakdownTab == 1
                                                  ? const Color(0xFF1E1B4B)
                                                  : textSecondary,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Bank-Wise (${dash.bankBreakdown.length})',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: _selectedBreakdownTab == 1 ? FontWeight.w800 : FontWeight.w600,
                                                color: _selectedBreakdownTab == 1
                                                    ? const Color(0xFF1E1B4B)
                                                    : textPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Content: Categories Tab
                            if (_selectedBreakdownTab == 0) ...[
                              if (dash.categoryBreakdown.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  child: Center(
                                    child: Text(
                                      'No category expenses recorded this month',
                                      style: TextStyle(fontSize: 12, color: textSecondary),
                                    ),
                                  ),
                                )
                              else ...[
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Tap any category to view transactions',
                                      style: TextStyle(fontSize: 11, color: textSecondary),
                                    ),
                                    if (dash.categoryBreakdown.length > 4)
                                      GestureDetector(
                                        onTap: () => setState(() => _showAllCategories = !_showAllCategories),
                                        child: Text(
                                          _showAllCategories ? 'Show Less' : 'View All (${dash.categoryBreakdown.length})',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: isDark ? AppTheme.goldLight : AppTheme.goldDark,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ...(_showAllCategories
                                    ? dash.categoryBreakdown
                                    : dash.categoryBreakdown.take(4))
                                    .map((cat) => _buildCategoryRow(context, cat, isDark, textPrimary, textSecondary)),
                              ],
                            ],

                            // Content: Bank-Wise Tab
                            if (_selectedBreakdownTab == 1) ...[
                              if (dash.bankBreakdown.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  child: Center(
                                    child: Text(
                                      'No bank transactions detected this month',
                                      style: TextStyle(fontSize: 12, color: textSecondary),
                                    ),
                                  ),
                                )
                              else ...[
                                Text(
                                  'Inflow, outflow & net balance by bank',
                                  style: TextStyle(fontSize: 11, color: textSecondary),
                                ),
                                const SizedBox(height: 8),
                                ...dash.bankBreakdown.map((b) => _buildBankRow(b, isDark, textPrimary, textSecondary)),
                              ],
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // Recent Transactions Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Recent Transactions',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: textPrimary,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => widget.onNavigateToTab?.call(1),
                          child: Row(
                            children: [
                              Text(
                                'View All ',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? AppTheme.goldLight : AppTheme.goldDark,
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 16,
                                color: isDark ? AppTheme.goldLight : AppTheme.goldDark,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Recent Transactions List
                    if (dash.recentTransactions.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderCol),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.receipt_long_rounded, size: 36, color: AppTheme.getTextMutedColor(isDark)),
                            const SizedBox(height: 10),
                            Text(
                              'No transactions recorded yet',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textPrimary),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tap the + button below to add your first expense or income.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: textSecondary),
                            ),
                          ],
                        ),
                      )
                    else
                      ...dash.recentTransactions.take(5).map((tx) {
                        return TransactionTile(
                          title: tx.title,
                          subtitle: tx.categoryOrSource,
                          amount: tx.amount,
                          date: tx.date,
                          isIncome: tx.type.toLowerCase() == 'income',
                          badgeText: tx.paymentMethod,
                          isDark: isDark,
                          onTap: () => widget.onNavigateToTab?.call(1),
                        );
                      }),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBalanceEquationItem({
    required String label,
    required String amount,
    required Color color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: Color(0xFF451A03),
          ),
        ),
        const SizedBox(height: 1),
        Text(
          amount,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required bool isDark,
    required String label,
    required String amount,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    String? badgeText,
    Color? badgeColor,
    VoidCallback? onTap,
  }) {
    final cardBg = AppTheme.getCardColor(isDark);
    final borderCol = AppTheme.getBorderColor(isDark);
    final textPrimary = AppTheme.getTextPrimaryColor(isDark);
    final textSecondary = AppTheme.getTextSecondaryColor(isDark);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderCol, width: 1),
          boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: iconColor, size: 18),
                ),
                if (badgeText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: badgeColor?.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        color: badgeColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                amount,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBankRow(BankSpendingBreakdown b, bool isDark, Color textPrimary, Color textSecondary) {
    Color bankColor;

    if (b.bankName.contains('Kotak')) {
      bankColor = const Color(0xFFEAB308); // Gold/amber
    } else if (b.bankName.contains('State Bank') || b.bankName.contains('SBI')) {
      bankColor = const Color(0xFF2563EB); // Royal Blue
    } else if (b.bankName.contains('HDFC')) {
      bankColor = const Color(0xFF9333EA); // Purple
    } else if (b.bankName.contains('ICICI')) {
      bankColor = const Color(0xFFDC2626); // Crimson
    } else if (b.bankName.contains('Axis')) {
      bankColor = const Color(0xFF831843); // Burgundy
    } else if (b.bankName.contains('Federal')) {
      bankColor = const Color(0xFF0D9488); // Teal
    } else {
      bankColor = const Color(0xFF6B7280); // Slate
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131B2E) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: bankColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: bankColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.account_balance_rounded, size: 16, color: bankColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      b.bankName,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    Text(
                      '${b.transactionCount} transactions',
                      style: TextStyle(
                        fontSize: 11,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    b.netFlow >= 0
                        ? '+${CurrencyFormatter.format(b.netFlow)}'
                        : '-${CurrencyFormatter.format(b.netFlow.abs())}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: b.netFlow >= 0 ? AppTheme.successGreen : AppTheme.dangerRed,
                    ),
                  ),
                  Text(
                    'Net Flow',
                    style: TextStyle(
                      fontSize: 10,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.arrow_upward_rounded, size: 12, color: AppTheme.dangerRed),
                    const SizedBox(width: 4),
                    Text(
                      'Outflow: ${CurrencyFormatter.format(b.totalSent)}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.dangerRed,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    const Icon(Icons.arrow_downward_rounded, size: 12, color: AppTheme.successGreen),
                    const SizedBox(width: 4),
                    Text(
                      'Inflow: ${CurrencyFormatter.format(b.totalReceived)}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.successGreen,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryRow(
    BuildContext context,
    CategoryExpense cat,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
  ) {
    final color = _getCategoryColor(cat.category);
    final icon = _getCategoryIcon(cat.category);

    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => TransactionsScreen(
              initialFilter: 2, // Expense
              initialCategory: cat.category,
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: isDark ? 0.22 : 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cat.category,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${cat.transactionCount > 0 ? '${cat.transactionCount} transactions • ' : ''}${cat.percentage.toStringAsFixed(1)}% of expenses',
                        style: TextStyle(
                          fontSize: 11,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      CurrencyFormatter.format(cat.amount),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'View all ',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isDark ? AppTheme.goldLight : AppTheme.goldDark,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 13,
                          color: isDark ? AppTheme.goldLight : AppTheme.goldDark,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Progress Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (cat.percentage / 100.0).clamp(0.01, 1.0),
                backgroundColor: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.06),
                valueColor: AlwaysStoppedAnimation<Color>(color),
                minHeight: 5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String cat) => AppCategories.getIcon(cat);

  Color _getCategoryColor(String cat) => AppCategories.getColor(cat);
}
