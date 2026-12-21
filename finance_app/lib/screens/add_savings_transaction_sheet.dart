import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/savings_goal.dart';
import '../models/savings_transaction.dart';
import '../providers/finance_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';

class AddSavingsTransactionSheet extends StatefulWidget {
  final bool initialIsWithdrawal;
  final SavingsGoal? linkedGoal;
  final SavingsTransaction? transactionToEdit;

  const AddSavingsTransactionSheet({
    super.key,
    this.initialIsWithdrawal = false,
    this.linkedGoal,
    this.transactionToEdit,
  });

  static Future<bool?> show(
    BuildContext context, {
    bool isWithdrawal = false,
    SavingsGoal? linkedGoal,
    SavingsTransaction? transactionToEdit,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddSavingsTransactionSheet(
        initialIsWithdrawal: isWithdrawal,
        linkedGoal: linkedGoal,
        transactionToEdit: transactionToEdit,
      ),
    );
  }

  @override
  State<AddSavingsTransactionSheet> createState() => _AddSavingsTransactionSheetState();
}

class _AddSavingsTransactionSheetState extends State<AddSavingsTransactionSheet> {
  final _formKey = GlobalKey<FormState>();
  late bool _isWithdrawal;
  late TextEditingController _amountController;
  late TextEditingController _descController;
  late TextEditingController _notesController;
  late DateTime _selectedDate;
  SavingsGoal? _selectedGoal;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final edit = widget.transactionToEdit;
    _isWithdrawal = edit != null ? edit.isWithdrawal : widget.initialIsWithdrawal;
    _amountController = TextEditingController(text: edit != null ? edit.amount.toStringAsFixed(0) : '');
    _descController = TextEditingController(text: edit?.description ?? '');
    _notesController = TextEditingController(text: edit?.notes ?? '');
    _selectedDate = edit?.date ?? DateTime.now();

