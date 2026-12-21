import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/expense.dart';
import '../models/income.dart';
import '../providers/finance_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/categories.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/transaction_tile.dart';
import 'add_expense_screen.dart';
import 'add_income_screen.dart';

class TransactionsScreen extends StatefulWidget {
  final int initialFilter; // 0 = All, 1 = Income, 2 = Expense
  final String? initialCategory;
  final String? initialBank;

  const TransactionsScreen({
    super.key,
    this.initialFilter = 0,
    this.initialCategory,
    this.initialBank,
  });

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  late int _filterIndex;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showSearch = false;
  late String _selectedBank;
  late String _selectedCategory;

  @override
  void initState() {
    super.initState();
    _filterIndex = widget.initialFilter;
    _selectedBank = widget.initialBank ?? 'All';
    _selectedCategory = widget.initialCategory ?? 'All';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _confirmDeleteExpense(Expense expense) {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.getCardColor(isDark),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Delete Expense?',
          style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.getTextPrimaryColor(isDark)),
        ),
        content: Text(
          'Are you sure you want to delete "${expense.name}" (${CurrencyFormatter.format(expense.amount)})?',
          style: TextStyle(color: AppTheme.getTextSecondaryColor(isDark)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel', style: TextStyle(color: AppTheme.getTextSecondaryColor(isDark))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRed, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final ok = await context.read<FinanceProvider>().deleteExpense(expense.id);
              if (mounted && ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Expense deleted successfully.')),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteIncome(Income income) {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.getCardColor(isDark),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Delete Income?',
          style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.getTextPrimaryColor(isDark)),
        ),
        content: Text(
          'Are you sure you want to delete "${income.source}" (${CurrencyFormatter.format(income.amount)})?',
          style: TextStyle(color: AppTheme.getTextSecondaryColor(isDark)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel', style: TextStyle(color: AppTheme.getTextSecondaryColor(isDark))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRed, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final ok = await context.read<FinanceProvider>().deleteIncome(income.id);
              if (mounted && ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Income deleted successfully.')),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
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

    // Filter incomes and expenses
    final allIncomes = finance.incomes;
    final allExpenses = finance.expenses;

    // Combine into unified list sorted by date descending
    final List<Map<String, dynamic>> combined = [];

    if (_filterIndex == 0 || _filterIndex == 1) {
      for (var inc in allIncomes) {
        combined.add({
          'type': 'income',
          'id': inc.id,
          'title': inc.source,
          'subtitle': inc.description ?? 'Income',
          'amount': inc.amount,
          'date': inc.date,
          'badge': 'Deposit',
          'raw': inc,
        });
      }
    }

    if (_filterIndex == 0 || _filterIndex == 2) {
      for (var exp in allExpenses) {
        combined.add({
          'type': 'expense',
          'id': exp.id,
          'title': exp.name,
          'subtitle': exp.category,
          'amount': exp.amount,
          'date': exp.date,
          'badge': exp.paymentMethod,
          'raw': exp,
        });
      }
    }

    // Available detected banks from current transactions
    final availableBanks = ['All', ...combined.map(_detectBank).toSet().where((b) => b != 'Other' && b != 'All'), if (combined.any((i) => _detectBank(i) == 'Other')) 'Other'];

    // Available categories from current transactions normalized to 11 official categories
    final txnCategories = combined
        .map((i) => AppCategories.normalize(i['subtitle'] as String?))
        .where((c) => c.isNotEmpty && c != 'All')
        .toSet();

    final availableCategories = [
      'All',
      ...AppCategories.expenseCategories.where((c) => txnCategories.contains(c)),
      ...txnCategories.where((c) => !AppCategories.expenseCategories.contains(c)),
    ];

    // Apply search, bank, and category filters
    final filtered = combined.where((item) {
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final title = (item['title'] as String).toLowerCase();
        final subtitle = (item['subtitle'] as String).toLowerCase();
        if (!title.contains(q) && !subtitle.contains(q)) return false;
      }
      if (_selectedBank != 'All') {
        if (_detectBank(item) != _selectedBank) return false;
      }
      if (_selectedCategory != 'All') {
        final sub = AppCategories.normalize(item['subtitle'] as String?);
        final sel = AppCategories.normalize(_selectedCategory);
        if (sub != sel) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));

    final totalFilteredAmount = filtered.fold<double>(0.0, (sum, item) => sum + (item['amount'] as double));

    return Scaffold(
      backgroundColor: bgCol,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: textPrimary),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
        title: Text(
          _selectedCategory != 'All' ? _selectedCategory : 'Transactions',
          style: TextStyle(
            color: textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(_showSearch ? Icons.close_rounded : Icons.search_rounded, color: textPrimary),
            onPressed: () {
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) {
                  _searchController.clear();
                  _searchQuery = '';
                }
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Box if opened
          if (_showSearch)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                style: TextStyle(color: textPrimary),
                decoration: InputDecoration(
                  hintText: 'Search by title or category...',
                  hintStyle: TextStyle(color: AppTheme.getTextMutedColor(isDark)),
                  prefixIcon: Icon(Icons.search_rounded, color: textSecondary, size: 20),
                  filled: true,
                  fillColor: cardBg,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: borderCol),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppTheme.gold, width: 1.5),
                  ),
                ),
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
              ),
            ),

          // Filter Segment Pills: "All", "Income", "Expense"
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                _buildFilterChip(0, 'All', isDark),
                const SizedBox(width: 8),
                _buildFilterChip(1, 'Income', isDark),
                const SizedBox(width: 8),
                _buildFilterChip(2, 'Expense', isDark),
              ],
            ),
          ),

          // Bank Filter Pills (if multiple banks detected)
          if (availableBanks.length > 2) ...[
            SizedBox(
              height: 32,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: availableBanks.length,
                separatorBuilder: (ctx, i) => const SizedBox(width: 6),
                itemBuilder: (ctx, idx) {
                  final b = availableBanks[idx];
                  final isSelected = _selectedBank == b;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedBank = b),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: isSelected ? AppTheme.gold : cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected ? AppTheme.gold : borderCol,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (b != 'All') ...[
                            Icon(
                              Icons.account_balance_rounded,
                              size: 12,
                              color: isSelected ? const Color(0xFF1E1B4B) : textSecondary,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            b == 'All' ? 'All Banks' : b,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                              color: isSelected ? const Color(0xFF1E1B4B) : textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
          ],

          // Category Filter Pills
          if (availableCategories.length > 2) ...[
            SizedBox(
              height: 32,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: availableCategories.length,
                separatorBuilder: (ctx, i) => const SizedBox(width: 6),
                itemBuilder: (ctx, idx) {
                  final cat = availableCategories[idx];
                  final isSelected = _selectedCategory == cat ||
                      (_selectedCategory.toLowerCase() == cat.toLowerCase());
                  final icon = _getCategoryIcon(cat);

                  return GestureDetector(
                    onTap: () => setState(() => _selectedCategory = cat),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: isSelected ? AppTheme.gold : cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected ? AppTheme.gold : borderCol,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (cat != 'All') ...[
                            Icon(
                              icon,
                              size: 13,
                              color: isSelected ? const Color(0xFF1E1B4B) : AppTheme.gold,
                            ),
                            const SizedBox(width: 5),
                          ],
                          Text(
                            cat == 'All' ? 'All Categories' : cat,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                              color: isSelected ? const Color(0xFF1E1B4B) : textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
          ],

          // Active Filter Summary Banner
          if (_selectedCategory != 'All' || _selectedBank != 'All') ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withValues(alpha: isDark ? 0.15 : 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.gold.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(
                      _selectedCategory != 'All' ? _getCategoryIcon(_selectedCategory) : Icons.filter_alt_rounded,
                      size: 16,
                      color: isDark ? AppTheme.goldLight : AppTheme.goldDark,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${_selectedCategory != 'All' ? _selectedCategory : 'All Categories'} • ${filtered.length} txns • Total: ${CurrencyFormatter.format(totalFilteredAmount)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark ? AppTheme.goldLight : AppTheme.goldDark,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() {
                        _selectedCategory = 'All';
                        _selectedBank = 'All';
                      }),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: AppTheme.gold.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.close_rounded, size: 14, color: isDark ? AppTheme.goldLight : AppTheme.goldDark),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Transactions List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => finance.refreshAll(),
              color: AppTheme.gold,
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppTheme.gold.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.receipt_long_rounded, size: 44, color: AppTheme.gold),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No transactions found',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textPrimary),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? 'No records match "$_searchQuery"'
                                  : 'Transactions will appear here as you log income and expenses.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, color: textSecondary),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: filtered.length,
                      itemBuilder: (ctx, i) {
                        final item = filtered[i];
                        final isInc = item['type'] == 'income';

                        return TransactionTile(
                          title: item['title'] as String,
                          subtitle: item['subtitle'] as String,
                          amount: item['amount'] as double,
                          date: item['date'] as DateTime,
                          isIncome: isInc,
                          badgeText: item['badge'] as String?,
                          isDark: isDark,
                          onTap: () {
                            if (isInc) {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => AddIncomeScreen(incomeToEdit: item['raw'] as Income)),
                              );
                            } else {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => AddExpenseScreen(expenseToEdit: item['raw'] as Expense)),
                              );
                            }
                          },
                          onEdit: () {
                            if (isInc) {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => AddIncomeScreen(incomeToEdit: item['raw'] as Income)),
                              );
                            } else {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => AddExpenseScreen(expenseToEdit: item['raw'] as Expense)),
                              );
                            }
                          },
                          onDelete: () {
                            if (isInc) {
                              _confirmDeleteIncome(item['raw'] as Income);
                            } else {
                              _confirmDeleteExpense(item['raw'] as Expense);
                            }
                          },
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(int index, String label, bool isDark) {
    final isSelected = _filterIndex == index;
    final cardBg = AppTheme.getCardColor(isDark);
    final borderCol = AppTheme.getBorderColor(isDark);
    final textPrimary = AppTheme.getTextPrimaryColor(isDark);

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _filterIndex = index),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? (index == 1
                    ? AppTheme.successGreen
                    : (index == 2 ? AppTheme.dangerRed : (isDark ? AppTheme.gold : AppTheme.goldDark)))
                : cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? Colors.transparent : borderCol,
              width: 1,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? Colors.white : textPrimary,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String cat) {
    if (cat == 'All') return Icons.grid_view_rounded;
    return AppCategories.getIcon(cat);
  }

  String _detectBank(Map<String, dynamic> item) {
    final raw = item['raw'];
    String notes = '';
    String pm = '';
    if (raw is Expense) {
      notes = raw.notes ?? '';
      pm = raw.paymentMethod;
    } else if (raw is Income) {
      notes = raw.notes ?? '';
      pm = raw.paymentMethod;
    }
    final text = '${item['title']} ${item['subtitle']} $pm $notes'.toUpperCase();
    if (text.contains('KKBK') || text.contains('KOTAK')) return 'Kotak';
    if (text.contains('SBIN') || text.contains('STATE BANK') || text.contains('SBI')) return 'SBI';
    if (text.contains('HDFC')) return 'HDFC';
    if (text.contains('ICIC')) return 'ICICI';
    if (text.contains('UTIB') || text.contains('AXIS')) return 'Axis';
    if (text.contains('FEDERAL')) return 'Federal';
    if (text.contains('BARB') || text.contains('BARODA') || text.contains('BOB')) return 'BOB';
    if (text.contains('UBIN') || text.contains('UNION')) return 'Union';
    if (text.contains('PNB') || text.contains('PUNJAB')) return 'PNB';
    if (text.contains('CANARA') || text.contains('CNRB')) return 'Canara';
    if (text.contains('YESB') || text.contains('YES BANK')) return 'Yes Bank';
    if (text.contains('AIRP') || text.contains('AIRTEL')) return 'Airtel';
    if (text.contains('PYTM') || text.contains('PAYTM')) return 'Paytm';
    return 'Other';
  }
}
