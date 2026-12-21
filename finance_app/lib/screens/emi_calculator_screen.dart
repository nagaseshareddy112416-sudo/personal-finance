import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/emi_calculation.dart';
import '../models/loan.dart';
import '../providers/finance_provider.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';

class EmiCalculatorScreen extends StatefulWidget {
  const EmiCalculatorScreen({super.key});

  @override
  State<EmiCalculatorScreen> createState() => _EmiCalculatorScreenState();
}

class _EmiCalculatorScreenState extends State<EmiCalculatorScreen> {
  final _amountController = TextEditingController(text: '500000');
  final _rateController = TextEditingController(text: '9.5');
  final _tenureController = TextEditingController(text: '3');
  final _loanTitleController = TextEditingController(text: 'Personal Loan');

  bool _isTenureInYears = true;
  bool _isSaving = false;
  EmiCalculationResult? _result;

  final List<Map<String, dynamic>> _quickAmounts = [
    {'label': '₹1 Lakh', 'value': 100000},
    {'label': '₹3 Lakh', 'value': 300000},
    {'label': '₹5 Lakh', 'value': 500000},
    {'label': '₹10 Lakh', 'value': 1000000},
    {'label': '₹25 Lakh', 'value': 2500000},
    {'label': '₹50 Lakh', 'value': 5000000},
  ];

  final List<Map<String, dynamic>> _quickRates = [
    {'label': '8.5% (Home)', 'value': 8.5},
    {'label': '9.5% (Car)', 'value': 9.5},
    {'label': '11.0% (Personal)', 'value': 11.0},
    {'label': '14.0% (Gold/Other)', 'value': 14.0},
  ];

