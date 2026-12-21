class RecentTransaction {
  final int id;
  final String title;
  final String type; // Income or Expense
  final String categoryOrSource;
  final double amount;
  final DateTime date;
  final String? paymentMethod;

  RecentTransaction({
    required this.id,
    required this.title,
    required this.type,
    required this.categoryOrSource,
    required this.amount,
    required this.date,
    this.paymentMethod,
  });

  factory RecentTransaction.fromJson(Map<String, dynamic> json) {
    return RecentTransaction(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      type: json['type'] as String? ?? 'Expense',
      categoryOrSource: json['categoryOrSource'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      date: json['date'] != null
          ? DateTime.parse(json['date'] as String)
          : DateTime.now(),
      paymentMethod: json['paymentMethod'] as String?,
    );
  }
}

class MonthlyChartPoint {
  final String monthName;
  final int year;
  final int month;
  final double income;
  final double expense;
  final double savings;

  MonthlyChartPoint({
    required this.monthName,
    required this.year,
    required this.month,
    required this.income,
    required this.expense,
    required this.savings,
  });

  factory MonthlyChartPoint.fromJson(Map<String, dynamic> json) {
    return MonthlyChartPoint(
      monthName: json['monthName'] as String? ?? '',
      year: json['year'] as int? ?? 0,
      month: json['month'] as int? ?? 0,
      income: (json['income'] as num?)?.toDouble() ?? 0.0,
      expense: (json['expense'] as num?)?.toDouble() ?? 0.0,
      savings: (json['savings'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class CategoryExpense {
  final String category;
  final double amount;
  final double percentage;
  final int transactionCount;

  CategoryExpense({
    required this.category,
    required this.amount,
    required this.percentage,
    this.transactionCount = 0,
  });

  factory CategoryExpense.fromJson(Map<String, dynamic> json) {
    return CategoryExpense(
      category: json['category'] as String? ?? 'Other',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
      transactionCount: (json['transactionCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class BankSpendingBreakdown {
  final String bankName;
  final double totalSent;
  final double totalReceived;
  final double netFlow;
  final int transactionCount;

  BankSpendingBreakdown({
    required this.bankName,
    required this.totalSent,
    required this.totalReceived,
    required this.netFlow,
    required this.transactionCount,
  });

  factory BankSpendingBreakdown.fromJson(Map<String, dynamic> json) {
    return BankSpendingBreakdown(
      bankName: json['bankName'] as String? ?? 'Unknown Bank',
      totalSent: (json['totalSent'] as num?)?.toDouble() ?? 0.0,
      totalReceived: (json['totalReceived'] as num?)?.toDouble() ?? 0.0,
      netFlow: (json['netFlow'] as num?)?.toDouble() ?? 0.0,
      transactionCount: json['transactionCount'] as int? ?? 0,
    );
  }
}

class DashboardSummary {
  final double monthlyIncome;
  final double monthlyExpenses;
  final double monthlySavingsDeposits;
  final double monthlySavingsWithdrawals;
  final double remainingBalance;
  final double carriedForwardBalance;
  final String? previousMonthName;
  final double monthlyNetSavings;
  final double totalSavingsBalance;
  final double todayExpenses;
  final double monthlySavings;
  final double availableBalance;
  final double totalSavings;
  final double existingEmi;
  final double savingsPercentage;
  final List<RecentTransaction> recentTransactions;
  final List<MonthlyChartPoint> monthlyChart;
  final List<CategoryExpense> categoryBreakdown;
  final List<BankSpendingBreakdown> bankBreakdown;

  DashboardSummary({
    required this.monthlyIncome,
    required this.monthlyExpenses,
    this.monthlySavingsDeposits = 0.0,
    this.monthlySavingsWithdrawals = 0.0,
    required this.remainingBalance,
    this.carriedForwardBalance = 0.0,
    this.previousMonthName,
    this.monthlyNetSavings = 0.0,
    this.totalSavingsBalance = 0.0,
    this.todayExpenses = 0.0,
    required this.monthlySavings,
    required this.availableBalance,
    required this.totalSavings,
    this.existingEmi = 0.0,
    required this.savingsPercentage,
    required this.recentTransactions,
    required this.monthlyChart,
    this.categoryBreakdown = const [],
    this.bankBreakdown = const [],
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final mIncome = (json['monthlyIncome'] as num?)?.toDouble() ?? 0.0;
    final mExpenses = (json['monthlyExpenses'] as num?)?.toDouble() ?? 0.0;
    final mDeposits = (json['monthlySavingsDeposits'] as num?)?.toDouble() ?? 0.0;
    final mWithdrawals = (json['monthlySavingsWithdrawals'] as num?)?.toDouble() ?? 0.0;
    final cForward = (json['carriedForwardBalance'] as num?)?.toDouble() ?? 0.0;
    final netSavings = mIncome - mExpenses - mDeposits + mWithdrawals;
    final remBal = (json['remainingBalance'] as num?)?.toDouble() ?? (cForward + netSavings);

    return DashboardSummary(
      monthlyIncome: mIncome,
      monthlyExpenses: mExpenses,
      monthlySavingsDeposits: mDeposits,
      monthlySavingsWithdrawals: mWithdrawals,
      remainingBalance: remBal,
      carriedForwardBalance: cForward,
      previousMonthName: json['previousMonthName'] as String?,
      monthlyNetSavings: (json['monthlyNetSavings'] as num?)?.toDouble() ?? netSavings,
      totalSavingsBalance: (json['totalSavingsBalance'] as num?)?.toDouble() ?? 0.0,
      todayExpenses: (json['todayExpenses'] as num?)?.toDouble() ?? 0.0,
      monthlySavings: (json['monthlySavings'] as num?)?.toDouble() ?? 0.0,
      availableBalance: (json['availableBalance'] as num?)?.toDouble() ?? remBal,
      totalSavings: (json['totalSavings'] as num?)?.toDouble() ?? 0.0,
      existingEmi: (json['existingEmi'] as num?)?.toDouble() ?? 0.0,
      savingsPercentage: (json['savingsPercentage'] as num?)?.toDouble() ?? 0.0,
      recentTransactions: (json['recentTransactions'] as List<dynamic>?)
              ?.map((e) => RecentTransaction.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      monthlyChart: (json['monthlyChart'] as List<dynamic>?)
              ?.map((e) => MonthlyChartPoint.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      categoryBreakdown: (json['categoryBreakdown'] as List<dynamic>?)
              ?.map((e) => CategoryExpense.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      bankBreakdown: (json['bankBreakdown'] as List<dynamic>?)
              ?.map((e) => BankSpendingBreakdown.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  factory DashboardSummary.empty() {
    return DashboardSummary(
      monthlyIncome: 0,
      monthlyExpenses: 0,
      monthlySavingsDeposits: 0,
      monthlySavingsWithdrawals: 0,
      remainingBalance: 0,
      carriedForwardBalance: 0,
      previousMonthName: null,
      monthlyNetSavings: 0,
      totalSavingsBalance: 0,
      todayExpenses: 0,
      monthlySavings: 0,
      availableBalance: 0,
      totalSavings: 0,
      existingEmi: 0,
      savingsPercentage: 0,
      recentTransactions: [],
      monthlyChart: [],
      categoryBreakdown: [],
      bankBreakdown: [],
    );
  }
}
