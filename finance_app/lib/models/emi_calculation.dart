class AmortizationScheduleItem {
  final int monthNumber;
  final double emi;
  final double principalPaid;
  final double interestPaid;
  final double remainingBalance;

  AmortizationScheduleItem({
    required this.monthNumber,
    required this.emi,
    required this.principalPaid,
    required this.interestPaid,
    required this.remainingBalance,
  });

  factory AmortizationScheduleItem.fromJson(Map<String, dynamic> json) {
    return AmortizationScheduleItem(
      monthNumber: json['monthNumber'] as int? ?? 0,
      emi: (json['emi'] as num?)?.toDouble() ?? 0.0,
      principalPaid: (json['principalPaid'] as num?)?.toDouble() ?? 0.0,
      interestPaid: (json['interestPaid'] as num?)?.toDouble() ?? 0.0,
      remainingBalance: (json['remainingBalance'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class EmiCalculationResult {
  final double loanAmount;
  final double annualInterestRate;
  final int tenureMonths;
  final double monthlyEmi;
  final double totalInterest;
  final double totalRepayment;
  final List<AmortizationScheduleItem> amortizationSchedule;

  EmiCalculationResult({
    required this.loanAmount,
    required this.annualInterestRate,
    required this.tenureMonths,
    required this.monthlyEmi,
    required this.totalInterest,
    required this.totalRepayment,
    required this.amortizationSchedule,
  });

  factory EmiCalculationResult.fromJson(Map<String, dynamic> json) {
    return EmiCalculationResult(
      loanAmount: (json['loanAmount'] as num?)?.toDouble() ?? 0.0,
      annualInterestRate:
          (json['annualInterestRate'] as num?)?.toDouble() ?? 0.0,
      tenureMonths: json['tenureMonths'] as int? ?? 0,
      monthlyEmi: (json['monthlyEmi'] as num?)?.toDouble() ?? 0.0,
      totalInterest: (json['totalInterest'] as num?)?.toDouble() ?? 0.0,
      totalRepayment: (json['totalRepayment'] as num?)?.toDouble() ?? 0.0,
      amortizationSchedule: (json['amortizationSchedule'] as List<dynamic>?)
              ?.map((e) =>
                  AmortizationScheduleItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

