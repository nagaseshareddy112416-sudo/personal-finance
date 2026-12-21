import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/purchase_plan.dart';
import '../providers/finance_provider.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';

class PurchasePlannerScreen extends StatefulWidget {
  const PurchasePlannerScreen({super.key});

  @override
  State<PurchasePlannerScreen> createState() => _PurchasePlannerScreenState();
}

class _PurchasePlannerScreenState extends State<PurchasePlannerScreen> {
  String _selectedItemType = 'Bike';
  final _nameController = TextEditingController(text: 'Triumph Bonneville T40');
  final _targetAmountController = TextEditingController(text: '350000');
  final _downPaymentAmountController = TextEditingController(text: '70000');
  final _downPaymentPctController = TextEditingController(text: '20');
  final _monthsController = TextEditingController(text: '6');
  final _tenureYearsController = TextEditingController(text: '2');
  final _interestRateController = TextEditingController(text: '10.5');

  bool _enterDownPaymentAsAmount = true; // Toggle between ₹ Amount and % Percent
  bool _isSaving = false;
  Map<String, dynamic>? _calculatedPlan;

  final List<Map<String, dynamic>> _itemPresets = [
    {
      'type': 'Bike',
      'icon': Icons.two_wheeler_rounded,
      'defaultAmount': '150000',
      'name': 'Royal Enfield / Commuter',
      'downPct': '20',
      'saveMos': '6',
      'tenureYrs': '2',
      'rate': '10.5',
    },
    {
      'type': 'Car',
      'icon': Icons.directions_car_rounded,
      'defaultAmount': '1200000',
      'name': 'Family Car / SUV',
      'downPct': '20',
      'saveMos': '12',
      'tenureYrs': '5',
      'rate': '9.0',
    },
    {
      'type': 'House',
      'icon': Icons.home_rounded,
      'defaultAmount': '6500000',
      'name': '2BHK / 3BHK Apartment',
      'downPct': '20',
      'saveMos': '24',
      'tenureYrs': '15',
      'rate': '8.5',
    },
    {
      'type': 'Land',
      'icon': Icons.landscape_rounded,
      'defaultAmount': '3000000',
      'name': 'Residential Plot',
      'downPct': '30',
      'saveMos': '18',
      'tenureYrs': '10',
      'rate': '9.5',
    },
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FinanceProvider>().loadPurchasePlans();
      _syncDownPaymentFromAmount();
      _recalculate();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetAmountController.dispose();
    _downPaymentAmountController.dispose();
    _downPaymentPctController.dispose();
    _monthsController.dispose();
    _tenureYearsController.dispose();
    _interestRateController.dispose();
    super.dispose();
  }

  void _selectPreset(Map<String, dynamic> preset) {
    setState(() {
      _selectedItemType = preset['type'];
      _nameController.text = preset['name'];
      _targetAmountController.text = preset['defaultAmount'];
      _downPaymentPctController.text = preset['downPct'];
      _monthsController.text = preset['saveMos'];
      _tenureYearsController.text = preset['tenureYrs'];
      _interestRateController.text = preset['rate'];
      _syncDownPaymentFromPct();
    });
    _recalculate();
  }

  void _syncDownPaymentFromPct() {
    final target = double.tryParse(_targetAmountController.text.trim()) ?? 0;
    final pct = double.tryParse(_downPaymentPctController.text.trim()) ?? 0;
    if (target > 0) {
      final amt = (target * pct) / 100.0;
      _downPaymentAmountController.text = amt.round().toString();
    }
  }

  void _syncDownPaymentFromAmount() {
    final target = double.tryParse(_targetAmountController.text.trim()) ?? 0;
    final amt = double.tryParse(_downPaymentAmountController.text.trim()) ?? 0;
    if (target > 0) {
      final pct = (amt / target) * 100.0;
      _downPaymentPctController.text = pct.toStringAsFixed(1).replaceAll('.0', '');
    }
  }

  void _setDownPaymentPercent(double pct) {
    setState(() {
      _downPaymentPctController.text = pct.toStringAsFixed(0);
      _syncDownPaymentFromPct();
    });
    _recalculate();
  }

