import 'package:flutter/material.dart';
import '../models/income.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';

class AddIncomeDialog extends StatefulWidget {
  final Income? incomeToEdit;
  final Function(Income) onSave;

  const AddIncomeDialog({
    super.key,
    this.incomeToEdit,
    required this.onSave,
  });

  @override
  State<AddIncomeDialog> createState() => _AddIncomeDialogState();
}

class _AddIncomeDialogState extends State<AddIncomeDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _sourceController;
  late TextEditingController _amountController;
  late TextEditingController _descController;
  late DateTime _selectedDate;

  final List<String> _suggestedSources = [
    'Salary',
    'Freelance',
    'Business',
    'Investments',
    'Rental Income',
    'Dividend',
    'Bonus',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    final item = widget.incomeToEdit;
    _sourceController = TextEditingController(text: item?.source ?? '');
    _amountController = TextEditingController(
        text: item != null ? item.amount.toStringAsFixed(0) : '');
    _descController = TextEditingController(text: item?.description ?? '');
    _selectedDate = item?.date ?? DateTime.now();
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
              primary: AppTheme.primaryGreen,
              onPrimary: Colors.white,
              onSurface: AppTheme.textPrimary,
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

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final income = Income(
        id: widget.incomeToEdit?.id ?? 0,
        source: _sourceController.text.trim(),
        amount: double.parse(_amountController.text.trim()),
        date: _selectedDate,
        description: _descController.text.trim().isEmpty
            ? null
            : _descController.text.trim(),
      );
      widget.onSave(income);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.incomeToEdit != null;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: AppTheme.backgroundWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEditing ? 'Edit Income' : 'Add Income',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppTheme.textMuted),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Source input with suggestion chips
                const Text(
                  'Income Source',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _sourceController,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Salary, Consulting, Bonus',
                    prefixIcon: Icon(Icons.account_balance_wallet_outlined,
                        color: AppTheme.textMuted),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Enter income source' : null,
                ),
                const SizedBox(height: 8),

                // Suggestion chips
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: _suggestedSources.map((s) {
                    return ActionChip(
                      label: Text(s, style: const TextStyle(fontSize: 12)),
                      backgroundColor: AppTheme.surfaceGrey,
                      side: BorderSide.none,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      onPressed: () {
                        setState(() => _sourceController.text = s);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // Amount input in INR
                const Text(
                  'Amount (₹)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    hintText: '0',
                    prefixIcon: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Text(
                        '₹',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Enter amount';
                    final parsed = double.tryParse(v.trim());
                    if (parsed == null || parsed <= 0) return 'Enter valid amount';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Date picker tile
                const Text(
                  'Date',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppTheme.borderSubtle),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          CurrencyFormatter.formatDate(_selectedDate),
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const Icon(Icons.calendar_today_outlined,
                            size: 18, color: AppTheme.primaryGreen),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Description
                const Text(
                  'Description (Optional)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _descController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Add notes about this income',
                  ),
                ),
                const SizedBox(height: 24),

                // Submit Button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _submit,
                    child: Text(
                      isEditing ? 'Update Income' : 'Save Income',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