  final List<int> _quickYears = [1, 2, 3, 5, 7, 10, 15, 20];
  final List<int> _quickMonths = [6, 12, 24, 36, 48, 60, 84];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FinanceProvider>().loadLoans();
      _calculateEmi();
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _rateController.dispose();
    _tenureController.dispose();
    _loanTitleController.dispose();
    super.dispose();
  }

  void _calculateEmi() {
    final amount = double.tryParse(_amountController.text.trim());
    final rate = double.tryParse(_rateController.text.trim());
    final tenureVal = int.tryParse(_tenureController.text.trim());

    if (amount == null || rate == null || tenureVal == null || amount <= 0 || tenureVal <= 0) {
      setState(() => _result = null);
      return;
    }

    final totalMonths = _isTenureInYears ? tenureVal * 12 : tenureVal;
    final monthlyRate = (rate / 12.0) / 100.0;
    double emi = 0.0;
    if (monthlyRate > 0) {
      final factor = math.pow(1 + monthlyRate, totalMonths).toDouble();
      emi = (amount * monthlyRate * factor) / (factor - 1);
    } else {
      emi = amount / totalMonths;
    }
    final totalRepayment = emi * totalMonths;
    final totalInterest = (totalRepayment - amount).clamp(0.0, double.infinity);

    // Build first 24 months schedule for amortization preview
    final List<AmortizationScheduleItem> schedule = [];
    double balance = amount;
    for (int m = 1; m <= totalMonths && m <= 24; m++) {
      final interestPart = balance * monthlyRate;
      final principalPart = emi - interestPart;
      balance = (balance - principalPart).clamp(0.0, double.infinity);
      schedule.add(AmortizationScheduleItem(
        monthNumber: m,
        emi: emi,
        principalPaid: principalPart,
        interestPaid: interestPart,
        remainingBalance: balance,
      ));
    }

    setState(() {
      _result = EmiCalculationResult(
        loanAmount: amount,
        annualInterestRate: rate,
        tenureMonths: totalMonths,
        monthlyEmi: emi,
        totalInterest: totalInterest,
        totalRepayment: totalRepayment,
        amortizationSchedule: schedule,
      );
    });
  }

  Future<void> _saveAsActiveLoan() async {
    if (_result == null) {
      _calculateEmi();
      if (!mounted || _result == null) return;
    }

    setState(() => _isSaving = true);

    final title = _loanTitleController.text.trim().isEmpty
        ? 'Loan (${CurrencyFormatter.format(_result!.loanAmount)})'
        : _loanTitleController.text.trim();

    final loan = Loan(
      title: title,
      principalAmount: _result!.loanAmount,
      annualInterestRate: _result!.annualInterestRate,
      tenureMonths: _result!.tenureMonths,
      monthlyEmi: _result!.monthlyEmi,
      totalInterest: _result!.totalInterest,
      totalRepayment: _result!.totalRepayment,
      startDate: DateTime.now(),
      isActive: true,
    );

    final provider = context.read<FinanceProvider>();
    final success = await provider.addLoan(loan);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text('Loan "$title" saved! Dashboard EMI updated.')),
            ],
          ),
          backgroundColor: AppTheme.primaryGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      final err = provider.errorMessage ?? 'Could not save loan.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed: $err'),
          backgroundColor: AppTheme.dangerRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _confirmDeleteLoan(Loan loan) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Active EMI?'),
        content: Text('Remove "${loan.title}" from active loans?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () {
              Navigator.of(ctx).pop();
              if (loan.id > 0) {
                context.read<FinanceProvider>().deleteLoan(loan.id);
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FinanceProvider>(
      builder: (context, provider, child) {
        final activeLoans = provider.loans;

        return Scaffold(
          backgroundColor: AppTheme.backgroundWhite,
          appBar: AppBar(
            title: const Text('EMI Calculator'),
            elevation: 0,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Input Form Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBackground,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.borderSubtle),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Loan Parameters',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Loan Amount Input
                      const Text(
                        'Principal Loan Amount',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          prefixText: '₹ ',
                          prefixStyle: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryGreen,
                          ),
                          hintText: 'e.g. 500000',
                        ),
                        onChanged: (_) => _calculateEmi(),
                      ),
                      const SizedBox(height: 8),

                      // Quick Amount Chips
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _quickAmounts.map((q) {
                          final isSelected = _amountController.text.trim() == q['value'].toString();
                          return ChoiceChip(
                            label: Text(q['label'] as String),
                            selected: isSelected,
                            selectedColor: AppTheme.accentGreen,
                            labelStyle: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: isSelected ? AppTheme.primaryGreenDark : AppTheme.textSecondary,
                            ),
                            side: BorderSide(
                              color: isSelected ? AppTheme.primaryGreen : AppTheme.borderSubtle,
                            ),
                            onSelected: (_) {
                              setState(() => _amountController.text = q['value'].toString());
                              _calculateEmi();
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),

                      // Interest Rate Input
                      const Text(
                        'Annual Interest Rate (% p.a.)',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _rateController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          suffixText: '% p.a.',
                          hintText: 'e.g. 9.5',
                        ),
                        onChanged: (_) => _calculateEmi(),
                      ),
                      const SizedBox(height: 8),

                      // Quick Interest Rate Chips
                      Wrap(
                        spacing: 6,
                        children: _quickRates.map((r) {
                          final currentRate = double.tryParse(_rateController.text) ?? 0;
                          final isSelected = (currentRate - (r['value'] as double)).abs() < 0.1;
                          return ChoiceChip(
                            label: Text(r['label'] as String),
                            selected: isSelected,
                            selectedColor: AppTheme.accentGreen,
                            labelStyle: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: isSelected ? AppTheme.primaryGreenDark : AppTheme.textSecondary,
                            ),
                            side: BorderSide(
                              color: isSelected ? AppTheme.primaryGreen : AppTheme.borderSubtle,
                            ),
                            onSelected: (_) {
                              setState(() => _rateController.text = r['value'].toString());
                              _calculateEmi();
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),

                      // Loan Tenure Input with Toggle
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Loan Tenure',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceGrey,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                _buildModeToggle('Years', _isTenureInYears, () {
                                  if (!_isTenureInYears) {
                                    final mos = int.tryParse(_tenureController.text) ?? 36;
                                    setState(() {
                                      _isTenureInYears = true;
                                      _tenureController.text = (mos / 12).round().toString();
                                    });
                                    _calculateEmi();
                                  }
                                }),
                                _buildModeToggle('Months', !_isTenureInYears, () {
                                  if (_isTenureInYears) {
                                    final yrs = int.tryParse(_tenureController.text) ?? 3;
                                    setState(() {
                                      _isTenureInYears = false;
                                      _tenureController.text = (yrs * 12).toString();
                                    });
                                    _calculateEmi();
                                  }
                                }),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _tenureController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          suffixText: _isTenureInYears ? 'years' : 'months',
                          hintText: _isTenureInYears ? 'e.g. 3 or 5' : 'e.g. 36 or 60',
                        ),
                        onChanged: (_) => _calculateEmi(),
                      ),
                      const SizedBox(height: 8),

                      // Quick Tenure Chips
                      Wrap(
                        spacing: 6,
                        children: _isTenureInYears
                            ? _quickYears.map((y) {
                                final isSelected = _tenureController.text.trim() == y.toString();
                                return ChoiceChip(
                                  label: Text('$y ${y == 1 ? 'Yr' : 'Yrs'}'),
                                  selected: isSelected,
                                  selectedColor: AppTheme.accentGreen,
                                  labelStyle: TextStyle(
                                    fontSize: 11,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    color: isSelected ? AppTheme.primaryGreenDark : AppTheme.textSecondary,
                                  ),
                                  onSelected: (_) {
                                    setState(() => _tenureController.text = y.toString());
                                    _calculateEmi();
                                  },
                                );
                              }).toList()
                            : _quickMonths.map((m) {
                                final isSelected = _tenureController.text.trim() == m.toString();
                                return ChoiceChip(
                                  label: Text('$m Mos'),
                                  selected: isSelected,
                                  selectedColor: AppTheme.accentGreen,
                                  labelStyle: TextStyle(
                                    fontSize: 11,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    color: isSelected ? AppTheme.primaryGreenDark : AppTheme.textSecondary,
                                  ),
                                  onSelected: (_) {
                                    setState(() => _tenureController.text = m.toString());
                                    _calculateEmi();
                                  },
                                );
                              }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Calculation Result Card (Neat, Elegant, Intuitive)
                if (_result != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.accentGreen.withValues(alpha: 0.8),
                          AppTheme.cardBackground,
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.primaryGreenLight, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryGreen.withValues(alpha: 0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Calculated Monthly EMI',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryGreenDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              CurrencyFormatter.format(_result!.monthlyEmi),
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.primaryGreenDark,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              '/ month',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Visual Distribution Bar (Principal vs Interest)
                        _buildVisualSplitBar(_result!),
                        const SizedBox(height: 18),

                        // Summary Breakdown Row
                        Row(
                          children: [
                            Expanded(
                              child: _buildBreakdownTile(
                                'Principal Loan',
                                CurrencyFormatter.format(_result!.loanAmount),
                                AppTheme.primaryGreenDark,
                              ),
                            ),
                            Container(width: 1, height: 36, color: AppTheme.borderSubtle),
                            Expanded(
                              child: _buildBreakdownTile(
                                'Total Interest',
                                CurrencyFormatter.format(_result!.totalInterest),
                                const Color(0xFFD97706), // Amber
                              ),
                            ),
                            Container(width: 1, height: 36, color: AppTheme.borderSubtle),
                            Expanded(
                              child: _buildBreakdownTile(
                                'Total Payable',
                                CurrencyFormatter.format(_result!.totalRepayment),
                                AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Option to Save as Active Loan (Affects Dashboard Existing EMI)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppTheme.cardBackground,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.bookmark_added_rounded, color: AppTheme.primaryGreen, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Track as Active EMI in Dashboard',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Saving this loan automatically updates your "Existing EMI" tile on the main Dashboard.',
                          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _loanTitleController,
                          decoration: const InputDecoration(
                            labelText: 'Loan Title / Note',
                            hintText: 'e.g. Car EMI, Personal Loan',
                            prefixIcon: Icon(Icons.description_outlined, color: AppTheme.textMuted),
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryGreen,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.add_task_rounded, size: 18),
                            label: Text(_isSaving ? 'Saving Loan...' : 'Save to Active EMIs'),
                            onPressed: _isSaving ? null : _saveAsActiveLoan,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Active Loans List
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Saved Active EMIs',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceGrey,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${activeLoans.length} active',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (activeLoans.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: AppTheme.cardBackground,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.credit_card_off_rounded, size: 38, color: AppTheme.textMuted),
                        SizedBox(height: 10),
                        Text(
                          'No active EMIs tracked',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Calculate your EMI above and tap "Save to Active EMIs" to track it.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                        ),
                      ],
                    ),
                  )
                else
                  ...activeLoans.map((loan) => _buildLoanCard(loan)),

                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildModeToggle(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: isSelected ? Colors.white : AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildVisualSplitBar(EmiCalculationResult res) {
    final principal = res.loanAmount;
    final interest = res.totalInterest;
    final total = res.totalRepayment;

    final principalPct = total > 0 ? (principal / total) * 100 : 100.0;
    final interestPct = total > 0 ? (interest / total) * 100 : 0.0;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Principal (${principalPct.toStringAsFixed(1)}%)',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primaryGreenDark),
            ),
            Text(
              'Interest (${interestPct.toStringAsFixed(1)}%)',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFFD97706)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Row(
            children: [
              Expanded(
                flex: principalPct.round().clamp(1, 99),
                child: Container(height: 10, color: AppTheme.primaryGreen),
              ),
              Expanded(
                flex: interestPct.round().clamp(1, 99),
                child: Container(height: 10, color: const Color(0xFFD97706)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBreakdownTile(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildLoanCard(Loan loan) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.accentGreen,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.account_balance_rounded, size: 20, color: AppTheme.primaryGreen),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loan.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Principal: ${CurrencyFormatter.format(loan.principalAmount)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppTheme.dangerRed),
                onPressed: () => _confirmDeleteLoan(loan),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppTheme.borderSubtle),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Monthly EMI', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                  const SizedBox(height: 2),
                  Text(
                    '${CurrencyFormatter.format(loan.monthlyEmi)}/mo',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryGreenDark,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Tenure: ${loan.tenureMonths} mos',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '@ ${loan.annualInterestRate}% p.a.',
                    style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
