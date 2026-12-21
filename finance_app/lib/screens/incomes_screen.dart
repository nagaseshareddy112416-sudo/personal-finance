import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/income.dart';
import '../providers/auth_provider.dart';
import '../providers/finance_provider.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/salary_settings_dialog.dart';
import '../widgets/transaction_tile.dart';
import 'add_income_screen.dart';

class IncomesScreen extends StatelessWidget {
  final VoidCallback? onNavigateBackToDashboard;

  const IncomesScreen({super.key, this.onNavigateBackToDashboard});

  Future<void> _navigateToAddEditIncome(BuildContext context, [Income? income]) async {
    final res = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddIncomeScreen(incomeToEdit: income),
      ),
    );

    if (res == true && context.mounted) {
      context.read<FinanceProvider>().loadIncomes();
    }
  }

  void _confirmDelete(BuildContext context, Income income) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Income'),
        content: Text('Are you sure you want to delete "${income.source}" of ${CurrencyFormatter.format(income.amount)}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await context.read<FinanceProvider>().deleteIncome(income.id);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FinanceProvider>(
      builder: (context, provider, child) {
        final incomes = provider.incomes;
        final totalIncome = incomes.fold<double>(0.0, (sum, i) => sum + i.amount);

        return Scaffold(
          backgroundColor: AppTheme.backgroundSoftGrey,
          appBar: AppBar(
            title: const Text('Income Records'),
            leading: onNavigateBackToDashboard != null
                ? IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    tooltip: 'Back to Dashboard',
                    onPressed: onNavigateBackToDashboard,
                  )
                : null,
            actions: [
              IconButton(
                icon: const Icon(Icons.add_circle_outline, color: AppTheme.primaryGreen),
                tooltip: 'Add Income',
                onPressed: () => _navigateToAddEditIncome(context),
              ),
            ],
          ),
          body: RefreshIndicator(
            color: AppTheme.primaryGreen,
            onRefresh: () => provider.loadIncomes(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Total Income Header Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.accentGreen.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.primaryGreenLight.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total Income (Selected Month)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.primaryGreenDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              CurrencyFormatter.format(totalIncome),
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primaryGreenDark,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.arrow_downward_rounded,
                              color: AppTheme.primaryGreen, size: 24),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Recurring Monthly Salary Banner
                  Builder(
                    builder: (ctx) {
                      final user = ctx.watch<AuthProvider>().currentUser;
                      final salary = user?.monthlySalary ?? 0.0;
                      return InkWell(
                        onTap: () => SalarySettingsDialog.show(ctx),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade50.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppTheme.gold.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: AppTheme.gold,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.payments_rounded, color: Colors.white, size: 16),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Default Recurring Monthly Salary',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF8B6508),
                                      ),
                                    ),
                                    Text(
                                      salary > 0
                                          ? '${CurrencyFormatter.format(salary)} / mo (Credit: Day ${user?.salaryCreditDay ?? 1})'
                                          : 'Tap to configure your monthly salary',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.gold.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.edit_rounded, color: AppTheme.gold, size: 13),
                                    SizedBox(width: 4),
                                    Text(
                                      'Edit',
                                      style: TextStyle(
                                        color: AppTheme.gold,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),

                  // Income Entries List
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Income History',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        '${incomes.length} records',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (incomes.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: AppTheme.cardBackground,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.wallet_outlined,
                              size: 40, color: AppTheme.textMuted),
                          const SizedBox(height: 12),
                          const Text(
                            'No income recorded yet',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Tap "Add Income" to record salary, dividends, or freelance earnings.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Add Income'),
                            onPressed: () => _navigateToAddEditIncome(context),
                          ),
                        ],
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: incomes.length,
                      itemBuilder: (context, index) {
                        final item = incomes[index];
                        return TransactionTile(
                          title: item.source,
                          subtitle: item.description ?? '',
                          amount: item.amount,
                          date: item.date,
                          isIncome: true,
                          onEdit: () => _navigateToAddEditIncome(context, item),
                          onDelete: () => _confirmDelete(context, item),
                        );
                      },
                    ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppTheme.primaryGreen,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Add Income'),
            onPressed: () => _navigateToAddEditIncome(context),
          ),
        );
      },
    );
  }
}
