import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/budget.dart';
import '../providers/finance_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/categories.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  int _selectedPeriod = 0; // 0 = Monthly, 1 = Weekly, 2 = Yearly

  final List<String> _categories = AppCategories.expenseCategories;

  IconData _getCategoryIcon(String cat) => AppCategories.getIcon(cat);

  Color _getCategoryColor(String cat) => AppCategories.getColor(cat);

  void _showSetBudgetDialog([BudgetItem? existing]) {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    String selectedCat = existing != null ? AppCategories.normalize(existing.category) : _categories.first;
    final limitController = TextEditingController(
      text: existing != null ? existing.monthlyLimit.toStringAsFixed(0) : '4000',
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.getCardColor(isDark),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: AppTheme.getBorderColor(isDark)),
          ),
          title: Text(
            existing != null ? 'Edit Budget' : 'Set Category Budget',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppTheme.getTextPrimaryColor(isDark),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Category',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.getTextSecondaryColor(isDark)),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: selectedCat,
                dropdownColor: AppTheme.getCardColor(isDark),
                style: TextStyle(color: AppTheme.getTextPrimaryColor(isDark), fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  filled: true,
                  fillColor: isDark ? AppTheme.primaryNavyDark : AppTheme.backgroundLight,
                ),
                items: _categories.map((c) {
                  return DropdownMenuItem(
                    value: c,
                    child: Row(
                      children: [
                        Icon(_getCategoryIcon(c), size: 16, color: _getCategoryColor(c)),
                        const SizedBox(width: 8),
                        Text(c),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setDialogState(() => selectedCat = val);
                },
              ),
              const SizedBox(height: 14),
              Text(
                'Monthly Limit (₹)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.getTextSecondaryColor(isDark)),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: limitController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(color: AppTheme.getTextPrimaryColor(isDark), fontWeight: FontWeight.w700),
                decoration: InputDecoration(
                  prefixText: '₹ ',
                  prefixStyle: TextStyle(
                    color: isDark ? AppTheme.goldLight : AppTheme.goldDark,
                    fontWeight: FontWeight.w800,
                  ),
                  filled: true,
                  fillColor: isDark ? AppTheme.primaryNavyDark : AppTheme.backgroundLight,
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
              onPressed: () async {
                final limit = double.tryParse(limitController.text.trim()) ?? 0.0;
                if (limit <= 0) return;

                Navigator.of(ctx).pop();
                await context.read<FinanceProvider>().setBudget(
                  category: selectedCat,
                  monthlyLimit: limit,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.gold,
                foregroundColor: AppTheme.primaryNavyDark,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Save Budget', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final isDark = context.watch<ThemeProvider>().isDarkMode(context);

    final bgCol = AppTheme.getBackgroundColor(isDark);
    final cardBg = AppTheme.getCardColor(isDark);
    final textPrimary = AppTheme.getTextPrimaryColor(isDark);
    final textSecondary = AppTheme.getTextSecondaryColor(isDark);
    final borderCol = AppTheme.getBorderColor(isDark);

    final budget = finance.budgetSummary;

    // Multiplier based on period: Monthly = 1.0, Weekly = 0.25, Yearly = 12.0
    double multiplier = 1.0;
    if (_selectedPeriod == 1) multiplier = 0.25;
    if (_selectedPeriod == 2) multiplier = 12.0;

    final overallBudget = (budget.totalBudget > 0 ? budget.totalBudget : (finance.dashboard.monthlyIncome > 0 ? finance.dashboard.monthlyIncome * 0.7 : 20000)) * multiplier;
    final totalSpent = budget.totalSpent * multiplier;
    final remaining = (overallBudget - totalSpent).clamp(0.0, double.infinity);
    final utilization = (overallBudget > 0 ? (totalSpent / overallBudget * 100) : 0.0).clamp(0.0, 100.0);

    return Scaffold(
      backgroundColor: bgCol,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.gold.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.bar_chart_rounded, color: AppTheme.gold, size: 20),
            ),
            const SizedBox(width: 10),
            Text(
              'Budget',
              style: TextStyle(
                color: textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded, color: AppTheme.gold, size: 26),
            tooltip: 'Add Budget',
            onPressed: () => _showSetBudgetDialog(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => finance.refreshAll(),
        color: AppTheme.gold,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Period Selector Tabs matching Reference: Monthly, Weekly, Yearly
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: borderCol),
                  boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
                ),
                child: Row(
                  children: [
                    _buildPeriodTab(0, 'Monthly', isDark),
                    _buildPeriodTab(1, 'Weekly', isDark),
                    _buildPeriodTab(2, 'Yearly', isDark),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Overall Budget Card (matching Reference Image)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: borderCol, width: 1),
                  boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Left Budget Details
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Overall Budget',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              CurrencyFormatter.format(overallBudget),
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: textPrimary,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                        // Right Circular Progress with Percentage in Center
                        SizedBox(
                          width: 72,
                          height: 72,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: utilization / 100.0,
                                strokeWidth: 8,
                                backgroundColor: isDark ? AppTheme.borderDark : AppTheme.borderLight,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  utilization >= 100
                                      ? AppTheme.dangerRed
                                      : (utilization >= 80 ? AppTheme.gold : AppTheme.successGreen),
                                ),
                              ),
                              Text(
                                '${utilization.toStringAsFixed(0)}%',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Divider(color: borderCol, height: 1),
                    const SizedBox(height: 14),

                    // Bottom Row: Spent vs Remaining
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppTheme.successGreen,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Spent', style: TextStyle(fontSize: 11, color: textSecondary)),
                                Text(
                                  CurrencyFormatter.format(totalSpent),
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textPrimary),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppTheme.orangeAccent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Remaining', style: TextStyle(fontSize: 11, color: textSecondary)),
                                Text(
                                  CurrencyFormatter.format(remaining),
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textPrimary),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Category Budgets Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Category Budgets',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _showSetBudgetDialog(),
                    icon: const Icon(Icons.add_rounded, size: 16, color: AppTheme.gold),
                    label: Text(
                      'Add Budget',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppTheme.goldLight : AppTheme.goldDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Category Budgets List
              if (budget.budgets.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: borderCol),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.pie_chart_outline_rounded, size: 36, color: AppTheme.getTextMutedColor(isDark)),
                      const SizedBox(height: 10),
                      Text(
                        'No category budgets set yet',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textPrimary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Set limits for Food, Transport, and Shopping to control monthly expenses.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: textSecondary),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        onPressed: () => _showSetBudgetDialog(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.gold,
                          foregroundColor: AppTheme.primaryNavyDark,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Set First Budget', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                )
              else
                ...budget.budgets.map((b) {
                  final catColor = _getCategoryColor(b.category);
                  final catIcon = _getCategoryIcon(b.category);
                  final catLimit = b.monthlyLimit * multiplier;
                  final catSpent = b.spent * multiplier;
                  final pct = (catLimit > 0 ? (catSpent / catLimit) : 0.0).clamp(0.0, 1.0);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: borderCol),
                      boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: catColor.withValues(alpha: isDark ? 0.2 : 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(catIcon, color: catColor, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                b.category,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                            Text(
                              '${CurrencyFormatter.format(catSpent)} / ${CurrencyFormatter.format(catLimit)}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: pct >= 1.0
                                    ? AppTheme.dangerRed
                                    : (pct >= 0.8 ? AppTheme.goldDark : textPrimary),
                              ),
                            ),
                            PopupMenuButton<String>(
                              icon: Icon(Icons.more_vert_rounded, size: 18, color: textSecondary),
                              onSelected: (val) {
                                if (val == 'edit') _showSetBudgetDialog(b);
                                if (val == 'delete') finance.deleteBudget(b.id);
                              },
                              itemBuilder: (_) => [
                                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete', style: TextStyle(color: AppTheme.dangerRed)),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: pct,
                            minHeight: 7,
                            backgroundColor: isDark ? AppTheme.borderDark : AppTheme.borderLight,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              pct >= 1.0
                                  ? AppTheme.dangerRed
                                  : (pct >= 0.8 ? AppTheme.gold : catColor),
                            ),
                          ),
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

  Widget _buildPeriodTab(int index, String label, bool isDark) {
    final isSelected = _selectedPeriod == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedPeriod = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? (isDark ? AppTheme.gold : AppTheme.goldDark) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isSelected
                  ? (isDark ? AppTheme.primaryNavyDark : Colors.white)
                  : AppTheme.getTextSecondaryColor(isDark),
            ),
          ),
        ),
      ),
    );
  }
}
