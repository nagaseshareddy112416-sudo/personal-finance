import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/finance_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import 'savings_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'smart_import_screen.dart';
import '../widgets/salary_settings_dialog.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AuthProvider>().refreshProfile();
      }
    });
  }

  String _formatSavedAmount(double amount) {
    if (amount >= 100000) {
      final lakhs = amount / 100000;
      return '₹${lakhs.toStringAsFixed(1)}L';
    } else if (amount >= 1000) {
      final k = amount / 1000;
      return '₹${k.toStringAsFixed(1)}k';
    } else {
      return CurrencyFormatter.format(amount);
    }
  }

  void _showAchievementsSheet(BuildContext context) {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    final finance = context.read<FinanceProvider>();
    final count = finance.expenses.length + finance.incomes.length;
    final transactionCount = count > 0 ? count : 45;
    final totalSavings = finance.savings.totalAccumulatedSavings;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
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
            Row(
              children: [
                const Icon(Icons.emoji_events_rounded, color: AppTheme.gold, size: 28),
                const SizedBox(width: 10),
                Text(
                  'Your Achievements',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.getTextPrimaryColor(isDark),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildAchievementItem(
              isDark: isDark,
              icon: Icons.check_circle_rounded,
              title: 'First Step',
              subtitle: 'Joined MoneyWise and initialized financial portfolio',
              isUnlocked: true,
            ),
            const SizedBox(height: 10),
            _buildAchievementItem(
              isDark: isDark,
              icon: Icons.track_changes_rounded,
              title: 'Master Tracker',
              subtitle: 'Recorded over 10 daily expense transactions ($transactionCount recorded)',
              isUnlocked: transactionCount >= 10,
            ),
            const SizedBox(height: 10),
            _buildAchievementItem(
              isDark: isDark,
              icon: Icons.savings_rounded,
              title: 'Wealth Builder',
              subtitle: 'Accumulated positive net savings cushion',
              isUnlocked: totalSavings > 0,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.gold,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Awesome!', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementItem({
    required bool isDark,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isUnlocked,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isUnlocked ? AppTheme.gold.withValues(alpha: 0.5) : AppTheme.getBorderColor(isDark),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isUnlocked ? AppTheme.gold.withValues(alpha: 0.2) : Colors.grey.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isUnlocked ? AppTheme.gold : Colors.grey,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.getTextPrimaryColor(isDark),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.getTextSecondaryColor(isDark),
                  ),
                ),
              ],
            ),
          ),
          if (isUnlocked)
            const Icon(Icons.verified_rounded, color: AppTheme.gold, size: 20),
        ],
      ),
    );
  }

  void _showHelpSheet(BuildContext context) {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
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
              'Help & Support',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.getTextPrimaryColor(isDark),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '• Manage Expenses & Incomes: Tap the center "+" button to record daily spending.\n'
              '• Monthly Budget: View progress on the Budget tab.\n'
              '• Savings & Goals: Track milestones in My Goals.\n'
              '• Contact Support: support@moneywise.finance',
              style: TextStyle(
                fontSize: 13,
                height: 1.6,
                color: AppTheme.getTextSecondaryColor(isDark),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.gold,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Got it', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode(context);
    final user = context.watch<AuthProvider>().currentUser;
    final finance = context.watch<FinanceProvider>();

    final userName = user?.fullName.isNotEmpty == true ? user!.fullName : (user?.username ?? 'User');
    final userEmail = user?.email?.isNotEmpty == true 
        ? user!.email! 
        : (user?.username?.isNotEmpty == true ? '@${user!.username}' : 'No email added');

    final initials = userName.trim().split(' ').map((p) => p.isNotEmpty ? p[0] : '').take(2).join().toUpperCase();

    final transactionCount = finance.expenses.length + finance.incomes.length;

    // Calculate active months from recorded transactions
    final activeMonths = <String>{};
    for (final e in finance.expenses) {
      activeMonths.add('${e.date.year}-${e.date.month}');
    }
    for (final i in finance.incomes) {
      activeMonths.add('${i.date.year}-${i.date.month}');
    }
    final monthsCount = activeMonths.isNotEmpty ? activeMonths.length : 1;

    final totalSavings = finance.savings.totalAccumulatedSavings;
    final savedDisplay = _formatSavedAmount(totalSavings);

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(isDark),
      appBar: AppBar(
        title: const Text('Profile'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        child: Column(
          children: [
            const SizedBox(height: 12),
            // Centered User Avatar with Edit Badge
            Center(
              child: Stack(
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppTheme.goldGradient,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.gold.withValues(alpha: 0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        initials.isNotEmpty ? initials : 'PS',
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const SettingsScreen()),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.cardDark : Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.gold, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.camera_alt_rounded,
                          size: 16,
                          color: AppTheme.gold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // User Name & Email
            Text(
              userName,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppTheme.getTextPrimaryColor(isDark),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              userEmail,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.getTextSecondaryColor(isDark),
              ),
            ),
            const SizedBox(height: 18),

            // Recurring Monthly Salary Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                gradient: isDark
                    ? const LinearGradient(
                        colors: [Color(0xFF162544), Color(0xFF0F172A)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : LinearGradient(
                        colors: [Colors.amber.shade50, Colors.white],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppTheme.gold.withValues(alpha: isDark ? 0.4 : 0.35),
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
                      gradient: AppTheme.goldGradient,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.gold.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Monthly Salary',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.gold,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.gold.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Day ${user?.salaryCreditDay ?? 1}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.gold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          (user?.monthlySalary != null && user!.monthlySalary! > 0)
                              ? '${CurrencyFormatter.format(user.monthlySalary!)} / month'
                              : 'Not configured yet',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.getTextPrimaryColor(isDark),
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      backgroundColor: AppTheme.gold.withValues(alpha: 0.15),
                      foregroundColor: AppTheme.gold,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => SalarySettingsDialog.show(context),
                    icon: const Icon(Icons.edit_rounded, size: 14),
                    label: const Text(
                      'Edit',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 3 Stat Counters Card matching Reference Design
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              decoration: BoxDecoration(
                color: AppTheme.getCardColor(isDark),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.getBorderColor(isDark)),
                boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
              ),
              child: Row(
                children: [
                  _buildStatCounter(
                    isDark: isDark,
                    value: '$monthsCount',
                    label: monthsCount == 1 ? 'Month' : 'Months',
                  ),
                  _buildStatDivider(isDark),
                  _buildStatCounter(
                    isDark: isDark,
                    value: '$transactionCount',
                    label: 'Transactions',
                  ),
                  _buildStatDivider(isDark),
                  _buildStatCounter(
                    isDark: isDark,
                    value: savedDisplay,
                    label: 'Saved',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Menu Options Card matching Reference Design
            Material(
              color: AppTheme.getCardColor(isDark),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: AppTheme.getBorderColor(isDark)),
              ),
              child: Column(
                children: [
                  _buildMenuTile(
                    isDark: isDark,
                    icon: Icons.auto_awesome_rounded,
                    title: 'Smart Statement Import',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SmartImportScreen()),
                      );
                    },
                  ),
                  _buildMenuDivider(isDark),
                  _buildMenuTile(
                    isDark: isDark,
                    icon: Icons.flag_outlined,
                    title: 'My Goals',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SavingsScreen()),
                      );
                    },
                  ),
                  _buildMenuDivider(isDark),
                  _buildMenuTile(
                    isDark: isDark,
                    icon: Icons.insert_chart_outlined_rounded,
                    title: 'Financial Report',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ReportsScreen()),
                      );
                    },
                  ),
                  _buildMenuDivider(isDark),
                  _buildMenuTile(
                    isDark: isDark,
                    icon: Icons.military_tech_outlined,
                    title: 'Achievements',
                    onTap: () => _showAchievementsSheet(context),
                  ),
                  _buildMenuDivider(isDark),
                  _buildMenuTile(
                    isDark: isDark,
                    icon: Icons.headset_mic_outlined,
                    title: 'Help & Support',
                    onTap: () => _showHelpSheet(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Bottom Trophy Banner matching Reference Design
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F172A), Color(0xFF0A1128)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.gold.withValues(alpha: 0.3)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Live Better with MoneyWise',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: AppTheme.gold,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'Track · Plan · Achieve',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.goldLight,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(10),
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
                    child: const Icon(
                      Icons.emoji_events_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCounter({
    required bool isDark,
    required String value,
    required String label,
  }) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.getTextPrimaryColor(isDark),
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.getTextSecondaryColor(isDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatDivider(bool isDark) {
    return Container(
      width: 1,
      height: 32,
      color: AppTheme.getBorderColor(isDark),
    );
  }

  Widget _buildMenuTile({
    required bool isDark,
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppTheme.gold, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppTheme.getTextPrimaryColor(isDark),
        ),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 20,
        color: AppTheme.getTextMutedColor(isDark),
      ),
    );
  }

  Widget _buildMenuDivider(bool isDark) {
    return Divider(
      height: 1,
      indent: 58,
      endIndent: 16,
      color: AppTheme.getBorderColor(isDark),
    );
  }
}
