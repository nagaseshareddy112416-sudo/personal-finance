import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/bill_reminder.dart';
import '../providers/finance_provider.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';

class BillRemindersScreen extends StatefulWidget {
  const BillRemindersScreen({super.key});

  @override
  State<BillRemindersScreen> createState() => _BillRemindersScreenState();
}

class _BillRemindersScreenState extends State<BillRemindersScreen> {
  final List<String> _categories = [
    'Rent',
    'PG Fees',
    'Hostel Fees',
    'Electricity',
    'Water',
    'Internet',
    'Mobile Recharge',
    'Loan Payment',
    'Subscriptions',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FinanceProvider>().fetchReminders();
    });
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'rent':
      case 'pg fees':
      case 'hostel fees':
        return Icons.apartment_rounded;
      case 'electricity':
        return Icons.electric_bolt_rounded;
      case 'water':
        return Icons.water_drop_rounded;
      case 'internet':
        return Icons.wifi_rounded;
      case 'mobile recharge':
        return Icons.smartphone_rounded;
      case 'loan payment':
        return Icons.credit_card_rounded;
      case 'subscriptions':
        return Icons.subscriptions_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'rent':
      case 'pg fees':
      case 'hostel fees':
        return const Color(0xFF6366F1); // Indigo
      case 'electricity':
        return const Color(0xFFF59E0B); // Amber
      case 'water':
        return const Color(0xFF0EA5E9); // Sky
      case 'internet':
        return const Color(0xFF8B5CF6); // Purple
      case 'mobile recharge':
        return const Color(0xFF10B981); // Emerald
      case 'loan payment':
        return const Color(0xFFEF4444); // Red
      case 'subscriptions':
        return const Color(0xFFEC4899); // Pink
      default:
        return AppTheme.primaryGreen;
    }
  }

  void _showAddEditReminderDialog([BillReminder? existing]) {
    final titleController = TextEditingController(text: existing?.title ?? '');
    final amountController = TextEditingController(text: existing != null ? existing.amount.toStringAsFixed(0) : '');
    final notesController = TextEditingController(text: existing?.notes ?? '');
    String selectedCat = existing != null && _categories.contains(existing.category) ? existing.category : _categories.first;
    int dueDay = existing?.dueDay ?? 5;
    TimeOfDay reminderTime = const TimeOfDay(hour: 9, minute: 0);

    if (existing?.reminderTime != null && existing!.reminderTime!.contains(':')) {
      final parts = existing.reminderTime!.split(':');
      final h = int.tryParse(parts[0]) ?? 9;
      final m = int.tryParse(parts[1]) ?? 0;
      reminderTime = TimeOfDay(hour: h, minute: m);
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          decoration: const BoxDecoration(
            color: AppTheme.backgroundWhite,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.borderSubtle,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  existing == null ? 'Add Bill Reminder' : 'Edit Bill Reminder',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                ),
                const SizedBox(height: 16),

                // Title
                TextField(
                  controller: titleController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Bill / Reminder Name',
                    hintText: 'e.g. PG Rent & Mess, Electricity Bill',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: AppTheme.neutralLight,
                  ),
                ),
                const SizedBox(height: 12),

                // Category & Due Day Row
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<String>(
                        value: selectedCat,
                        decoration: InputDecoration(
                          labelText: 'Category',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          filled: true,
                          fillColor: AppTheme.neutralLight,
                        ),
                        items: _categories
                            .map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13))))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setModalState(() => selectedCat = val);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<int>(
                        value: dueDay,
                        decoration: InputDecoration(
                          labelText: 'Due Day',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          filled: true,
                          fillColor: AppTheme.neutralLight,
                        ),
                        items: List.generate(31, (i) => i + 1)
                            .map((d) => DropdownMenuItem(value: d, child: Text('$d th', style: const TextStyle(fontSize: 13))))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setModalState(() => dueDay = val);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Amount
                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Estimated Amount (₹)',
                    hintText: 'e.g. 6500',
                    prefixText: '₹ ',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: AppTheme.neutralLight,
                  ),
                ),
                const SizedBox(height: 12),

                // Reminder Time Picker
                InkWell(
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: reminderTime,
                    );
                    if (picked != null) {
                      setModalState(() => reminderTime = picked);
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: AppTheme.neutralLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.alarm_rounded, color: AppTheme.textSecondary, size: 20),
                            SizedBox(width: 10),
                            Text('Reminder Time', style: TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
                          ],
                        ),
                        Text(
                          '${reminderTime.hour.toString().padLeft(2, '0')}:${reminderTime.minute.toString().padLeft(2, '0')}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryGreenDark,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Notes (Optional)
                TextField(
                  controller: notesController,
                  decoration: InputDecoration(
                    labelText: 'Notes (Optional)',
                    hintText: 'Account number, consumer ID, or notes',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: AppTheme.neutralLight,
                  ),
                ),
                const SizedBox(height: 20),

                // Save Button
                ElevatedButton(
                  onPressed: () async {
                    final title = titleController.text.trim();
                    final amount = double.tryParse(amountController.text.trim()) ?? 0.0;
                    if (title.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please enter a title for the reminder.')),
                      );
                      return;
                    }

                    final timeStr =
                        '${reminderTime.hour.toString().padLeft(2, '0')}:${reminderTime.minute.toString().padLeft(2, '0')}';

                    final reminder = BillReminder(
                      id: existing?.id ?? 0,
                      title: title,
                      category: selectedCat,
                      amount: amount,
                      dueDay: dueDay,
                      reminderTime: timeStr,
                      isActive: existing?.isActive ?? true,
                      notes: notesController.text.trim().isNotEmpty ? notesController.text.trim() : null,
                    );

                    Navigator.of(ctx).pop();
                    final finance = context.read<FinanceProvider>();
                    if (existing == null) {
                      await finance.addReminder(reminder);
                    } else {
                      await finance.updateReminder(reminder);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    existing == null ? 'Save Reminder' : 'Update Reminder',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final reminders = finance.reminders;

    final totalMonthlyCommitment = reminders.where((r) => r.isActive).fold(0.0, (acc, r) => acc + r.amount);

    return Scaffold(
      backgroundColor: AppTheme.backgroundWhite,
      appBar: AppBar(
        title: const Text(
          'Bill & Rent Reminders',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AppTheme.textPrimary),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditReminderDialog(),
        backgroundColor: AppTheme.primaryGreen,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Add Reminder', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: reminders.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.alarm_add_rounded, size: 48, color: AppTheme.primaryGreen),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No Bill Reminders Yet',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Track recurring payments like PG rent, hostel fees, electricity bills, internet, and subscriptions to never miss a due date.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.4),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => _showAddEditReminderDialog(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Create First Reminder'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: () => finance.fetchReminders(),
              color: AppTheme.primaryGreen,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                children: [
                  // Total Monthly Commitments Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF064E3B), Color(0xFF059669)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryGreen.withValues(alpha: 0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Monthly Recurring Total',
                              style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              CurrencyFormatter.format(totalMonthlyCommitment),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${reminders.where((r) => r.isActive).length} Active',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Upcoming Recurring Bills',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 10),

                  // Reminders List
                  ...reminders.map((reminder) {
                    final catColor = _getCategoryColor(reminder.category);
                    final catIcon = _getCategoryIcon(reminder.category);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: AppTheme.cardBackground,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: AppTheme.borderSubtle),
                        ),
                        child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: catColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(catIcon, color: catColor, size: 24),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                reminder.title,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppTheme.textPrimary),
                              ),
                            ),
                            Text(
                              CurrencyFormatter.format(reminder.amount),
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppTheme.textPrimary),
                            ),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.neutralLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Due: ${reminder.dueDay}th of month',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (reminder.reminderTime != null)
                                Text(
                                  '⏰ ${reminder.reminderTime}',
                                  style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                ),
                            ],
                          ),
                        ),
                        trailing: PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert_rounded, color: AppTheme.textMuted),
                          onSelected: (val) {
                            if (val == 'edit') {
                              _showAddEditReminderDialog(reminder);
                            } else if (val == 'toggle') {
                              finance.updateReminder(reminder.copyWith(isActive: !reminder.isActive));
                            } else if (val == 'delete') {
                              finance.deleteReminder(reminder.id);
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'edit',
                              child: const Row(
                                children: [
                                  Icon(Icons.edit_outlined, size: 18),
                                  SizedBox(width: 8),
                                  Text('Edit'),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'toggle',
                              child: Row(
                                children: [
                                  Icon(reminder.isActive ? Icons.alarm_off_rounded : Icons.alarm_rounded, size: 18),
                                  SizedBox(width: 8),
                                  Text(reminder.isActive ? 'Turn Off' : 'Turn On'),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete_outline_rounded, size: 18, color: AppTheme.dangerRed),
                                  SizedBox(width: 8),
                                  Text('Delete', style: TextStyle(color: AppTheme.dangerRed)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                  }),
                ],
              ),
            ),
    );
  }
}
