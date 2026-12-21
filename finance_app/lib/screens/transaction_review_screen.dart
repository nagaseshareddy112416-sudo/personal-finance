import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/imported_transaction.dart';
import '../providers/finance_provider.dart';
import '../providers/statement_import_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/categories.dart';
import '../utils/theme.dart';

class TransactionReviewScreen extends StatefulWidget {
  final int batchId;

  const TransactionReviewScreen({super.key, required this.batchId});

  @override
  State<TransactionReviewScreen> createState() => _TransactionReviewScreenState();
}

class _TransactionReviewScreenState extends State<TransactionReviewScreen> {
  final currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

  final List<String> _categories = AppCategories.expenseCategories;

  final List<String> _transactionTypes = [
    'Expense',
    'Income',
    ...AppCategories.specialTransactionTypes,
    'Unknown'
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<StatementImportProvider>();
      if (provider.currentBatch?.batchId != widget.batchId) {
        provider.loadBatch(widget.batchId);
      }
    });
  }

  void _showEditDialog(ImportedTransaction txn) {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    final provider = context.read<StatementImportProvider>();

    final merchantCtrl = TextEditingController(text: txn.cleanMerchantName);
    final amountCtrl = TextEditingController(text: txn.amount.toStringAsFixed(2));
    String selectedCategory = AppCategories.normalize(txn.suggestedCategory);
    final subs = AppCategories.getSubcategories(selectedCategory);
    String selectedSubCategory = txn.subCategory != null && subs.contains(txn.subCategory)
        ? txn.subCategory!
        : (subs.isNotEmpty ? subs.first : 'Miscellaneous');
    String selectedType = _transactionTypes.contains(txn.suggestedType) ? txn.suggestedType : 'Expense';
    bool rememberForFuture = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final cardColor = AppTheme.getCardColor(isDark);
          final textPrimary = AppTheme.getTextPrimaryColor(isDark);
          final textSecondary = AppTheme.getTextSecondaryColor(isDark);
          final borderColor = AppTheme.getBorderColor(isDark);

          return AlertDialog(
            backgroundColor: cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: borderColor),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.gold.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.edit_note_rounded, color: AppTheme.gold, size: 22),
                ),
                const SizedBox(width: 10),
                Text(
                  'Edit Transaction',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textPrimary),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Merchant Name
                  Text('Merchant / Title', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textSecondary)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: merchantCtrl,
                    style: TextStyle(color: textPrimary, fontSize: 14),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: borderColor)),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Category Dropdown
                  Text('Category', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textSecondary)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: borderColor),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedCategory,
                        isExpanded: true,
                        dropdownColor: cardColor,
                        style: TextStyle(color: textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                        items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() {
                              selectedCategory = val;
                              final newSubs = AppCategories.getSubcategories(val);
                              selectedSubCategory = newSubs.first;
                            });
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Subcategory Dropdown
                  Text('Subcategory', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textSecondary)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: borderColor),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedSubCategory,
                        isExpanded: true,
                        dropdownColor: cardColor,
                        style: TextStyle(color: textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                        items: AppCategories.getSubcategories(selectedCategory).map((sub) => DropdownMenuItem(value: sub, child: Text(sub))).toList(),
                        onChanged: (val) {
                          if (val != null) setDialogState(() => selectedSubCategory = val);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Transaction Type Dropdown
                  Text('Transaction Type', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textSecondary)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: borderColor),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedType,
                        isExpanded: true,
                        dropdownColor: cardColor,
                        style: TextStyle(color: textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                        items: _transactionTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                        onChanged: (val) {
                          if (val != null) setDialogState(() => selectedType = val);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Amount
                  Text('Amount (₹)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textSecondary)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: TextStyle(color: textPrimary, fontSize: 14, fontWeight: FontWeight.w700),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: borderColor)),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Learn rule checkbox
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.gold.withValues(alpha: 0.25)),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          height: 24,
                          width: 24,
                          child: Checkbox(
                            value: rememberForFuture,
                            activeColor: AppTheme.gold,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                            onChanged: (val) => setDialogState(() => rememberForFuture = val ?? false),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Remember this category for future transactions from "${merchantCtrl.text.trim()}"',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppTheme.goldLight : AppTheme.goldDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text('Cancel', style: TextStyle(color: textSecondary)),
              ),
              ElevatedButton(
                onPressed: () {
                  final parsedAmt = double.tryParse(amountCtrl.text.trim()) ?? txn.amount;
                  provider.updateTransaction(
                    id: txn.id,
                    merchant: merchantCtrl.text.trim(),
                    category: selectedCategory,
                    subCategory: selectedSubCategory,
                    type: selectedType,
                    amount: parsedAmt,
                    rememberForFuture: rememberForFuture,
                  );
                  Navigator.of(ctx).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.gold,
                  foregroundColor: AppTheme.primaryNavyDark,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showBulkCategorySheet() {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    final provider = context.read<StatementImportProvider>();
    String selectedCategory = _categories.first;
    String selectedType = 'Expense';

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.getCardColor(isDark),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          final textPrimary = AppTheme.getTextPrimaryColor(isDark);
          final textSecondary = AppTheme.getTextSecondaryColor(isDark);
          final borderColor = AppTheme.getBorderColor(isDark);

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Bulk Assign Category',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Assign category to ${provider.selectedCount} selected transactions',
                  style: TextStyle(fontSize: 12, color: textSecondary),
                ),
                const SizedBox(height: 18),

                // Category Dropdown
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderColor),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedCategory,
                      isExpanded: true,
                      dropdownColor: AppTheme.getCardColor(isDark),
                      style: TextStyle(color: textPrimary, fontSize: 14, fontWeight: FontWeight.w700),
                      items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                      onChanged: (val) {
                        if (val != null) setSheetState(() => selectedCategory = val);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                ElevatedButton(
                  onPressed: () {
                    provider.bulkAssignCategory(selectedCategory, selectedType);
                    Navigator.of(ctx).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.gold,
                    foregroundColor: AppTheme.primaryNavyDark,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Apply to Selected', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _handleConfirmImport() async {
    final provider = context.read<StatementImportProvider>();
    final finance = context.read<FinanceProvider>();

    if (provider.selectedCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least 1 transaction to import.'),
          backgroundColor: AppTheme.dangerRed,
        ),
      );
      return;
    }

    final result = await provider.confirmImport();

    if (!mounted) return;

    if (result != null && result['success'] == true) {
      // Refresh the entire financial dashboard & ledger
      await finance.refreshAll();
      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.getCardColor(context.read<ThemeProvider>().isDarkMode(context)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(color: AppTheme.successGreen, shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              const Text('Import Complete!', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                result['message'] as String? ?? 'Transactions successfully imported into your MoneyWise ledger.',
                style: const TextStyle(fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 16),
              _buildSummaryRow('Confirmed Expenses', '${result['confirmedExpenses']}'),
              _buildSummaryRow('Confirmed Incomes', '${result['confirmedIncomes']}'),
              _buildSummaryRow('Total Income Added', currencyFormat.format((result['totalIncomeAdded'] as num?)?.toDouble() ?? 0)),
              _buildSummaryRow('Total Expense Added', currencyFormat.format((result['totalExpenseAdded'] as num?)?.toDouble() ?? 0)),
              if ((result['rulesSaved'] as int? ?? 0) > 0)
                _buildSummaryRow('Learned Rules Saved', '${result['rulesSaved']} new rules'),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop(); // Close dialog
                Navigator.of(context).pop(); // Exit review screen back to Hub
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.gold,
                foregroundColor: AppTheme.primaryNavyDark,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('View Dashboard', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Failed to confirm import.'),
          backgroundColor: AppTheme.dangerRed,
        ),
      );
    }
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode(context);
    final provider = context.watch<StatementImportProvider>();

    final bgColor = AppTheme.getBackgroundColor(isDark);
    final cardColor = AppTheme.getCardColor(isDark);
    final textPrimary = AppTheme.getTextPrimaryColor(isDark);
    final textSecondary = AppTheme.getTextSecondaryColor(isDark);
    final borderColor = AppTheme.getBorderColor(isDark);

    final txns = provider.filteredTransactions;
    final allSelected = txns.isNotEmpty && txns.every((t) => t.isSelected);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(provider.currentBatch?.fileName ?? 'Review Transactions'),
        backgroundColor: isDark ? AppTheme.surfaceNavy : AppTheme.primaryNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          TextButton.icon(
            onPressed: txns.isEmpty ? null : () => _showBulkCategorySheet(),
            icon: const Icon(Icons.checklist_rounded, size: 18, color: AppTheme.gold),
            label: const Text('Bulk Assign', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w700, fontSize: 13)),
          ),
        ],
      ),
      body: Column(
        children: [
          // 1. Filter Chips Row
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            color: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  _buildFilterChip('All', provider),
                  _buildFilterChip('Income', provider, label: 'Income / Credits'),
                  _buildFilterChip('Expenses', provider, label: 'Expenses / Debits'),
                  _buildFilterChip('Money Received', provider),
                  _buildFilterChip('Personal Transfers', provider),
                  _buildFilterChip('Transfers', provider, label: 'Internal Transfers'),
                  _buildFilterChip('Refunds', provider),
                  _buildFilterChip('NeedsReview', provider, label: 'Needs Review'),
                  _buildFilterChip('Duplicates', provider),
                ],
              ),
            ),
          ),

          // 2. Select All / Selection Summary Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: cardColor,
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    SizedBox(
                      height: 24,
                      width: 24,
                      child: Checkbox(
                        value: allSelected,
                        activeColor: AppTheme.gold,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                        onChanged: (val) => provider.toggleSelectAll(val ?? false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Select All (${txns.length})',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textPrimary),
                    ),
                  ],
                ),
                Text(
                  '${provider.selectedCount} selected',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: isDark ? AppTheme.goldLight : AppTheme.goldDark),
                ),
              ],
            ),
          ),

          // 3. Extracted Transactions List
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.gold))
                : txns.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.filter_alt_off_rounded, size: 40, color: textSecondary.withValues(alpha: 0.5)),
                            const SizedBox(height: 10),
                            Text('No transactions under "${provider.activeFilter}".', style: TextStyle(color: textSecondary)),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 110),
                        itemCount: txns.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (ctx, i) {
                          final txn = txns[i];
                          final isCredit = txn.isIncome;
                          final dateStr = DateFormat('dd MMM yyyy').format(txn.transactionDate);

                          return Material(
                            color: cardColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: txn.isDuplicate
                                    ? AppTheme.orangeAccent.withValues(alpha: 0.5)
                                    : (txn.isSelected ? borderColor : borderColor.withValues(alpha: 0.4)),
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => _showEditDialog(txn),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                child: Row(
                                  children: [
                                    // Checkbox for import selection
                                    SizedBox(
                                      width: 28,
                                      height: 28,
                                      child: Checkbox(
                                        value: txn.isSelected,
                                        activeColor: AppTheme.gold,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                                        onChanged: (_) => provider.toggleTransactionSelect(txn.id),
                                      ),
                                    ),
                                    const SizedBox(width: 8),

                                    // Transaction details
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  txn.cleanMerchantName.isNotEmpty
                                                      ? txn.cleanMerchantName
                                                      : txn.rawDescription,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w700,
                                                    color: textPrimary,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                '${isCredit ? '+' : '-'}${currencyFormat.format(txn.amount)}',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w800,
                                                  color: isCredit
                                                      ? AppTheme.successGreen
                                                      : (txn.suggestedType == 'Internal Transfer'
                                                          ? AppTheme.infoBlue
                                                          : AppTheme.dangerRed),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),

                                          // Narration / Date / Ref
                                          Text(
                                            '$dateStr • ${txn.rawDescription}',
                                            style: TextStyle(fontSize: 11, color: textSecondary),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 6),

                                          // Category & Confidence Badges
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            children: [
                                              // Category Pill
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                                                  borderRadius: BorderRadius.circular(6),
                                                  border: Border.all(color: borderColor),
                                                ),
                                                child: Text(
                                                  txn.suggestedCategory,
                                                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: textPrimary),
                                                ),
                                              ),

                                              // Type Pill
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: (txn.suggestedType == 'Income'
                                                          ? AppTheme.successGreen
                                                          : AppTheme.gold)
                                                      .withValues(alpha: 0.12),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  txn.suggestedType,
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: txn.suggestedType == 'Income' ? AppTheme.successGreen : (isDark ? AppTheme.goldLight : AppTheme.goldDark),
                                                  ),
                                                ),
                                              ),

                                              // Confidence or Duplicate Tag
                                              if (txn.isDuplicate)
                                                _buildStatusBadge('Duplicate', AppTheme.orangeAccent)
                                              else if (txn.reviewStatus == 'HighConfidence')
                                                _buildStatusBadge('High Conf.', AppTheme.successGreen)
                                              else if (txn.reviewStatus == 'NeedsReview')
                                                _buildStatusBadge('Needs Review', AppTheme.gold)
                                              else
                                                _buildStatusBadge('Unknown', AppTheme.dangerRed),
                                            ],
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
        ],
      ),

      // 4. Bottom Sticky Summary & Action Bar
      bottomSheet: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Selected to Import', style: TextStyle(fontSize: 11, color: textSecondary)),
                    Text(
                      '${provider.selectedCount} Transactions',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textPrimary),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Income', style: TextStyle(fontSize: 10, color: textSecondary)),
                        Text(
                          '+${currencyFormat.format(provider.selectedIncomeTotal)}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.successGreen),
                        ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Expense', style: TextStyle(fontSize: 10, color: textSecondary)),
                        Text(
                          '-${currencyFormat.format(provider.selectedExpenseTotal)}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.dangerRed),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Confirm Import Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: provider.isLoading ? null : _handleConfirmImport,
                icon: provider.isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: AppTheme.primaryNavyDark, strokeWidth: 2.5),
                      )
                    : const Icon(Icons.check_circle_rounded, color: AppTheme.primaryNavyDark),
                label: Text(
                  provider.isLoading ? 'Importing Transactions...' : 'Confirm and Import Transactions',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.primaryNavyDark,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.gold,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String filterKey, StatementImportProvider provider, {String? label}) {
    final isSelected = provider.activeFilter == filterKey;
    final isDark = context.read<ThemeProvider>().isDarkMode(context);

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: isSelected,
        label: Text(label ?? filterKey),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
          color: isSelected
              ? AppTheme.primaryNavyDark
              : (isDark ? Colors.white : AppTheme.primaryNavy),
        ),
        selectedColor: AppTheme.gold,
        backgroundColor: isDark ? AppTheme.surfaceNavy : AppTheme.cardLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: isSelected ? AppTheme.gold : AppTheme.getBorderColor(isDark)),
        ),
        onSelected: (_) => provider.setActiveFilter(filterKey),
      ),
    );
  }

  Widget _buildStatusBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}
