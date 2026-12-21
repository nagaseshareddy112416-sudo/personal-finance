class CategoryExpenseReport {
  final String category;
  final double totalAmount;
  final double percentage;
  final int transactionCount;

  CategoryExpenseReport({
    required this.category,
    required this.totalAmount,
    required this.percentage,
    required this.transactionCount,
  });

  factory CategoryExpenseReport.fromJson(Map<String, dynamic> json) {
    return CategoryExpenseReport(
      category: json['category'] as String? ?? 'Other',
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
      transactionCount: json['transactionCount'] as int? ?? 0,
    );
  }
}

class DailyExpenseReport {
  final DateTime date;
  final String dateFormatted;
  final double totalAmount;
  final int transactionCount;

  DailyExpenseReport({
    required this.date,
    required this.dateFormatted,
    required this.totalAmount,
    required this.transactionCount,
  });

  factory DailyExpenseReport.fromJson(Map<String, dynamic> json) {
    return DailyExpenseReport(
      date: json['date'] != null
          ? DateTime.parse(json['date'] as String)
          : DateTime.now(),
      dateFormatted: json['dateFormatted'] as String? ?? '',
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      transactionCount: json['transactionCount'] as int? ?? 0,
    );
  }
}

class MonthlyComparisonReport {
  final String monthName;
  final int year;
  final int month;
  final double income;
  final double expense;
  final double savings;

  MonthlyComparisonReport({
    required this.monthName,
    required this.year,
    required this.month,
    required this.income,
    required this.expense,
    required this.savings,
  });

  factory MonthlyComparisonReport.fromJson(Map<String, dynamic> json) {
    return MonthlyComparisonReport(
      monthName: json['monthName'] as String? ?? '',
      year: json['year'] as int? ?? 0,
      month: json['month'] as int? ?? 0,
      income: (json['income'] as num?)?.toDouble() ?? 0.0,
      expense: (json['expense'] as num?)?.toDouble() ?? 0.0,
      savings: (json['savings'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class ReportsSummary {
  final double totalIncome;
  final double totalExpenses;
  final double netSavings;
  final List<CategoryExpenseReport> categoryExpenses;
  final List<DailyExpenseReport> dailyExpenses;
  final List<MonthlyComparisonReport> monthlyComparison;

  ReportsSummary({
    required this.totalIncome,
    required this.totalExpenses,
    required this.netSavings,
    required this.categoryExpenses,
    required this.dailyExpenses,
    required this.monthlyComparison,
  });

  factory ReportsSummary.fromJson(Map<String, dynamic> json) {
    return ReportsSummary(
      totalIncome: (json['totalIncome'] as num?)?.toDouble() ?? 0.0,
      totalExpenses: (json['totalExpenses'] as num?)?.toDouble() ?? 0.0,
      netSavings: (json['netSavings'] as num?)?.toDouble() ?? 0.0,
      categoryExpenses: (json['categoryExpenses'] as List<dynamic>?)
              ?.map((e) =>
                  CategoryExpenseReport.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      dailyExpenses: (json['dailyExpenses'] as List<dynamic>?)
              ?.map((e) =>
                  DailyExpenseReport.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      monthlyComparison: (json['monthlyComparison'] as List<dynamic>?)
              ?.map((e) =>
                  MonthlyComparisonReport.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  factory ReportsSummary.empty() {
    return ReportsSummary(
      totalIncome: 0,
      totalExpenses: 0,
      netSavings: 0,
      categoryExpenses: [],
      dailyExpenses: [],
      monthlyComparison: [],
    );
  }
}

