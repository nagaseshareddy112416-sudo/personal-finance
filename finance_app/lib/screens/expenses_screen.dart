import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/expense.dart';
import '../providers/finance_provider.dart';
import '../utils/categories.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/transaction_tile.dart';
import 'add_expense_screen.dart';

class ExpensesScreen extends StatefulWidget {
  final VoidCallback? onNavigateBackToDashboard;

  const ExpensesScreen({super.key, this.onNavigateBackToDashboard});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  String? _selectedCategory;
  DateTime? _selectedDailyFilter;

  final List<String> _categories = [
    'All',
    ...AppCategories.expenseCategories,
  ];

  Future<void> _navigateToAddEditExpense([Expense? expense]) async {
    final res = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddExpenseScreen(expenseToEdit: expense),
      ),
    );

    if (res == true && mounted) {
      // Immediately reload expenses and refresh provider
      context.read<FinanceProvider>().loadExpenses(
        filterDate: _selectedDailyFilter,
        filterCategory: _selectedCategory == 'All' ? null : _selectedCategory,
      );
    }
  }

  void _confirmDelete(BuildContext context, Expense expense) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Expense'),
        content: Text('Are you sure you want to delete "${expense.name}" of ${CurrencyFormatter.format(expense.amount)}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await context.read<FinanceProvider>().deleteExpense(expense.id);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickFilterDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDailyFilter ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _selectedDailyFilter = picked);
      if (!mounted) return;
      context.read<FinanceProvider>().loadExpenses(
            filterDate: picked,
            filterCategory: _selectedCategory == 'All' ? null : _selectedCategory,
          );
    }
  }

  void _clearDateFilter() {
    setState(() => _selectedDailyFilter = null);
    context.read<FinanceProvider>().loadExpenses(
          filterDate: null,
          filterCategory: _selectedCategory == 'All' ? null : _selectedCategory,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FinanceProvider>(
      builder: (context, provider, child) {
        final expenses = provider.expenses;
        final totalExpenses = expenses.fold<double>(0.0, (sum, e) => sum + e.amount);

        return Scaffold(
          backgroundColor: AppTheme.backgroundSoftGrey,
          appBar: AppBar(
            title: const Text('Daily Expenses'),
            leading: widget.onNavigateBackToDashboard != null
                ? IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    tooltip: 'Back to Dashboard',
                    onPressed: widget.onNavigateBackToDashboard,
                  )
                : null,
            actions: [
              IconButton(
                icon: const Icon(Icons.add_circle_outline, color: AppTheme.dangerRed),
                tooltip: 'Add Expense',
                onPressed: () => _navigateToAddEditExpense(),
              ),
            ],
          ),
          body: RefreshIndicator(
            color: AppTheme.primaryGreen,
            onRefresh: () => provider.loadExpenses(
              filterDate: _selectedDailyFilter,
              filterCategory: _selectedCategory == 'All' ? null : _selectedCategory,
            ),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Total Expenses Header Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.dangerRedLight.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.dangerRed.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _selectedDailyFilter != null
                                  ? 'Expenses for ${CurrencyFormatter.formatDate(_selectedDailyFilter!)}'
                                  : 'Total Expenses (Selected Month)',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.dangerRed,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              CurrencyFormatter.format(totalExpenses),
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.dangerRed,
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
                          child: const Icon(Icons.arrow_upward_rounded,
                              color: AppTheme.dangerRed, size: 24),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Filter Row: Date filter & reset
                  Row(
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(
                          _selectedDailyFilter == null
                              ? 'Filter by Date'
                              : CurrencyFormatter.formatDate(_selectedDailyFilter!),
                          style: const TextStyle(fontSize: 13),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _selectedDailyFilter == null
                              ? AppTheme.textSecondary
                              : AppTheme.primaryGreen,
                          side: BorderSide(
                            color: _selectedDailyFilter == null
                                ? AppTheme.borderSubtle
                                : AppTheme.primaryGreen,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: _pickFilterDate,
                      ),
                      if (_selectedDailyFilter != null) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.cancel_outlined,
                              size: 20, color: AppTheme.textMuted),
                          tooltip: 'Clear Date Filter',
                          onPressed: _clearDateFilter,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Category Filter Chips
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _categories.length,
                      separatorBuilder: (_, i) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final cat = _categories[index];
                        final isSelected = (_selectedCategory == null && cat == 'All') ||
                            _selectedCategory == cat;

                        return ChoiceChip(
                          label: Text(
                            cat,
                            style: TextStyle(
                              fontSize: 12,
                              color: isSelected ? Colors.white : AppTheme.textSecondary,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: AppTheme.primaryGreen,
                          backgroundColor: AppTheme.surfaceGrey,
                          side: BorderSide.none,
                          onSelected: (selected) {
                            setState(() {
                              _selectedCategory = cat == 'All' ? null : cat;
                            });
                            provider.loadExpenses(
                              filterDate: _selectedDailyFilter,
                              filterCategory: cat == 'All' ? null : cat,
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Expense Records Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Expense History',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        '${expenses.length} records',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (expenses.isEmpty)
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
                          const Icon(Icons.receipt_long_outlined,
                              size: 40, color: AppTheme.textMuted),
                          const SizedBox(height: 12),
                          const Text(
                            'No expenses recorded',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Tap "Add Expense" to start tracking daily food, bills, or shopping.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Add Expense'),
                            style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.dangerRed),
                            onPressed: () => _navigateToAddEditExpense(),
                          ),
                        ],
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: expenses.length,
                      itemBuilder: (context, index) {
                        final item = expenses[index];
                        return TransactionTile(
                          title: item.name,
                          subtitle: '${item.category} • ${item.paymentMethod}',
                          amount: item.amount,
                          date: item.date,
                          isIncome: false,
                          badgeText: item.category,
                          onEdit: () => _navigateToAddEditExpense(item),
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
            backgroundColor: AppTheme.dangerRed,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Add Expense'),
            onPressed: () => _navigateToAddEditExpense(),
          ),
        );
      },
    );
  }
}
