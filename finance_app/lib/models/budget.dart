class BudgetItem {
  final int id;
  final String category;
  final double monthlyLimit;
  final int month;
  final int year;
  final double spent;
  final double remaining;
  final double utilizationPercentage;
  final bool isAlert80;
  final bool isExceeded;

  BudgetItem({
    this.id = 0,
    required this.category,
    required this.monthlyLimit,
    required this.month,
    required this.year,
    this.spent = 0.0,
    this.remaining = 0.0,
    this.utilizationPercentage = 0.0,
    this.isAlert80 = false,
    this.isExceeded = false,
  });

  factory BudgetItem.fromJson(Map<String, dynamic> json) {
    return BudgetItem(
      id: json['id'] as int? ?? 0,
      category: json['category'] as String? ?? 'Overall',
      monthlyLimit: (json['monthlyLimit'] as num?)?.toDouble() ?? 0.0,
      month: json['month'] as int? ?? DateTime.now().month,
      year: json['year'] as int? ?? DateTime.now().year,
      spent: (json['spent'] as num?)?.toDouble() ?? 0.0,
      remaining: (json['remaining'] as num?)?.toDouble() ?? 0.0,
      utilizationPercentage: (json['utilizationPercentage'] as num?)?.toDouble() ?? 0.0,
      isAlert80: json['isAlert80'] as bool? ?? false,
      isExceeded: json['isExceeded'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category,
      'monthlyLimit': monthlyLimit,
      'month': month,
      'year': year,
    };
  }
}

class BudgetSummary {
  final int month;
  final int year;
  final double totalBudget;
  final double totalSpent;
  final double totalRemaining;
  final double totalUtilizationPercentage;
  final bool isAlert80;
  final bool isExceeded;
  final List<BudgetItem> budgets;

  BudgetSummary({
    required this.month,
    required this.year,
    required this.totalBudget,
    required this.totalSpent,
    required this.totalRemaining,
    required this.totalUtilizationPercentage,
    required this.isAlert80,
    required this.isExceeded,
    required this.budgets,
  });

  factory BudgetSummary.fromJson(Map<String, dynamic> json) {
    final list = (json['budgets'] as List<dynamic>?)
            ?.map((e) => BudgetItem.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    return BudgetSummary(
      month: json['month'] as int? ?? DateTime.now().month,
      year: json['year'] as int? ?? DateTime.now().year,
      totalBudget: (json['totalBudget'] as num?)?.toDouble() ?? 0.0,
      totalSpent: (json['totalSpent'] as num?)?.toDouble() ?? 0.0,
      totalRemaining: (json['totalRemaining'] as num?)?.toDouble() ?? 0.0,
      totalUtilizationPercentage: (json['totalUtilizationPercentage'] as num?)?.toDouble() ?? 0.0,
      isAlert80: json['isAlert80'] as bool? ?? false,
      isExceeded: json['isExceeded'] as bool? ?? false,
      budgets: list,
    );
  }
}
