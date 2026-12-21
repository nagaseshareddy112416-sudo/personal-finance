import 'savings_transaction.dart';

class MonthlySavingsHistory {
  final String monthName;
  final int year;
  final int month;
  final double income;
  final double expense;
  final double savings;
  final double savingsPercentage;

  MonthlySavingsHistory({
    required this.monthName,
    required this.year,
    required this.month,
    required this.income,
    required this.expense,
    required this.savings,
    required this.savingsPercentage,
  });

  factory MonthlySavingsHistory.fromJson(Map<String, dynamic> json) {
    return MonthlySavingsHistory(
      monthName: json['monthName'] as String? ?? '',
      year: json['year'] as int? ?? 0,
      month: json['month'] as int? ?? 0,
      income: (json['income'] as num?)?.toDouble() ?? 0.0,
      expense: (json['expense'] as num?)?.toDouble() ?? 0.0,
      savings: (json['savings'] as num?)?.toDouble() ?? 0.0,
      savingsPercentage: (json['savingsPercentage'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class SavingsSummary {
  final double totalSavingsBalance;
  final double totalDeposits;
  final double totalWithdrawals;
  final double periodDeposits;
  final double periodWithdrawals;
  final double periodNetSavings;
  final double monthlySavings;
  final double yearlySavings;
  final double savingsPercentage;
  final double totalAccumulatedSavings;
  final double currentMonthIncome;
  final double currentMonthExpenses;
  final List<MonthlySavingsHistory> savingsHistory;
  final List<SavingsTransaction> recentTransactions;

  SavingsSummary({
    this.totalSavingsBalance = 0.0,
    this.totalDeposits = 0.0,
    this.totalWithdrawals = 0.0,
    this.periodDeposits = 0.0,
    this.periodWithdrawals = 0.0,
    this.periodNetSavings = 0.0,
    required this.monthlySavings,
    required this.yearlySavings,
    required this.savingsPercentage,
    required this.totalAccumulatedSavings,
    required this.currentMonthIncome,
    required this.currentMonthExpenses,
    required this.savingsHistory,
    this.recentTransactions = const [],
  });

  factory SavingsSummary.fromJson(Map<String, dynamic> json) {
    return SavingsSummary(
      totalSavingsBalance: (json['totalSavingsBalance'] as num?)?.toDouble() ?? 0.0,
      totalDeposits: (json['totalDeposits'] as num?)?.toDouble() ?? 0.0,
      totalWithdrawals: (json['totalWithdrawals'] as num?)?.toDouble() ?? 0.0,
      periodDeposits: (json['periodDeposits'] as num?)?.toDouble() ?? 0.0,
      periodWithdrawals: (json['periodWithdrawals'] as num?)?.toDouble() ?? 0.0,
      periodNetSavings: (json['periodNetSavings'] as num?)?.toDouble() ?? 0.0,
      monthlySavings: (json['monthlySavings'] as num?)?.toDouble() ?? 0.0,
      yearlySavings: (json['yearlySavings'] as num?)?.toDouble() ?? 0.0,
      savingsPercentage: (json['savingsPercentage'] as num?)?.toDouble() ?? 0.0,
      totalAccumulatedSavings:
          (json['totalAccumulatedSavings'] as num?)?.toDouble() ?? 0.0,
      currentMonthIncome:
          (json['currentMonthIncome'] as num?)?.toDouble() ?? 0.0,
      currentMonthExpenses:
          (json['currentMonthExpenses'] as num?)?.toDouble() ?? 0.0,
      savingsHistory: (json['savingsHistory'] as List<dynamic>?)
              ?.map((e) =>
                  MonthlySavingsHistory.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      recentTransactions: (json['recentTransactions'] as List<dynamic>?)
              ?.map((e) =>
                  SavingsTransaction.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  factory SavingsSummary.empty() {
    return SavingsSummary(
      totalSavingsBalance: 0,
      totalDeposits: 0,
      totalWithdrawals: 0,
      periodDeposits: 0,
      periodWithdrawals: 0,
      periodNetSavings: 0,
      monthlySavings: 0,
      yearlySavings: 0,
      savingsPercentage: 0,
      totalAccumulatedSavings: 0,
      currentMonthIncome: 0,
      currentMonthExpenses: 0,
      savingsHistory: [],
      recentTransactions: [],
    );
  }
}
