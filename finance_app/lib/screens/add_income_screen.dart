import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/income.dart';
import '../providers/finance_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';

class AddIncomeScreen extends StatefulWidget {
  final Income? existingIncome;
  final Income? incomeToEdit;

  const AddIncomeScreen({
    super.key,
    this.existingIncome,
    this.incomeToEdit,
  });

  @override
  State<AddIncomeScreen> createState() => _AddIncomeScreenState();
}

class _AddIncomeScreenState extends State<AddIncomeScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _sourceController;
  late TextEditingController _amountController;
  late TextEditingController _descController;
  late DateTime _selectedDate;
  late String _selectedPaymentMethod;
  bool _isSaving = false;

  final List<String> _suggestedSources = [
    'Salary',
    'Pocket Money',
    'Allowance',
    'Freelance',
    'Scholarship',
    'Investments',
    'Bonus',
    'Other'
  ];

  final List<String> _paymentMethods = [
    'Bank Transfer',
    'UPI',
    'Cash',
    'Cheque',
    'Other'
  ];

  Income? get _income => widget.existingIncome ?? widget.incomeToEdit;

  @override
  void initState() {
    super.initState();
    final item = _income;
    _sourceController = TextEditingController(text: item?.source ?? 'Salary');
    _amountController = TextEditingController(
      text: item != null ? item.amount.toStringAsFixed(item.amount % 1 == 0 ? 0 : 2) : '',
    );
    _descController = TextEditingController(text: item?.description ?? '');
    _selectedDate = item?.date ?? DateTime.now();
    _selectedPaymentMethod = _paymentMethods.first;
  }

  @override
  void dispose() {
    _sourceController.dispose();
    _amountController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.goldDark,
              onPrimary: Colors.white,
              onSurface: AppTheme.primaryNavy,
            ),
          ),
          child: child!,
        );
      },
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

    setState(() => _isSaving = true);
    final finance = context.read<FinanceProvider>();

    bool success;
    if (_income != null) {
      final updated = _income!.copyWith(
        source: _sourceController.text.trim(),
        amount: amount,
        date: _selectedDate,
        description: _descController.text.trim().isNotEmpty ? _descController.text.trim() : null,
      );
      success = await finance.updateIncome(updated);
    } else {
      final newIncome = Income(
        id: 0,
        userId: 0,
        source: _sourceController.text.trim(),
        amount: amount,
        date: _selectedDate,
        description: _descController.text.trim().isNotEmpty ? _descController.text.trim() : null,
      );
      success = await finance.addIncome(newIncome);
    }

    if (mounted) {
      setState(() => _isSaving = false);
      if (success) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop(true);
        messenger.showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Income Added Successfully!',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: Colors.white),
                      ),
                      Text(
                        '${CurrencyFormatter.format(amount)} received from ${_sourceController.text.trim()}',
                        style: const TextStyle(fontSize: 12, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.successGreen,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            duration: const Duration(seconds: 4),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(finance.errorMessage ?? 'Failed to save income'),
            backgroundColor: AppTheme.dangerRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode(context);

    final bgCol = AppTheme.getBackgroundColor(isDark);
    final cardBg = AppTheme.getCardColor(isDark);
    final textPrimary = AppTheme.getTextPrimaryColor(isDark);
    final textSecondary = AppTheme.getTextSecondaryColor(isDark);
    final borderCol = AppTheme.getBorderColor(isDark);

    return Scaffold(
      backgroundColor: bgCol,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          _income != null ? 'Edit Income' : 'Add Income',
          style: TextStyle(
            color: textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Circular Badge Header
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppTheme.successGreen.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.successGreen, width: 2),
                      ),
                      child: const Icon(
                        Icons.arrow_downward_rounded,
                        color: AppTheme.successGreen,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Income Details',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Record incoming funds & salary',
                      style: TextStyle(
                        fontSize: 13,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Income Source
              Text(
                'Income Source',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textPrimary),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _sourceController,
                style: TextStyle(color: textPrimary),
                decoration: InputDecoration(
                  hintText: 'e.g. Salary, Freelance',
                  hintStyle: TextStyle(color: AppTheme.getTextMutedColor(isDark)),
                  filled: true,
                  fillColor: cardBg,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: borderCol, width: 1.2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppTheme.gold, width: 1.8),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Please enter an income source';
                  return null;
                },
              ),
              const SizedBox(height: 8),

              // Source quick suggestion chips
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: _suggestedSources.map((s) {
                  final isSelected = _sourceController.text == s;
                  return ActionChip(
                    label: Text(s),
                    labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? AppTheme.primaryNavyDark : textSecondary,
                    ),
                    backgroundColor: isSelected ? AppTheme.gold : cardBg,
                    side: BorderSide(color: isSelected ? AppTheme.gold : borderCol),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    onPressed: () {
                      setState(() => _sourceController.text = s);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Amount
              Text(
                'Income Amount',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textPrimary),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(color: textPrimary, fontSize: 18, fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  prefixText: '₹ ',
                  prefixStyle: const TextStyle(
                    color: AppTheme.successGreen,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                  hintText: '0',
                  hintStyle: TextStyle(color: AppTheme.getTextMutedColor(isDark)),
                  filled: true,
                  fillColor: cardBg,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: borderCol, width: 1.2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppTheme.gold, width: 1.8),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Please enter an amount';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Date Picker Field
              Text(
                'Date Received',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textPrimary),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderCol, width: 1.2),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        DateFormat('MMM dd, yyyy').format(_selectedDate),
                        style: TextStyle(color: textPrimary, fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      Icon(Icons.calendar_month_rounded, color: textSecondary, size: 20),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Payment Method
              Text(
                'Deposit Method',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textPrimary),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _selectedPaymentMethod,
                dropdownColor: cardBg,
                style: TextStyle(color: textPrimary, fontSize: 15, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: cardBg,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: borderCol, width: 1.2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppTheme.gold, width: 1.8),
                  ),
                ),
                items: _paymentMethods.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedPaymentMethod = val);
                },
              ),
              const SizedBox(height: 16),

              // Description (Optional)
              Text(
                'Notes (Optional)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textPrimary),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _descController,
                maxLines: 2,
                style: TextStyle(color: textPrimary),
                decoration: InputDecoration(
                  hintText: 'e.g. Monthly salary from employer',
                  hintStyle: TextStyle(color: AppTheme.getTextMutedColor(isDark)),
                  filled: true,
                  fillColor: cardBg,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: borderCol, width: 1.2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppTheme.gold, width: 1.8),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Prominent Gold Add Income Button
              Container(
                decoration: BoxDecoration(
                  gradient: AppTheme.goldGradient,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: AppTheme.goldButtonShadow,
                ),
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: const Color(0xFF0F172A),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(color: Color(0xFF0F172A), strokeWidth: 2.5),
                        )
                      : Text(
                          _income != null ? 'Update Income' : 'Add Income',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.3),
                        ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
