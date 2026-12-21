import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/savings_goal.dart';
import '../models/savings_transaction.dart';
import '../providers/finance_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import 'add_savings_transaction_sheet.dart';

class SavingsScreen extends StatefulWidget {
  const SavingsScreen({super.key});

  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FinanceProvider>().loadSavings();
      context.read<FinanceProvider>().loadSavingsGoals();
      context.read<FinanceProvider>().loadSavingsTransactions();
    });
  }

  void _showAddGoalDialog() {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    final titleCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    final initialCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.getCardColor(isDark),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppTheme.getBorderColor(isDark)),
        ),
        title: Text(
          'Add Savings Goal',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: AppTheme.getTextPrimaryColor(isDark),
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Goal Name', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.getTextSecondaryColor(isDark))),
              const SizedBox(height: 6),
              TextField(
                controller: titleCtrl,
                style: TextStyle(color: AppTheme.getTextPrimaryColor(isDark)),
                decoration: InputDecoration(
                  hintText: 'e.g. Buy a Laptop, Emergency Fund',
                  filled: true,
                  fillColor: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                ),
              ),
              const SizedBox(height: 14),
              Text('Target Amount (₹)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.getTextSecondaryColor(isDark))),
              const SizedBox(height: 6),
              TextField(
                controller: targetCtrl,
                keyboardType: TextInputType.number,
                style: TextStyle(color: AppTheme.getTextPrimaryColor(isDark)),
                decoration: InputDecoration(
                  hintText: '60000',
                  prefixText: '₹ ',
                  filled: true,
                  fillColor: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                ),
              ),
              const SizedBox(height: 14),
              Text('Initial Saved Amount (₹)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.getTextSecondaryColor(isDark))),
              const SizedBox(height: 6),
              TextField(
                controller: initialCtrl,
                keyboardType: TextInputType.number,
                style: TextStyle(color: AppTheme.getTextPrimaryColor(isDark)),
                decoration: InputDecoration(
                  hintText: '0',
                  prefixText: '₹ ',
                  filled: true,
                  fillColor: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                ),
              ),
            ],
          ),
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
              final title = titleCtrl.text.trim();
              final target = double.tryParse(targetCtrl.text.trim()) ?? 0;
              final current = double.tryParse(initialCtrl.text.trim()) ?? 0;
              if (title.isEmpty || target <= 0) return;

              Navigator.of(ctx).pop();
              final newGoal = SavingsGoal(
                title: title,
                targetAmount: target,
                currentAmount: current,
              );
              await context.read<FinanceProvider>().createSavingsGoal(newGoal);
            },
            child: const Text('Add Goal', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteTransaction(SavingsTransaction tx) {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.getCardColor(isDark),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Delete Savings Transaction?',
          style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.getTextPrimaryColor(isDark)),
        ),
        content: Text(
          'Are you sure you want to delete "${tx.description ?? tx.type}" of ${CurrencyFormatter.format(tx.amount)}?',
          style: TextStyle(color: AppTheme.getTextSecondaryColor(isDark)),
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
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await context.read<FinanceProvider>().deleteSavingsTransaction(tx.id);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode(context);
    final finance = context.watch<FinanceProvider>();
    final savings = finance.savings;
    final goals = finance.savingsGoals;
    final transactions = finance.savingsTransactions.isNotEmpty
        ? finance.savingsTransactions
        : savings.recentTransactions;

    final cardBg = AppTheme.getCardColor(isDark);
    final borderCol = AppTheme.getBorderColor(isDark);
    final textPrimary = AppTheme.getTextPrimaryColor(isDark);
    final textSecondary = AppTheme.getTextSecondaryColor(isDark);
    final bgCol = AppTheme.getBackgroundColor(isDark);

    return Scaffold(
      backgroundColor: bgCol,
      appBar: AppBar(
        title: const Text('Savings Management'),
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppTheme.gold),
            tooltip: 'Add Goal',
            onPressed: _showAddGoalDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: () => finance.refreshAll(),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.gold,
        onRefresh: () => finance.refreshAll(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Total Savings Balance Hero Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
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
                      children: [
                        const Text(
                          'TOTAL SAVINGS BALANCE',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: Color(0xFF451A03),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.28),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.savings_rounded, color: Color(0xFF1E1B4B), size: 22),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        CurrencyFormatter.format(savings.totalSavingsBalance),
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1E1B4B),
                          letterSpacing: -0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          'Deposits: ${CurrencyFormatter.format(savings.totalDeposits)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF047857),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text('•', style: TextStyle(color: Color(0xFF451A03), fontWeight: FontWeight.bold)),
                        const SizedBox(width: 8),
                        Text(
                          'Withdrawals: ${CurrencyFormatter.format(savings.totalWithdrawals)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB91C1C),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. Action Buttons: "Add to Savings" & "Withdraw from Savings"
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => AddSavingsTransactionSheet.show(context, isWithdrawal: false),
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: const Text('Add to Savings', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.gold,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => AddSavingsTransactionSheet.show(context, isWithdrawal: true),
                      icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                      label: const Text('Withdraw', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: isDark ? AppTheme.goldLight : AppTheme.goldDark,
                        side: BorderSide(color: isDark ? AppTheme.goldLight : AppTheme.goldDark, width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // 3. Month Summary Cards
              Row(
                children: [
                  Expanded(
                    child: _buildMiniStatCard(
                      isDark: isDark,
                      label: 'Month Deposits',
                      amount: CurrencyFormatter.format(savings.periodDeposits),
                      color: AppTheme.successGreen,
                      icon: Icons.arrow_upward_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildMiniStatCard(
                      isDark: isDark,
                      label: 'Month Withdrawals',
                      amount: CurrencyFormatter.format(savings.periodWithdrawals),
                      color: AppTheme.dangerRed,
                      icon: Icons.arrow_downward_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildMiniStatCard(
                      isDark: isDark,
                      label: 'Net Saved',
                      amount: CurrencyFormatter.format(savings.periodNetSavings),
                      color: AppTheme.gold,
                      icon: Icons.savings_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 4. Savings Goals Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Savings Goals',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _showAddGoalDialog,
                    icon: const Icon(Icons.add_rounded, size: 16, color: AppTheme.gold),
                    label: const Text('Add Goal', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w700, fontSize: 13)),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (goals.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: borderCol),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.flag_outlined, size: 36, color: AppTheme.getTextMutedColor(isDark)),
                      const SizedBox(height: 8),
                      Text('No savings goals created yet', style: TextStyle(fontWeight: FontWeight.w700, color: textPrimary)),
                      const SizedBox(height: 4),
                      Text('Tap "Add Goal" to create your first target.', style: TextStyle(fontSize: 12, color: textSecondary)),
                    ],
                  ),
                )
              else
                ...goals.map((g) {
                  final pct = g.progressPercentage;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: borderCol),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.gold.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.flag_rounded, color: AppTheme.gold, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    g.title,
                                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textPrimary),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${CurrencyFormatter.format(g.currentAmount)} / ${CurrencyFormatter.format(g.targetAmount)}',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: g.isCompleted ? AppTheme.successGreen : AppTheme.gold.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                g.isCompleted ? 'Achieved 🎉' : '${pct.toStringAsFixed(0)}%',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: g.isCompleted ? Colors.white : AppTheme.gold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: (pct / 100.0).clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: isDark ? AppTheme.borderDark : const Color(0xFFE2E8F0),
                            valueColor: AlwaysStoppedAnimation<Color>(g.isCompleted ? AppTheme.successGreen : AppTheme.gold),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 20),

              // 5. Recent Savings Transactions History
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Savings Transactions History',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (transactions.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: borderCol),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.receipt_long_rounded, size: 36, color: AppTheme.getTextMutedColor(isDark)),
                      const SizedBox(height: 8),
                      Text('No savings transactions yet', style: TextStyle(fontWeight: FontWeight.w700, color: textPrimary)),
                      const SizedBox(height: 4),
                      Text('Tap "Add to Savings" to record your first deposit.', style: TextStyle(fontSize: 12, color: textSecondary)),
                    ],
                  ),
                )
              else
                ...transactions.map((tx) {
                  final isDep = tx.isDeposit;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderCol),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: (isDep ? AppTheme.successGreen : AppTheme.dangerRed).withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isDep ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                            color: isDep ? AppTheme.successGreen : AppTheme.dangerRed,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tx.description ?? (isDep ? 'Savings Deposit' : 'Savings Withdrawal'),
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textPrimary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${CurrencyFormatter.formatDate(tx.date)}${tx.accountOrGoalName != null ? ' • ${tx.accountOrGoalName}' : ''}',
                                style: TextStyle(fontSize: 11, color: textSecondary),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${isDep ? '+' : '-'}${CurrencyFormatter.format(tx.amount)}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: isDep ? AppTheme.successGreen : AppTheme.dangerRed,
                              ),
                            ),
                            const SizedBox(height: 4),
                            GestureDetector(
                              onTap: () => _confirmDeleteTransaction(tx),
                              child: Text(
                                'Delete',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.dangerRed.withValues(alpha: 0.8)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniStatCard({
    required bool isDark,
    required String label,
    required String amount,
    required Color color,
    required IconData icon,
  }) {
    final cardBg = AppTheme.getCardColor(isDark);
    final borderCol = AppTheme.getBorderColor(isDark);
    final textSecondary = AppTheme.getTextSecondaryColor(isDark);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderCol),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: textSecondary),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              amount,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