    final goals = context.read<FinanceProvider>().savingsGoals;
    if (edit?.savingsGoalId != null) {
      final match = goals.where((g) => g.id == edit!.savingsGoalId).toList();
      _selectedGoal = match.isNotEmpty ? match.first : null;
    } else {
      _selectedGoal = widget.linkedGoal;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount greater than 0')),
      );
      return;
    }

    final finance = context.read<FinanceProvider>();
    final currentSavings = finance.savings.totalSavingsBalance;

    if (_isWithdrawal && widget.transactionToEdit == null && amount > currentSavings) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Cannot withdraw ${CurrencyFormatter.format(amount)}. Current total savings is ${CurrencyFormatter.format(currentSavings)}.'),
          backgroundColor: AppTheme.dangerRed,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final desc = _descController.text.trim().isNotEmpty
        ? _descController.text.trim()
        : (_isWithdrawal ? 'Savings Withdrawal' : 'Savings Deposit');

    bool success;
    if (widget.transactionToEdit != null) {
      final updated = widget.transactionToEdit!.copyWith(
        type: _isWithdrawal ? 'Withdrawal' : 'Deposit',
        amount: amount,
        date: _selectedDate,
        savingsGoalId: _selectedGoal?.id,
        accountOrGoalName: _selectedGoal?.title,
        description: desc,
        notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
      );
      success = await finance.updateSavingsTransaction(updated);
    } else {
      final newTx = SavingsTransaction(
        id: 0,
        type: _isWithdrawal ? 'Withdrawal' : 'Deposit',
        amount: amount,
        date: _selectedDate,
        savingsGoalId: _selectedGoal?.id,
        accountOrGoalName: _selectedGoal?.title,
        description: desc,
        notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
      );
      success = await finance.addSavingsTransaction(newTx);
    }

    if (mounted) {
      setState(() => _isSaving = false);
      if (success) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isWithdrawal
                ? 'Withdrew ${CurrencyFormatter.format(amount)} from savings.'
                : 'Deposited ${CurrencyFormatter.format(amount)} into savings.'),
            backgroundColor: _isWithdrawal ? AppTheme.goldDark : AppTheme.successGreen,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(finance.errorMessage ?? 'Failed to process savings transaction'),
            backgroundColor: AppTheme.dangerRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode(context);
    final goals = context.watch<FinanceProvider>().savingsGoals;
    final totalSavings = context.watch<FinanceProvider>().savings.totalSavingsBalance;

    final cardBg = AppTheme.getCardColor(isDark);
    final borderCol = AppTheme.getBorderColor(isDark);
    final textPrimary = AppTheme.getTextPrimaryColor(isDark);
    final textSecondary = AppTheme.getTextSecondaryColor(isDark);
    final inputBg = isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: borderCol),
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: borderCol,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.transactionToEdit != null
                          ? 'Edit Savings Transaction'
                          : (_isWithdrawal ? 'Withdraw from Savings' : 'Add to Savings (Deposit)'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: textSecondary),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Type Toggle (Deposit vs Withdrawal)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: inputBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderCol),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isWithdrawal = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              gradient: !_isWithdrawal ? AppTheme.goldGradient : null,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.arrow_upward_rounded,
                                  size: 16,
                                  color: !_isWithdrawal ? Colors.white : textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Deposit (Add)',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: !_isWithdrawal ? Colors.white : textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isWithdrawal = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: _isWithdrawal ? AppTheme.dangerRed : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.arrow_downward_rounded,
                                  size: 16,
                                  color: _isWithdrawal ? Colors.white : textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Withdraw',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: _isWithdrawal ? Colors.white : textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Available Savings Info Banner
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.gold.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.gold.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Savings Available:',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textPrimary),
                      ),
                      Text(
                        CurrencyFormatter.format(totalSavings),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.goldDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Amount Field
                Text('Amount (₹)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textSecondary)),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: textPrimary, fontWeight: FontWeight.w800, fontSize: 18),
                  decoration: InputDecoration(
                    hintText: '10000',
                    prefixText: '₹ ',
                    prefixStyle: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.goldDark, fontSize: 18),
                    filled: true,
                    fillColor: inputBg,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderCol)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderCol)),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Enter an amount';
                    final n = double.tryParse(v.trim());
                    if (n == null || n <= 0) return 'Enter a valid amount';
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                // Savings Goal (Optional)
                if (goals.isNotEmpty) ...[
                  Text('Assign to Savings Goal (Optional)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textSecondary)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: inputBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: borderCol),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<SavingsGoal?>(
                        value: _selectedGoal,
                        isExpanded: true,
                        dropdownColor: cardBg,
                        icon: Icon(Icons.keyboard_arrow_down_rounded, color: textSecondary),
                        items: [
                          DropdownMenuItem<SavingsGoal?>(
                            value: null,
                            child: Text('General Savings (No Goal)', style: TextStyle(color: textPrimary, fontSize: 14)),
                          ),
                          ...goals.map((g) => DropdownMenuItem<SavingsGoal?>(
                                value: g,
                                child: Text('${g.title} (${CurrencyFormatter.format(g.currentAmount)} / ${CurrencyFormatter.format(g.targetAmount)})',
                                    style: TextStyle(color: textPrimary, fontSize: 14)),
                              )),
                        ],
                        onChanged: (val) => setState(() => _selectedGoal = val),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Description Field
                Text('Description', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textSecondary)),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _descController,
                  style: TextStyle(color: textPrimary),
                  decoration: InputDecoration(
                    hintText: _isWithdrawal ? 'e.g. Medical emergency, Semester fee' : 'e.g. Emergency Fund, Mutual Fund SIP',
                    filled: true,
                    fillColor: inputBg,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderCol)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderCol)),
                  ),
                ),
                const SizedBox(height: 14),

                // Date Picker
                Text('Date', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textSecondary)),
                const SizedBox(height: 6),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: inputBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: borderCol),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(CurrencyFormatter.formatDate(_selectedDate), style: TextStyle(color: textPrimary, fontWeight: FontWeight.w700)),
                        const Icon(Icons.calendar_today_rounded, size: 18, color: AppTheme.gold),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Notes Field
                Text('Notes (Optional)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textSecondary)),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _notesController,
                  style: TextStyle(color: textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Add additional details or reference...',
                    filled: true,
                    fillColor: inputBg,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderCol)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderCol)),
                  ),
                ),
                const SizedBox(height: 20),

                // Save Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _handleSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isWithdrawal ? AppTheme.goldDark : AppTheme.gold,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                          )
                        : Text(
                            widget.transactionToEdit != null
                                ? 'Update Transaction'
                                : (_isWithdrawal ? 'Confirm Withdrawal' : 'Confirm Deposit'),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
