import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/finance_provider.dart';
import '../utils/theme.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FinanceProvider>().fetchNotificationPreferences();
    });
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppTheme.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppTheme.borderSubtle),
        ),
        child: SwitchListTile(
          value: value,
          onChanged: onChanged,
          activeColor: AppTheme.primaryGreen,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          secondary: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppTheme.primaryGreenDark, size: 22),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppTheme.textPrimary),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.3),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final prefs = finance.notificationPreferences;

    return Scaffold(
      backgroundColor: AppTheme.backgroundWhite,
      appBar: AppBar(
        title: const Text(
          'Notification Settings',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AppTheme.textPrimary),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Smart Alerts & Reminders',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 6),
          const Text(
            'Configure which real-time notifications and alerts you receive.',
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 16),

          _buildSwitchTile(
            title: 'Bill & Rent Reminders',
            subtitle: 'Get notified before your PG rent, hostel fees, electricity, and recharge due dates.',
            icon: Icons.receipt_long_rounded,
            value: prefs.billReminders,
            onChanged: (val) {
              finance.updateNotificationPreferences(prefs.copyWith(billReminders: val));
            },
          ),

          _buildSwitchTile(
            title: 'Budget Limit Warnings',
            subtitle: 'Receive alerts when your monthly spending reaches 80% or exceeds 100% of your category budget.',
            icon: Icons.pie_chart_rounded,
            value: prefs.budgetAlerts,
            onChanged: (val) {
              finance.updateNotificationPreferences(prefs.copyWith(budgetAlerts: val));
            },
          ),

          _buildSwitchTile(
            title: 'Expense Logging Alerts',
            subtitle: 'Instant confirmation alerts whenever a new expense transaction is recorded.',
            icon: Icons.trending_down_rounded,
            value: prefs.expenseNotifications,
            onChanged: (val) {
              finance.updateNotificationPreferences(prefs.copyWith(expenseNotifications: val));
            },
          ),

          _buildSwitchTile(
            title: 'Savings Milestones',
            subtitle: 'Celebrate progress updates when you reach savings goals and targets.',
            icon: Icons.savings_rounded,
            value: prefs.savingsAlerts,
            onChanged: (val) {
              finance.updateNotificationPreferences(prefs.copyWith(savingsAlerts: val));
            },
          ),

          const SizedBox(height: 12),
          const Text(
            'Periodic Summaries',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 12),

          _buildSwitchTile(
            title: 'Daily Spending Summary',
            subtitle: 'A brief daily recap of your daily spend against your budget pace.',
            icon: Icons.today_rounded,
            value: prefs.dailySummary,
            onChanged: (val) {
              finance.updateNotificationPreferences(prefs.copyWith(dailySummary: val));
            },
          ),

          _buildSwitchTile(
            title: 'Weekly Financial Review',
            subtitle: 'End-of-week overview showing where your money went and opportunities to save.',
            icon: Icons.calendar_view_week_rounded,
            value: prefs.weeklySummary,
            onChanged: (val) {
              finance.updateNotificationPreferences(prefs.copyWith(weeklySummary: val));
            },
          ),
        ],
      ),
    );
  }
}
