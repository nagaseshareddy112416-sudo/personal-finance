class PurchasePlan {
  final int id;
  final String itemType;
  final String itemName;
  final double targetAmount;
  final double downPaymentPercentage;
  final double downPaymentAmount;
  final int targetMonths;
  final double monthlySavingsRequired;
  final double estimatedLoanAmount;
  final int loanTenureYears;
  final double annualInterestRate;
  final double estimatedEmi;

  PurchasePlan({
    this.id = 0,
    required this.itemType,
    required this.itemName,
    required this.targetAmount,
    required this.downPaymentPercentage,
    required this.downPaymentAmount,
    required this.targetMonths,
    required this.monthlySavingsRequired,
    required this.estimatedLoanAmount,
    required this.loanTenureYears,
    required this.annualInterestRate,
    required this.estimatedEmi,
  });

  factory PurchasePlan.fromJson(Map<String, dynamic> json) {
    return PurchasePlan(
      id: json['id'] as int? ?? 0,
      itemType: json['itemType'] as String? ?? 'Bike',
      itemName: json['itemName'] as String? ?? '',
      targetAmount: (json['targetAmount'] as num?)?.toDouble() ?? 0.0,
      downPaymentPercentage: (json['downPaymentPercentage'] as num?)?.toDouble() ?? 20.0,
      downPaymentAmount: (json['downPaymentAmount'] as num?)?.toDouble() ?? 0.0,
      targetMonths: json['targetMonths'] as int? ?? 12,
      monthlySavingsRequired: (json['monthlySavingsRequired'] as num?)?.toDouble() ?? 0.0,
      estimatedLoanAmount: (json['estimatedLoanAmount'] as num?)?.toDouble() ?? 0.0,
      loanTenureYears: json['loanTenureYears'] as int? ?? 5,
      annualInterestRate: (json['annualInterestRate'] as num?)?.toDouble() ?? 9.5,
      estimatedEmi: (json['estimatedEmi'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'itemType': itemType,
      'itemName': itemName,
      'targetAmount': targetAmount,
      'downPaymentPercentage': downPaymentPercentage,
      'downPaymentAmount': downPaymentAmount,
      'targetMonths': targetMonths,
      'monthlySavingsRequired': monthlySavingsRequired,
      'estimatedLoanAmount': estimatedLoanAmount,
      'loanTenureYears': loanTenureYears,
      'annualInterestRate': annualInterestRate,
      'estimatedEmi': estimatedEmi,
    };
  }
}

