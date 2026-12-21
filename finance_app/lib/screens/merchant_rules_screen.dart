import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user_merchant_rule.dart';
import '../providers/statement_import_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/categories.dart';
import '../utils/theme.dart';

class MerchantRulesScreen extends StatefulWidget {
  const MerchantRulesScreen({super.key});

  @override
  State<MerchantRulesScreen> createState() => _MerchantRulesScreenState();
}

class _MerchantRulesScreenState extends State<MerchantRulesScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StatementImportProvider>().loadInitialData();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showAddRuleDialog(BuildContext context) {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    final patternCtrl = TextEditingController();
    String category = AppCategories.foodAndRestaurants;
    String type = 'Expense';

    final categories = AppCategories.expenseCategories;

    final types = [
      'Expense',
      'Income',
      ...AppCategories.specialTransactionTypes,
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(modalCtx).viewInsets.bottom,
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              decoration: BoxDecoration(
                color: AppTheme.getCardColor(isDark),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border.all(color: AppTheme.getBorderColor(isDark)),
              ),
              child: SingleChildScrollView(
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Add Categorization Rule',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.getTextPrimaryColor(isDark),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.of(modalCtx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Merchant Keyword / Pattern',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.getTextSecondaryColor(isDark),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: patternCtrl,
                      textCapitalization: TextCapitalization.characters,
                      style: TextStyle(color: AppTheme.getTextPrimaryColor(isDark)),
                      decoration: InputDecoration(
                        hintText: 'e.g. STARBUCKS, NETFLIX, SALARY',
                        filled: true,
                        fillColor: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                        prefixIcon: const Icon(Icons.storefront_rounded, color: AppTheme.gold),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Category',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.getTextSecondaryColor(isDark),
                                ),
                              ),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                value: category,
                                dropdownColor: AppTheme.getCardColor(isDark),
                                items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis))).toList(),
                                onChanged: (val) {
                                  if (val != null) setModalState(() => category = val);
                                },
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Transaction Type',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.getTextSecondaryColor(isDark),
                                ),
                              ),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                value: type,
                                dropdownColor: AppTheme.getCardColor(isDark),
                                items: types.map((t) => DropdownMenuItem(value: t, child: Text(t, overflow: TextOverflow.ellipsis))).toList(),
                                onChanged: (val) {
                                  if (val != null) setModalState(() => type = val);
                                },
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.gold,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () async {
                          final pattern = patternCtrl.text.trim().toUpperCase();
                          if (pattern.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter a merchant keyword pattern.')),
                            );
                            return;
                          }

                          final scaffoldMessenger = ScaffoldMessenger.of(context);
                          final importProvider = context.read<StatementImportProvider>();
                          Navigator.of(modalCtx).pop();
                          final success = await importProvider.addMerchantRule({
                            'merchantPattern': pattern,
                            'matchType': 'Contains',
                            'assignedCategory': category,
                            'assignedType': type,
                          });

                          scaffoldMessenger.showSnackBar(
                            SnackBar(
                              content: Text(success ? 'Rule created successfully!' : 'Failed to create rule.'),
                              backgroundColor: success ? AppTheme.successGreen : AppTheme.dangerRed,
                            ),
                          );
                        },
                        child: const Text('Save Rule', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _confirmDeleteRule(BuildContext context, UserMerchantRule rule) {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final importProvider = context.read<StatementImportProvider>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.getCardColor(isDark),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Delete Rule',
          style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.getTextPrimaryColor(isDark)),
        ),
        content: Text(
          'Are you sure you want to remove the rule for "${rule.merchantPattern}"?',
          style: TextStyle(color: AppTheme.getTextSecondaryColor(isDark)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel', style: TextStyle(color: AppTheme.getTextSecondaryColor(isDark))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final ok = await importProvider.removeMerchantRule(rule.id);
              scaffoldMessenger.showSnackBar(
                SnackBar(
                  content: Text(ok ? 'Rule removed.' : 'Failed to remove rule.'),
                  backgroundColor: ok ? AppTheme.successGreen : AppTheme.dangerRed,
                ),
              );
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode(context);
    final provider = context.watch<StatementImportProvider>();
    final allRules = provider.userRules;

    final filteredRules = allRules.where((r) {
      if (_searchQuery.isEmpty) return true;
      return r.merchantPattern.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          r.assignedCategory.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          r.assignedType.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(isDark),
      appBar: AppBar(
        title: const Text('Categorization Rules'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.gold))
          : RefreshIndicator(
              color: AppTheme.gold,
              onRefresh: () => provider.loadInitialData(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Engine Info Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.getCardColor(isDark),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppTheme.getBorderColor(isDark)),
                        boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.gold.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.psychology_rounded, color: AppTheme.gold, size: 28),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Level 0 User Priority Rules',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.getTextPrimaryColor(isDark),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Rules created here or saved during statement reviews always take precedence over built-in classifier defaults.',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.getTextSecondaryColor(isDark),
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Search field
                    TextField(
                      controller: _searchCtrl,
                      style: TextStyle(color: AppTheme.getTextPrimaryColor(isDark)),
                      onChanged: (val) => setState(() => _searchQuery = val.trim()),
                      decoration: InputDecoration(
                        hintText: 'Search rules by pattern or category...',
                        prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.gold),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: AppTheme.getCardColor(isDark),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                      ),
                    ),
                    const SizedBox(height: 16),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Active Rules (${filteredRules.length})',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.getTextPrimaryColor(isDark),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _showAddRuleDialog(context),
                          icon: const Icon(Icons.add_rounded, size: 18, color: AppTheme.gold),
                          label: const Text('Add Rule', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (filteredRules.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: AppTheme.getCardColor(isDark),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppTheme.getBorderColor(isDark)),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.rule_rounded, size: 48, color: AppTheme.getTextMutedColor(isDark)),
                            const SizedBox(height: 12),
                            Text(
                              _searchQuery.isEmpty ? 'No Custom Rules Yet' : 'No matching rules',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.getTextPrimaryColor(isDark)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _searchQuery.isEmpty
                                  ? 'Whenever you edit a transaction and check "Remember this rule", it will appear here.'
                                  : 'Try adjusting your search query.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: AppTheme.getTextSecondaryColor(isDark)),
                            ),
                          ],
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredRules.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (ctx, i) {
                          final rule = filteredRules[i];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.getCardColor(isDark),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppTheme.getBorderColor(isDark)),
                              boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppTheme.gold.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.auto_awesome_rounded, color: AppTheme.gold, size: 20),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        rule.merchantPattern,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.getTextPrimaryColor(isDark),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              rule.assignedCategory,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.getTextPrimaryColor(isDark),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: (rule.assignedType == 'Income'
                                                      ? AppTheme.successGreen
                                                      : (rule.assignedType == 'Internal Transfer'
                                                          ? AppTheme.infoBlue
                                                          : AppTheme.dangerRed))
                                                  .withValues(alpha: 0.15),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              rule.assignedType,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                color: rule.assignedType == 'Income'
                                                    ? AppTheme.successGreen
                                                    : (rule.assignedType == 'Internal Transfer'
                                                        ? AppTheme.infoBlue
                                                        : AppTheme.dangerRed),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppTheme.gold.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    rule.matchType,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.gold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.dangerRed, size: 20),
                                  onPressed: () => _confirmDeleteRule(context, rule),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.gold,
        foregroundColor: Colors.white,
        onPressed: () => _showAddRuleDialog(context),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}
