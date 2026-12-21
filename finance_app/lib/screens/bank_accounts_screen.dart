import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/bank_account.dart';
import '../providers/statement_import_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';

class BankAccountsScreen extends StatefulWidget {
  const BankAccountsScreen({super.key});

  @override
  State<BankAccountsScreen> createState() => _BankAccountsScreenState();
}

class _BankAccountsScreenState extends State<BankAccountsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StatementImportProvider>().loadInitialData();
    });
  }

  void _showAddAccountDialog(BuildContext context) {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    final bankCtrl = TextEditingController();
    final accNumCtrl = TextEditingController();
    final ifscCtrl = TextEditingController();
    final balanceCtrl = TextEditingController(text: '0.00');
    String accountType = 'Savings';
    bool isDefault = false;

    final popularBanks = [
      'HDFC Bank',
      'State Bank of India',
      'ICICI Bank',
      'Axis Bank',
      'Kotak Mahindra Bank',
      'Punjab National Bank',
      'Bank of Baroda',
      'Canara Bank',
      'IndusInd Bank',
      'IDFC FIRST Bank',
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
                          'Add Bank Account',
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
                    const SizedBox(height: 16),
                    Text(
                      'Bank Name',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.getTextSecondaryColor(isDark),
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: popularBanks.contains(bankCtrl.text) ? bankCtrl.text : null,
                      hint: Text('Select or type bank name', style: TextStyle(color: AppTheme.getTextMutedColor(isDark))),
                      dropdownColor: AppTheme.getCardColor(isDark),
                      items: popularBanks.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => bankCtrl.text = val);
                        }
                      },
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                        prefixIcon: const Icon(Icons.account_balance_rounded, color: AppTheme.gold),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Account Number / Identifier',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.getTextSecondaryColor(isDark),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: accNumCtrl,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: AppTheme.getTextPrimaryColor(isDark)),
                      decoration: InputDecoration(
                        hintText: 'e.g. 501004567890 or last 4 digits',
                        filled: true,
                        fillColor: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                        prefixIcon: const Icon(Icons.pin_outlined, color: AppTheme.gold),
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
                                'Account Type',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.getTextSecondaryColor(isDark),
                                ),
                              ),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                value: accountType,
                                dropdownColor: AppTheme.getCardColor(isDark),
                                items: const [
                                  DropdownMenuItem(value: 'Savings', child: Text('Savings')),
                                  DropdownMenuItem(value: 'Current', child: Text('Current')),
                                  DropdownMenuItem(value: 'Salary', child: Text('Salary')),
                                  DropdownMenuItem(value: 'Credit Card', child: Text('Credit Card')),
                                ],
                                onChanged: (val) {
                                  if (val != null) setModalState(() => accountType = val);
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
                                'Initial Balance (₹)',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.getTextSecondaryColor(isDark),
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: balanceCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                style: TextStyle(color: AppTheme.getTextPrimaryColor(isDark)),
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                                  prefixIcon: const Icon(Icons.currency_rupee_rounded, color: AppTheme.gold),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'IFSC Code (Optional)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.getTextSecondaryColor(isDark),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: ifscCtrl,
                      textCapitalization: TextCapitalization.characters,
                      style: TextStyle(color: AppTheme.getTextPrimaryColor(isDark)),
                      decoration: InputDecoration(
                        hintText: 'e.g. HDFC0001234',
                        filled: true,
                        fillColor: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.getBorderColor(isDark))),
                        prefixIcon: const Icon(Icons.tag_rounded, color: AppTheme.gold),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Set as Default Bank Account',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.getTextPrimaryColor(isDark),
                        ),
                      ),
                      activeColor: AppTheme.gold,
                      value: isDefault,
                      onChanged: (val) => setModalState(() => isDefault = val),
                    ),
                    const SizedBox(height: 16),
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
                          final bName = bankCtrl.text.trim();
                          final aNum = accNumCtrl.text.trim();
                          if (bName.isEmpty || aNum.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter Bank Name and Account Number.')),
                            );
                            return;
                          }

                          final balance = double.tryParse(balanceCtrl.text) ?? 0.0;
                          final scaffoldMessenger = ScaffoldMessenger.of(context);
                          final importProvider = context.read<StatementImportProvider>();
                          Navigator.of(modalCtx).pop();

                          final success = await importProvider.addBankAccount({
                            'bankName': bName,
                            'accountNumber': aNum,
                            'accountType': accountType,
                            'ifscCode': ifscCtrl.text.trim().isEmpty ? null : ifscCtrl.text.trim().toUpperCase(),
                            'currentBalance': balance,
                            'isDefault': isDefault,
                          });

                          scaffoldMessenger.showSnackBar(
                            SnackBar(
                              content: Text(success ? 'Bank account added successfully!' : 'Failed to add bank account.'),
                              backgroundColor: success ? AppTheme.successGreen : AppTheme.dangerRed,
                            ),
                          );
                        },
                        child: const Text('Add Account', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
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

  void _confirmDeleteAccount(BuildContext context, BankAccount account) {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final importProvider = context.read<StatementImportProvider>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.getCardColor(isDark),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Delete Account',
          style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.getTextPrimaryColor(isDark)),
        ),
        content: Text(
          'Are you sure you want to remove ${account.bankName} (${account.maskedAccountNumber ?? account.accountNickname})?',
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
              final ok = await importProvider.removeBankAccount(account.id);
              scaffoldMessenger.showSnackBar(
                SnackBar(
                  content: Text(ok ? 'Account removed.' : 'Failed to remove account.'),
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
    final accounts = provider.bankAccounts;
    final totalBalance = accounts.fold(0.0, (sum, a) => sum + a.currentBalance);

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(isDark),
      appBar: AppBar(
        title: const Text('Bank Accounts'),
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
                    // Overview Total Balance Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: AppTheme.goldGradient,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: AppTheme.goldButtonShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total Bank Balance',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF451A03),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${accounts.length} ${accounts.length == 1 ? 'Account' : 'Accounts'}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF1E1B4B),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            CurrencyFormatter.format(totalBalance),
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1E1B4B),
                              letterSpacing: -0.6,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Balances automatically update when bank statements are imported',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF78350F),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Linked Accounts',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.getTextPrimaryColor(isDark),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _showAddAccountDialog(context),
                          icon: const Icon(Icons.add_rounded, size: 18, color: AppTheme.gold),
                          label: const Text('Add Account', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (accounts.isEmpty)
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
                            Icon(Icons.account_balance_outlined, size: 48, color: AppTheme.getTextMutedColor(isDark)),
                            const SizedBox(height: 12),
                            Text(
                              'No Bank Accounts Added',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.getTextPrimaryColor(isDark)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Add your bank accounts to link imported statements and track cash flow.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: AppTheme.getTextSecondaryColor(isDark)),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.gold,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () => _showAddAccountDialog(context),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Add Bank Account', style: TextStyle(fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: accounts.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (ctx, i) {
                          final acc = accounts[i];
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppTheme.getCardColor(isDark),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: acc.isDefault
                                    ? AppTheme.gold.withValues(alpha: 0.6)
                                    : AppTheme.getBorderColor(isDark),
                                width: acc.isDefault ? 1.5 : 1.0,
                              ),
                              boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadowLight,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: AppTheme.gold.withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.account_balance_rounded, color: AppTheme.gold, size: 24),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              acc.bankName,
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                                color: AppTheme.getTextPrimaryColor(isDark),
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (acc.isDefault) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppTheme.gold.withValues(alpha: 0.2),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: const Text(
                                                'Default',
                                                style: TextStyle(
                                                  color: AppTheme.gold,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Text(
                                            acc.maskedAccountNumber ?? acc.accountNickname,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.getTextSecondaryColor(isDark),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              acc.accountType,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: AppTheme.getTextSecondaryColor(isDark),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      CurrencyFormatter.format(acc.currentBalance),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.getTextPrimaryColor(isDark),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppTheme.dangerRed),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () => _confirmDeleteAccount(context, acc),
                                    ),
                                  ],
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
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.gold,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 4,
            ),
            onPressed: () => _showAddAccountDialog(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Another Bank Account', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          ),
        ),
      ),
    );
  }
}
