import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/finance_provider.dart';
import '../providers/statement_import_provider.dart';
import '../providers/theme_provider.dart';
import '../services/app_update_service.dart';
import '../utils/theme.dart';
import '../utils/formatters.dart';
import '../widgets/salary_settings_dialog.dart';
import '../widgets/server_settings_dialog.dart';
import 'login_screen.dart';
import 'notification_settings_screen.dart';
import 'smart_import_screen.dart';
import 'merchant_rules_screen.dart';
import 'imported_reports_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _aboutTapCount = 0;
  DateTime? _lastAboutTap;

  void _onAboutTapped() {
    final now = DateTime.now();
    if (_lastAboutTap != null && now.difference(_lastAboutTap!) < const Duration(milliseconds: 600)) {
      _aboutTapCount++;
    } else {
      _aboutTapCount = 1;
    }
    _lastAboutTap = now;

    if (_aboutTapCount >= 5) {
      _aboutTapCount = 0;
      // Secret developer shortcut to configure backend server without exposing it to normal users
      showDialog(
        context: context,
        builder: (_) => const ServerSettingsDialog(),
      );
    }
  }

  void _showAppearanceDialog(BuildContext context) {
    final themeProvider = context.read<ThemeProvider>();
    final isDark = themeProvider.isDarkMode(context);

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            final currentMode = themeProvider.themeMode;

            return AlertDialog(
              backgroundColor: AppTheme.getCardColor(isDark),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: AppTheme.getBorderColor(isDark)),
              ),
              title: Text(
                'Choose Appearance',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: AppTheme.getTextPrimaryColor(isDark),
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.light,
                    groupValue: currentMode,
                    activeColor: AppTheme.gold,
                    title: Text(
                      'Light Mode',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.getTextPrimaryColor(isDark),
                      ),
                    ),
                    subtitle: Text(
                      'Clean white surfaces with navy text',
                      style: TextStyle(fontSize: 12, color: AppTheme.getTextSecondaryColor(isDark)),
                    ),
                    secondary: const Icon(Icons.light_mode_rounded, color: AppTheme.gold),
                    onChanged: (mode) {
                      if (mode != null) {
                        themeProvider.setThemeMode(mode);
                        Navigator.of(ctx).pop();
                      }
                    },
                  ),
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.dark,
                    groupValue: currentMode,
                    activeColor: AppTheme.gold,
                    title: Text(
                      'Dark Mode',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.getTextPrimaryColor(isDark),
                      ),
                    ),
                    subtitle: Text(
                      'Deep navy background with gold highlights',
                      style: TextStyle(fontSize: 12, color: AppTheme.getTextSecondaryColor(isDark)),
                    ),
                    secondary: const Icon(Icons.dark_mode_rounded, color: Color(0xFF818CF8)),
                    onChanged: (mode) {
                      if (mode != null) {
                        themeProvider.setThemeMode(mode);
                        Navigator.of(ctx).pop();
                      }
                    },
                  ),
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.system,
                    groupValue: currentMode,
                    activeColor: AppTheme.gold,
                    title: Text(
                      'System Default',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.getTextPrimaryColor(isDark),
                      ),
                    ),
                    subtitle: Text(
                      'Automatically follow device settings',
                      style: TextStyle(fontSize: 12, color: AppTheme.getTextSecondaryColor(isDark)),
                    ),
                    secondary: const Icon(Icons.settings_suggest_rounded, color: AppTheme.infoBlue),
                    onChanged: (mode) {
                      if (mode != null) {
                        themeProvider.setThemeMode(mode);
                        Navigator.of(ctx).pop();
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w700)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showProfileEditDialog(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    final user = auth.currentUser;
    final nameCtrl = TextEditingController(text: user?.fullName ?? '');
    final emailCtrl = TextEditingController(text: user?.email ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.getCardColor(isDark),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppTheme.getBorderColor(isDark)),
        ),
        title: Text(
          'Edit Profile Details',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: AppTheme.getTextPrimaryColor(isDark),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Full Name', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.getTextSecondaryColor(isDark))),
            const SizedBox(height: 6),
            TextField(
              controller: nameCtrl,
              style: TextStyle(color: AppTheme.getTextPrimaryColor(isDark)),
              decoration: InputDecoration(
                filled: true,
                fillColor: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                prefixIcon: const Icon(Icons.person_outline_rounded, color: AppTheme.gold),
              ),
            ),
            const SizedBox(height: 14),
            Text('Email Address', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.getTextSecondaryColor(isDark))),
            const SizedBox(height: 6),
            TextField(
              controller: emailCtrl,
              style: TextStyle(color: AppTheme.getTextPrimaryColor(isDark)),
              decoration: InputDecoration(
                filled: true,
                fillColor: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                prefixIcon: const Icon(Icons.email_outlined, color: AppTheme.gold),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel', style: TextStyle(color: AppTheme.getTextSecondaryColor(isDark))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.gold,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              final newName = nameCtrl.text.trim();
              if (newName.isEmpty) return;
              final messenger = ScaffoldMessenger.of(context);
              Navigator.of(ctx).pop();
              final ok = await auth.updateProfile(newName, emailCtrl.text.trim().isEmpty ? null : emailCtrl.text.trim());
              if (mounted) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(ok ? 'Profile updated successfully!' : 'Failed to update profile.'),
                    backgroundColor: ok ? AppTheme.successGreen : AppTheme.dangerRed,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            child: const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _showLanguageDialog(BuildContext context) {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.getCardColor(isDark),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppTheme.getBorderColor(isDark)),
        ),
        title: Text(
          'Select Language',
          style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.getTextPrimaryColor(isDark)),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.check_circle_rounded, color: AppTheme.gold),
              title: Text('English (Default)', style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.getTextPrimaryColor(isDark))),
              onTap: () => Navigator.of(ctx).pop(),
            ),
            ListTile(
              leading: const Icon(Icons.circle_outlined, color: AppTheme.textMutedDark),
              title: Text('हिन्दी (Hindi - Coming Soon)', style: TextStyle(color: AppTheme.getTextSecondaryColor(isDark))),
              onTap: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }

  void _showInfoSheet(BuildContext context, String title, String content) {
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
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.getTextPrimaryColor(isDark),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              content,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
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
                child: const Text('Close', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmSignOut(BuildContext context) {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.getCardColor(isDark),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppTheme.getBorderColor(isDark)),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.dangerRed.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.logout_rounded, color: AppTheme.dangerRed, size: 20),
            ),
            const SizedBox(width: 12),
            Text(
              'Sign Out',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: AppTheme.getTextPrimaryColor(isDark),
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to sign out from your MoneyWise account on this device?',
          style: TextStyle(fontSize: 13, color: AppTheme.getTextSecondaryColor(isDark)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel', style: TextStyle(color: AppTheme.getTextSecondaryColor(isDark))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.dangerRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              final rootNav = Navigator.of(context);
              Navigator.of(ctx).pop();
              context.read<FinanceProvider>().clear();
              context.read<StatementImportProvider>().clear();
              await context.read<AuthProvider>().logout();
              if (mounted) {
                rootNav.pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            child: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode(context);
    final user = context.watch<AuthProvider>().currentUser;
    final userName = user?.fullName ?? 'Priya Sharma';
    final userEmail = user?.email ?? 'priya@example.com';

    final initials = userName.trim().split(' ').map((p) => p.isNotEmpty ? p[0] : '').take(2).join().toUpperCase();

    final themeProvider = context.watch<ThemeProvider>();
    String appearanceSubtitle = 'System Default';
    if (themeProvider.themeMode == ThemeMode.dark) {
      appearanceSubtitle = 'Dark Mode';
    } else if (themeProvider.themeMode == ThemeMode.light) {
      appearanceSubtitle = 'Light Mode';
    }

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(isDark),
      appBar: AppBar(
        title: const Text('Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Profile Preview Card
            InkWell(
              onTap: () => _showProfileEditDialog(context),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.getCardColor(isDark),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.getBorderColor(isDark)),
                  boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
                ),
                child: Row(
                  children: [
                    // Avatar circle
                    Container(
                      width: 52,
                      height: 52,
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
                      child: Center(
                        child: Text(
                          initials.isNotEmpty ? initials : 'MW',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    // Name & Email
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            userName,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.getTextPrimaryColor(isDark),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            userEmail,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.getTextSecondaryColor(isDark),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.getTextMutedColor(isDark),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Settings Items Card
            Material(
              color: AppTheme.getCardColor(isDark),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: AppTheme.getBorderColor(isDark)),
              ),
              child: Column(
                children: [
                  _buildSettingTile(
                    isDark: isDark,
                    icon: Icons.auto_awesome_rounded,
                    title: 'Smart Statement Import',
                    subtitle: 'Import PDF, Excel & CSV statements',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SmartImportScreen()),
                      );
                    },
                  ),
                  _buildDivider(isDark),
                  _buildSettingTile(
                    isDark: isDark,
                    icon: Icons.psychology_outlined,
                    title: 'Categorization Rules',
                    subtitle: 'Automated merchant learning rules',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const MerchantRulesScreen()),
                      );
                    },
                  ),
                  _buildDivider(isDark),
                  _buildSettingTile(
                    isDark: isDark,
                    icon: Icons.analytics_outlined,
                    title: 'Import Analytics & Reports',
                    subtitle: 'Extraction accuracy & top merchants',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ImportedReportsScreen()),
                      );
                    },
                  ),
                  _buildDivider(isDark),
                  _buildSettingTile(
                    isDark: isDark,
                    icon: Icons.payments_rounded,
                    title: 'Monthly Salary & Pay Day',
                    subtitle: user?.monthlySalary != null && user!.monthlySalary! > 0
                        ? '${CurrencyFormatter.format(user.monthlySalary!)} (Day ${user.salaryCreditDay ?? 1})'
                        : 'Set your recurring default monthly salary',
                    onTap: () => SalarySettingsDialog.show(context),
                  ),
                  _buildDivider(isDark),
                  _buildSettingTile(
                    isDark: isDark,
                    icon: Icons.person_outline_rounded,
                    title: 'Profile Details',
                    onTap: () => _showProfileEditDialog(context),
                  ),
                  _buildDivider(isDark),
                  _buildSettingTile(
                    isDark: isDark,
                    icon: Icons.notifications_none_rounded,
                    title: 'Notification Settings',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()),
                      );
                    },
                  ),
                  _buildDivider(isDark),
                  _buildSettingTile(
                    isDark: isDark,
                    icon: Icons.palette_outlined,
                    title: 'Appearance',
                    subtitle: appearanceSubtitle,
                    onTap: () => _showAppearanceDialog(context),
                  ),
                  _buildDivider(isDark),
                  _buildSettingTile(
                    isDark: isDark,
                    icon: Icons.language_rounded,
                    title: 'Language',
                    subtitle: 'English',
                    onTap: () => _showLanguageDialog(context),
                  ),
                  _buildDivider(isDark),
                  _buildSettingTile(
                    isDark: isDark,
                    icon: Icons.shield_outlined,
                    title: 'Privacy & Security',
                    onTap: () => _showInfoSheet(
                      context,
                      'Privacy & Security',
                      'Your financial records are stored securely with enterprise-level encryption in Microsoft SQL Server database. Your personal data is never sold, shared, or exposed to unauthorized parties.',
                    ),
                  ),
                  _buildDivider(isDark),
                  _buildSettingTile(
                    isDark: isDark,
                    icon: Icons.headset_mic_outlined,
                    title: 'Help & Support',
                    onTap: () => _showInfoSheet(
                      context,
                      'Help & Support',
                      'Need assistance managing your finances or navigating MoneyWise?\n\nContact support:\n• Email: support@moneywise.finance\n• Operating Hours: Mon - Fri (9:00 AM - 6:00 PM IST)\n• App Guide: Visit Settings > About App',
                    ),
                  ),
                  _buildDivider(isDark),
                  _buildSettingTile(
                    isDark: isDark,
                    icon: Icons.system_update_rounded,
                    title: 'Check for App Updates',
                    subtitle: 'Download & install latest mobile APK release',
                    onTap: () => AppUpdateService.checkForUpdate(context, manual: true),
                  ),
                  _buildDivider(isDark),
                  GestureDetector(
                    onTap: _onAboutTapped,
                    child: _buildSettingTile(
                      isDark: isDark,
                      icon: Icons.info_outline_rounded,
                      title: 'About App',
                      subtitle: 'MoneyWise v3.0 (Build 305)',
                      onTap: () {
                        _onAboutTapped();
                        _showInfoSheet(
                          context,
                          'About MoneyWise',
                          'MoneyWise Personal Finance v3.0\n\nA modern, premium personal expense, budget, and savings tracker designed for students, working professionals, and families.\n\n• Flutter & Dart\n• ASP.NET Core 8 Web API\n• Microsoft SQL Server Enterprise Database\n\n© 2026 MoneyWise. All rights reserved.',
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Prominent Sign Out Button matching Reference Design
            Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF201625) : const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? const Color(0xFF4A1E28) : const Color(0xFFFECACA),
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _confirmSignOut(context),
                  borderRadius: BorderRadius.circular(16),
                  child: Center(
                    child: Text(
                      'Sign Out',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingTile({
    required bool isDark,
    required IconData icon,
    required String title,
    String? subtitle,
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
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.getTextSecondaryColor(isDark),
              ),
            )
          : null,
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 20,
        color: AppTheme.getTextMutedColor(isDark),
      ),
    );
  }

  Widget _buildDivider(bool isDark) {
    return Divider(
      height: 1,
      indent: 58,
      endIndent: 16,
      color: AppTheme.getBorderColor(isDark),
    );
  }
}