  void _recalculate() {
    final target = double.tryParse(_targetAmountController.text.trim()) ?? 0;
    if (target <= 0) {
      setState(() => _calculatedPlan = null);
      return;
    }

    double downAmount = double.tryParse(_downPaymentAmountController.text.trim()) ?? 0;
    double downPct = double.tryParse(_downPaymentPctController.text.trim()) ?? 20;

    // Smart auto-detection: if in % mode but user entered a large number (> 100),
    // they meant currency amount in ₹ (e.g. 70000)
    if (!_enterDownPaymentAsAmount && downPct > 100) {
      if (downPct <= target) {
        downAmount = downPct;
        downPct = (downAmount / target) * 100.0;
        _enterDownPaymentAsAmount = true;
        _downPaymentAmountController.text = downAmount.round().toString();
        _downPaymentPctController.text = downPct.toStringAsFixed(1).replaceAll('.0', '');
      } else {
        downPct = 100;
        downAmount = target;
        _downPaymentPctController.text = '100';
        _downPaymentAmountController.text = target.round().toString();
      }
    } else if (_enterDownPaymentAsAmount) {
      if (downAmount > target) downAmount = target;
      if (downAmount < 0) downAmount = 0;
      downPct = target > 0 ? (downAmount / target) * 100.0 : 0;
      _downPaymentPctController.text = downPct.toStringAsFixed(1).replaceAll('.0', '');
    } else {
      if (downPct > 100) downPct = 100;
      if (downPct < 0) downPct = 0;
      downAmount = (target * downPct) / 100.0;
      _downPaymentAmountController.text = downAmount.round().toString();
    }

    final months = int.tryParse(_monthsController.text.trim()) ?? 12;
    final tenureYrs = int.tryParse(_tenureYearsController.text.trim()) ?? 5;
    final rate = double.tryParse(_interestRateController.text.trim()) ?? 9.5;

    final double loanAmt = (target - downAmount).clamp(0.0, target);
    final int tenureMonths = (tenureYrs <= 0 ? 5 : tenureYrs) * 12;
    final double monthlyRate = (rate / 12.0) / 100.0;
    double emi = 0.0;
    if (loanAmt > 0 && tenureMonths > 0) {
      if (monthlyRate > 0) {
        final double factor = math.pow(1 + monthlyRate, tenureMonths).toDouble();
        emi = (loanAmt * monthlyRate * factor) / (factor - 1);
      } else {
        emi = loanAmt / tenureMonths;
      }
    }
    final int safeMonths = months <= 0 ? 12 : months;
    final double monthlySavings = safeMonths > 0 ? (downAmount / safeMonths) : downAmount;
    final double totalRepayment = emi * tenureMonths;
    final double totalInterest = (totalRepayment - loanAmt).clamp(0.0, double.infinity);

    setState(() {
      _calculatedPlan = {
        'itemType': _selectedItemType,
        'itemName': _nameController.text.trim().isEmpty ? _selectedItemType : _nameController.text.trim(),
        'targetAmount': target,
        'downPaymentPercentage': downPct,
        'downPaymentAmount': downAmount,
        'targetMonths': safeMonths,
        'monthlySavingsRequired': monthlySavings,
        'estimatedLoanAmount': loanAmt,
        'loanTenureYears': tenureYrs <= 0 ? 5 : tenureYrs,
        'annualInterestRate': rate,
        'estimatedEmi': emi,
        'totalInterest': totalInterest,
        'totalRepayment': totalRepayment,
      };
    });
  }

