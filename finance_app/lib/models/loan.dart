class Loan {
  final int id;
  final String title;
  final double principalAmount;
  final double annualInterestRate;
  final int tenureMonths;
  final double monthlyEmi;
  final double totalInterest;
  final double totalRepayment;
  final DateTime startDate;
  final bool isActive;

  Loan({
    this.id = 0,
    required this.title,
    required this.principalAmount,
    required this.annualInterestRate,
    required this.tenureMonths,
    required this.monthlyEmi,
    required this.totalInterest,
    required this.totalRepayment,
    required this.startDate,
    this.isActive = true,
  });

  factory Loan.fromJson(Map<String, dynamic> json) {
    return Loan(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      principalAmount: (json['principalAmount'] as num?)?.toDouble() ?? 0.0,
      annualInterestRate: (json['annualInterestRate'] as num?)?.toDouble() ?? 0.0,
      tenureMonths: json['tenureMonths'] as int? ?? 0,
      monthlyEmi: (json['monthlyEmi'] as num?)?.toDouble() ?? 0.0,
      totalInterest: (json['totalInterest'] as num?)?.toDouble() ?? 0.0,
      totalRepayment: (json['totalRepayment'] as num?)?.toDouble() ?? 0.0,
      startDate: json['startDate'] != null
          ? DateTime.parse(json['startDate'] as String)
          : DateTime.now(),
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'principalAmount': principalAmount,
      'annualInterestRate': annualInterestRate,
      'tenureMonths': tenureMonths,
      'monthlyEmi': monthlyEmi,
      'totalInterest': totalInterest,
      'totalRepayment': totalRepayment,
      'startDate': startDate.toIso8601String(),
      'isActive': isActive,
    };
  }
}

