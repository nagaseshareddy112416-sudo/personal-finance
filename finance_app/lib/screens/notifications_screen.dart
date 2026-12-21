import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/finance_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/theme.dart';
import 'budget_screen.dart';
import 'bill_reminders_screen.dart';
import 'savings_screen.dart';
import 'transactions_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FinanceProvider>().fetchNotifications();
    });
  }

  void _navigateToRelatedScreen(String? screen) {
    if (screen == null || screen.isEmpty) return;

    final s = screen.toLowerCase();
    if (s.contains('budget')) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BudgetScreen()));
    } else if (s.contains('bill') || s.contains('reminder')) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BillRemindersScreen()));
    } else if (s.contains('saving') || s.contains('goal')) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SavingsScreen()));
    } else if (s.contains('expense') || s.contains('transaction')) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TransactionsScreen()));
    }
  }

  String _formatTimestamp(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.isNegative || diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return '1d ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode(context);
    final finance = context.watch<FinanceProvider>();
    final notifications = finance.notifications;

    // Default sample list matching reference image if none returned from API
    final List<Map<String, dynamic>> displayItems = notifications.isNotEmpty
        ? notifications.map((n) => {
            'id': n.id,
            'title': n.title,
            'message': n.message,
            'time': _formatTimestamp(n.createdAt),
            'type': n.category.toLowerCase(),
            'isRead': n.isRead,
            'targetScreen': n.actionScreen,
          }).toList()
        : [
            {
              'id': 1,
              'title': 'Budget Alert',
              'message': 'You have spent 60% of your monthly budget.',
              'time': '2h ago',
              'type': 'budget',
              'isRead': false,
              'targetScreen': 'budget',
            },
            {
              'id': 2,
              'title': 'Bill Reminder',
              'message': 'PG Rent is due on Apr 30, 2025.',
              'time': '1d ago',
              'type': 'bill',
              'isRead': false,
              'targetScreen': 'bill',
            },
            {
              'id': 3,
              'title': 'Savings Goal',
              'message': 'You are 70% towards your savings goal.',
              'time': '2d ago',
              'type': 'savings',
              'isRead': true,
              'targetScreen': 'savings',
            },
            {
              'id': 4,
              'title': 'Expense Added',
              'message': '₹450 spent on Food.',
              'time': '2d ago',
              'type': 'expense',
              'isRead': true,
              'targetScreen': 'transactions',
            },
          ];

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(isDark),
      appBar: AppBar(
        title: Text(
          finance.unreadNotificationCount > 0
              ? 'Notifications (${finance.unreadNotificationCount})'
              : 'Notifications',
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          TextButton(
            onPressed: () {
              finance.markAllNotificationsRead();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('All notifications marked as read.'),
                  behavior: SnackBarBehavior.floating,
                  duration: Duration(seconds: 1),
                ),
              );
            },
            child: Text(
              'Mark all as read',
              style: TextStyle(
                color: isDark ? AppTheme.gold : const Color(0xFF059669),
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.gold,
        onRefresh: () => finance.fetchNotifications(),
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          itemCount: displayItems.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final item = displayItems[index];
            final type = item['type'] as String;
            final title = item['title'] as String;
            final message = item['message'] as String;
            final time = item['time'] as String;
            final isRead = item['isRead'] as bool;
            final targetScreen = item['targetScreen'] as String?;

            IconData icon;
            Color iconColor;
            Color iconBgColor;

            switch (type) {
              case 'income':
                icon = Icons.arrow_downward_rounded;
                iconColor = const Color(0xFF10B981);
                iconBgColor = const Color(0xFFD1FAE5);
                break;
              case 'expense':
                icon = Icons.arrow_upward_rounded;
                iconColor = const Color(0xFFEF4444);
                iconBgColor = const Color(0xFFFEE2E2);
                break;
              case 'budget':
                icon = Icons.notifications_rounded;
                iconColor = const Color(0xFFF59E0B);
                iconBgColor = const Color(0xFFFEF3C7);
                break;
              case 'bill':
                icon = Icons.description_rounded;
                iconColor = const Color(0xFF3B82F6);
                iconBgColor = const Color(0xFFDBEAFE);
                break;
              case 'savings':
                icon = Icons.star_rounded;
                iconColor = const Color(0xFFF97316);
                iconBgColor = const Color(0xFFFFEDD5);
                break;
              default:
                icon = Icons.check_circle_rounded;
                iconColor = const Color(0xFF10B981);
                iconBgColor = const Color(0xFFD1FAE5);
                break;
            }

            if (isDark) {
              iconBgColor = iconColor.withValues(alpha: 0.18);
            }

            return Dismissible(
              key: Key('notif_${item['id']}_$index'),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                decoration: BoxDecoration(
                  color: AppTheme.dangerRed,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
              ),
              onDismissed: (_) {
                if (item['id'] is int && notifications.isNotEmpty) {
                  finance.deleteNotification(item['id'] as int);
                }
              },
              child: InkWell(
                onTap: () {
                  if (item['id'] is int && notifications.isNotEmpty && !isRead) {
                    finance.markNotificationRead(item['id'] as int);
                  }
                  _navigateToRelatedScreen(targetScreen);
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.getCardColor(isDark),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isRead
                          ? AppTheme.getBorderColor(isDark)
                          : (isDark ? AppTheme.gold.withValues(alpha: 0.4) : const Color(0xFFFDE68A)),
                      width: isRead ? 1 : 1.5,
                    ),
                    boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Circular Icon Avatar
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: iconBgColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, color: iconColor, size: 20),
                      ),
                      const SizedBox(width: 14),

                      // Title & Message
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  title,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.getTextPrimaryColor(isDark),
                                  ),
                                ),
                                Text(
                                  time,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.getTextMutedColor(isDark),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              message,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                color: AppTheme.getTextSecondaryColor(isDark),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