  Future<void> _savePlan() async {
    if (_calculatedPlan == null) {
      _recalculate();
      if (!mounted || _calculatedPlan == null) return;
    }

    setState(() => _isSaving = true);

    try {
      final targetAmount = (_calculatedPlan!['targetAmount'] as num).toDouble();
      final downPaymentAmount = (_calculatedPlan!['downPaymentAmount'] as num).toDouble();
      var downPaymentPct = (_calculatedPlan!['downPaymentPercentage'] as num).toDouble();

      // Ensure percentage is 0-100 to prevent database column overflow
      if (downPaymentPct > 100 && targetAmount > 0) {
        downPaymentPct = (downPaymentAmount / targetAmount) * 100;
      }
      if (downPaymentPct > 100) downPaymentPct = 100;

      final plan = PurchasePlan(
        itemType: _selectedItemType,
        itemName: _nameController.text.trim().isEmpty
            ? '$_selectedItemType Plan'
            : _nameController.text.trim(),
        targetAmount: targetAmount,
        downPaymentPercentage: downPaymentPct,
        downPaymentAmount: downPaymentAmount,
        targetMonths: _calculatedPlan!['targetMonths'] as int? ?? 12,
        monthlySavingsRequired: (_calculatedPlan!['monthlySavingsRequired'] as num).toDouble(),
        estimatedLoanAmount: (_calculatedPlan!['estimatedLoanAmount'] as num).toDouble(),
        loanTenureYears: _calculatedPlan!['loanTenureYears'] as int? ?? 5,
        annualInterestRate: (_calculatedPlan!['annualInterestRate'] as num).toDouble(),
        estimatedEmi: (_calculatedPlan!['estimatedEmi'] as num).toDouble(),
      );

      final provider = context.read<FinanceProvider>();
      final success = await provider.addPurchasePlan(plan);

      if (!mounted) return;
      setState(() => _isSaving = false);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text('Plan "${plan.itemName}" saved to wishlist!')),
              ],
            ),
            backgroundColor: AppTheme.primaryGreen,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        final err = provider.errorMessage ?? 'Could not save plan. Check connection.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Save failed: $err'),
            backgroundColor: AppTheme.dangerRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.dangerRed,
          ),
        );
      }
    }
  }

  void _confirmDeletePlan(PurchasePlan plan) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Purchase Plan?'),
        content: Text('Remove "${plan.itemName}" from your saved plans?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () {
              Navigator.of(ctx).pop();
              if (plan.id > 0) {
                context.read<FinanceProvider>().deletePurchasePlan(plan.id);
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
        final savedPlans = provider.purchasePlans;

        return Scaffold(
          backgroundColor: AppTheme.backgroundWhite,
          appBar: AppBar(
            title: const Text('Purchase Planner'),
            elevation: 0,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Section Title & Presets
                const Text(
                  'Choose Target Goal',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),

                // Category presets
                Row(
                  children: _itemPresets.map((preset) {
                    final isSelected = _selectedItemType == preset['type'];
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => _selectPreset(preset),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected ? AppTheme.accentGreen : AppTheme.surfaceGrey,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected ? AppTheme.primaryGreen : AppTheme.borderSubtle,
                              width: isSelected ? 1.8 : 1.0,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                preset['icon'] as IconData,
                                size: 24,
                                color: isSelected ? AppTheme.primaryGreenDark : AppTheme.textMuted,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                preset['type'] as String,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                  color: isSelected ? AppTheme.primaryGreenDark : AppTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // Inputs Card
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
                        'Purchase Details',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Item Name Field
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Item Name / Model',
                          hintText: 'e.g. Triumph Bonneville T40',
                          prefixIcon: Icon(Icons.label_outline_rounded, color: AppTheme.textMuted),
                        ),
                        onChanged: (_) => _recalculate(),
                      ),
                      const SizedBox(height: 14),

                      // Total Price Field
                      TextFormField(
                        controller: _targetAmountController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Estimated Total Price',
                          prefixText: '₹ ',
                          prefixStyle: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryGreen,
                          ),
                        ),
                        onChanged: (_) {
                          if (_enterDownPaymentAsAmount) {
                            _syncDownPaymentFromAmount();
                          } else {
                            _syncDownPaymentFromPct();
                          }
                          _recalculate();
                        },
                      ),
                      const SizedBox(height: 18),

                      // Down Payment Section with Toggle
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Down Payment',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                          ),
                          // Toggle between ₹ Amount and % Percent
                          Container(
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceGrey,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                _buildModeToggle('₹ Amount', _enterDownPaymentAsAmount, () {
                                  setState(() => _enterDownPaymentAsAmount = true);
                                  _recalculate();
                                }),
                                _buildModeToggle('% Percent', !_enterDownPaymentAsAmount, () {
                                  setState(() => _enterDownPaymentAsAmount = false);
                                  _recalculate();
                                }),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Down Payment Input Field
                      if (_enterDownPaymentAsAmount)
                        TextFormField(
                          controller: _downPaymentAmountController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: 'Down Payment (₹)',
                            prefixText: '₹ ',
                            prefixStyle: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.primaryGreen),
                            helperText: _downPaymentPctController.text.isNotEmpty
                                ? 'Equals ~${_downPaymentPctController.text}% of total price'
                                : null,
                            helperStyle: const TextStyle(color: AppTheme.primaryGreenDark, fontWeight: FontWeight.w600),
                          ),
                          onChanged: (_) {
                            _syncDownPaymentFromAmount();
                            _recalculate();
                          },
                        )
                      else
                        TextFormField(
                          controller: _downPaymentPctController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: 'Down Payment Percentage (%)',
                            suffixText: '%',
                            helperText: _downPaymentAmountController.text.isNotEmpty
                                ? 'Equals ₹${CurrencyFormatter.format(double.tryParse(_downPaymentAmountController.text) ?? 0)}'
                                : null,
                            helperStyle: const TextStyle(color: AppTheme.primaryGreenDark, fontWeight: FontWeight.w600),
                          ),
                          onChanged: (_) {
                            _syncDownPaymentFromPct();
                            _recalculate();
                          },
                        ),
                      const SizedBox(height: 10),

                      // Quick Down Payment Chips
                      Wrap(
                        spacing: 8,
                        children: [10.0, 15.0, 20.0, 25.0, 30.0, 50.0].map((pct) {
                          final currentPct = double.tryParse(_downPaymentPctController.text) ?? 0;
                          final isSelected = (currentPct - pct).abs() < 0.5;
                          return ChoiceChip(
                            label: Text('${pct.toInt()}%'),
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
                            onSelected: (_) => _setDownPaymentPercent(pct),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),

                      // Time to save for down payment
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Save Over (Months)',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                          ),
                          Text(
                            '${_monthsController.text} months',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.primaryGreen),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _monthsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          hintText: 'e.g. 6 or 12',
                          suffixText: 'months to save',
                        ),
                        onChanged: (_) => _recalculate(),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: [3, 6, 9, 12, 18, 24].map((m) {
                          final isSelected = _monthsController.text.trim() == m.toString();
                          return ChoiceChip(
                            label: Text('$m mos'),
                            selected: isSelected,
                            selectedColor: AppTheme.accentGreen,
                            labelStyle: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: isSelected ? AppTheme.primaryGreenDark : AppTheme.textSecondary,
                            ),
                            onSelected: (_) {
                              setState(() => _monthsController.text = m.toString());
                              _recalculate();
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),

                      // Post-Purchase Loan (Tenure & Interest Rate)
                      const Text(
                        'Remaining Amount Loan Details',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          // Loan Tenure
                          Expanded(
                            child: TextFormField(
                              controller: _tenureYearsController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Loan Tenure',
                                suffixText: 'yrs',
                              ),
                              onChanged: (_) => _recalculate(),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Interest Rate
                          Expanded(
                            child: TextFormField(
                              controller: _interestRateController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Interest Rate',
                                suffixText: '% p.a.',
                              ),
                              onChanged: (_) => _recalculate(),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Purchase Blueprint Summary Card (Clean & Neat)
                if (_calculatedPlan != null) ...[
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.insights_rounded, color: AppTheme.primaryGreen, size: 22),
                                SizedBox(width: 8),
                                Text(
                                  'Your Purchase Blueprint',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.primaryGreenDark,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryGreen,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                _selectedItemType,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Key Pillar 1: Down Payment
                        _buildBlueprintCard(
                          title: 'Down Payment to Accumulate',
                          value: CurrencyFormatter.format(_calculatedPlan!['downPaymentAmount'] ?? 0),
                          subtitle: '${(_calculatedPlan!['downPaymentPercentage'] as num).toStringAsFixed(1)}% of total price',
                          icon: Icons.savings_outlined,
                          accentColor: AppTheme.primaryGreen,
                        ),
                        const SizedBox(height: 10),

                        // Key Pillar 2: Monthly Savings Required (Hero)
                        _buildBlueprintCard(
                          title: 'Monthly Savings Required',
                          value: '${CurrencyFormatter.format(_calculatedPlan!['monthlySavingsRequired'] ?? 0)} /mo',
                          subtitle: 'Save diligently for ${_calculatedPlan!['targetMonths']} months',
                          icon: Icons.calendar_today_rounded,
                          accentColor: AppTheme.primaryGreenDark,
                          isHighlight: true,
                        ),
                        const SizedBox(height: 10),

                        // Key Pillar 3: Post-Purchase Loan & EMI
                        _buildBlueprintCard(
                          title: 'Post-Purchase Estimated EMI',
                          value: '${CurrencyFormatter.format(_calculatedPlan!['estimatedEmi'] ?? 0)} /mo',
                          subtitle: 'Loan ${CurrencyFormatter.format(_calculatedPlan!['estimatedLoanAmount'] ?? 0)} @ ${_calculatedPlan!['annualInterestRate']}% for ${_calculatedPlan!['loanTenureYears']} yrs',
                          icon: Icons.credit_card_rounded,
                          accentColor: const Color(0xFF0284C7),
                        ),
                        const SizedBox(height: 16),

                        // Summary Strip
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.borderSubtle),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildMiniMetric('Total Price', CurrencyFormatter.format(_calculatedPlan!['targetAmount'] ?? 0)),
                              Container(width: 1, height: 24, color: AppTheme.borderSubtle),
                              _buildMiniMetric('Total Loan Repayment', CurrencyFormatter.format(_calculatedPlan!['totalRepayment'] ?? 0)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Save Button
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryGreen,
                              foregroundColor: Colors.white,
                              elevation: 2,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.bookmark_add_rounded, size: 20),
                            label: Text(
                              _isSaving ? 'Saving to Wishlist...' : 'Save This Plan',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                            onPressed: _isSaving ? null : _savePlan,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Saved Plans Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Saved Purchase Plans',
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
                        '${savedPlans.length} plans',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (savedPlans.isEmpty)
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
                        Icon(Icons.flag_outlined, size: 40, color: AppTheme.textMuted),
                        SizedBox(height: 10),
                        Text(
                          'No saved plans yet',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Configure a goal above and tap "Save This Plan" to pin it.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...savedPlans.map((plan) => _buildSavedPlanCard(plan)),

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

  Widget _buildBlueprintCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    bool isHighlight = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isHighlight ? Colors.white : Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isHighlight ? AppTheme.primaryGreen : AppTheme.borderSubtle,
          width: isHighlight ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: accentColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: isHighlight ? 18 : 16,
                    fontWeight: FontWeight.w800,
                    color: isHighlight ? AppTheme.primaryGreenDark : AppTheme.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniMetric(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
        ),
      ],
    );
  }

  Widget _buildSavedPlanCard(PurchasePlan plan) {
    IconData icon;
    switch (plan.itemType.toLowerCase()) {
      case 'bike':
        icon = Icons.two_wheeler_rounded;
        break;
      case 'car':
        icon = Icons.directions_car_rounded;
        break;
      case 'house':
        icon = Icons.home_rounded;
        break;
      case 'land':
        icon = Icons.landscape_rounded;
        break;
      default:
        icon = Icons.stars_rounded;
    }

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
                child: Icon(icon, size: 20, color: AppTheme.primaryGreen),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.itemName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Target: ${CurrencyFormatter.format(plan.targetAmount)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppTheme.dangerRed),
                onPressed: () => _confirmDeletePlan(plan),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppTheme.borderSubtle),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Monthly Savings',
                      style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${CurrencyFormatter.format(plan.monthlySavingsRequired)}/mo',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryGreenDark,
                      ),
                    ),
                    Text(
                      'for ${plan.targetMonths} mos',
                      style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 32, color: AppTheme.borderSubtle),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Post-Loan EMI',
                      style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${CurrencyFormatter.format(plan.estimatedEmi)}/mo',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      '@ ${plan.loanTenureYears} yrs loan',
                      style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
