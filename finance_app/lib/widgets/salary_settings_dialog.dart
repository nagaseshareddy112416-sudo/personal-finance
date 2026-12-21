import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/finance_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/theme.dart';
import '../utils/formatters.dart';

class SalarySettingsDialog extends StatefulWidget {
  const SalarySettingsDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const SalarySettingsDialog(),
    );
  }

  @override
  State<SalarySettingsDialog> createState() => _SalarySettingsDialogState();
}

class _SalarySettingsDialogState extends State<SalarySettingsDialog> {
  late TextEditingController _salaryController;
  int _salaryCreditDay = 1;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().currentUser;
    final currentSalary = user?.monthlySalary ?? 0.0;
    _salaryController = TextEditingController(
      text: currentSalary > 0 ? currentSalary.toStringAsFixed(0) : '',
    );
    _salaryCreditDay = user?.salaryCreditDay ?? 1;
    if (_salaryCreditDay < 1 || _salaryCreditDay > 31) _salaryCreditDay = 1;
  }

  @override
  void dispose() {
    _salaryController.dispose();
    super.dispose();
  }

  void _setAmount(double amount) {
    setState(() {
      _salaryController.text = amount.toStringAsFixed(0);
      _errorMessage = null;
    });
  }

  Future<void> _handleSave() async {
    final text = _salaryController.text.trim().replaceAll(',', '');
    final amount = double.tryParse(text);

    if (amount == null || amount < 0) {
      setState(() {
        _errorMessage = 'Please enter a valid salary amount';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final auth = context.read<AuthProvider>();
      final finance = context.read<FinanceProvider>();

      final success = await auth.updateSalary(amount, salaryCreditDay: _salaryCreditDay);

      if (mounted) {
        if (success) {
          // Refresh incomes and dashboard immediately so monthly numbers sync
          await finance.loadIncomes();
          await finance.loadDashboard();
          await finance.loadSavings();

          if (mounted) {
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Monthly salary updated to ${CurrencyFormatter.format(amount)}!',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                backgroundColor: AppTheme.successGreen,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            );
          }
        } else {
          setState(() {
            _errorMessage = auth.errorMessage ?? 'Failed to update salary';
            _isSaving = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception:', '').trim();
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode(context);
    final cardColor = AppTheme.getCardColor(isDark);
    final textPrimary = AppTheme.getTextPrimaryColor(isDark);
    final textSecondary = AppTheme.getTextSecondaryColor(isDark);
    final borderColor = AppTheme.getBorderColor(isDark);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: cardColor,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: AppTheme.goldGradient,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.gold.withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.payments_rounded, color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Monthly Salary',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: textPrimary,
                          ),
                        ),
                        Text(
                          'Recurring Income for Every Month',
                          style: TextStyle(
                            fontSize: 12,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Description banner
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withValues(alpha: isDark ? 0.12 : 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.gold.withValues(alpha: 0.25)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline_rounded, color: AppTheme.gold, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'This salary automatically becomes your default monthly income for every month. You can update or edit it at any time.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Error display if any
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: AppTheme.dangerRed.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.dangerRed.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: AppTheme.dangerRed, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: AppTheme.dangerRed, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Monthly Salary Input Field
              Text(
                'Salary Amount (₹ / month)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _salaryController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
                decoration: InputDecoration(
                  prefixIcon: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      '₹',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.gold,
                      ),
                    ),
                  ),
                  hintText: '50000',
                  hintStyle: TextStyle(color: textSecondary.withValues(alpha: 0.5)),
                  filled: true,
                  fillColor: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppTheme.gold, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Quick suggestion chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildQuickChip('₹30,000', 30000, isDark),
                  _buildQuickChip('₹50,000', 50000, isDark),
                  _buildQuickChip('₹65,000', 65000, isDark),
                  _buildQuickChip('₹1,00,000', 100000, isDark),
                  _buildQuickChip('₹1,50,000', 150000, isDark),
                ],
              ),
              const SizedBox(height: 20),

              // Pay Day of Month Picker
              Text(
                'Salary Credit Day',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.surfaceNavy : AppTheme.backgroundLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _salaryCreditDay,
                    isExpanded: true,
                    dropdownColor: cardColor,
                    style: TextStyle(color: textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                    items: List.generate(31, (index) {
                      final day = index + 1;
                      final suffix = (day == 1 || day == 21 || day == 31)
                          ? 'st'
                          : (day == 2 || day == 22)
                              ? 'nd'
                              : (day == 3 || day == 23)
                                  ? 'rd'
                                  : 'th';
                      return DropdownMenuItem<int>(
                        value: day,
                        child: Text('$day$suffix of every month'),
                      );
                    }),
                    onChanged: (val) {
                      if (val != null) setState(() => _salaryCreditDay = val);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 26),

              // Save Action Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.gold,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 4,
                  ),
                  onPressed: _isSaving ? null : _handleSave,
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.save_rounded, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Save Monthly Salary',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickChip(String label, double amount, bool isDark) {
    return InkWell(
      onTap: () => _setAmount(amount),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceNavy : Colors.grey.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.gold.withValues(alpha: 0.3)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppTheme.gold,
          ),
        ),
      ),
    );
  }
}
