class SavingsTransaction {
  final int id;
  final int userId;
  final int? savingsGoalId;
  final String type; // "Deposit" or "Withdrawal"
  final double amount;
  final DateTime date;
  final String? description;
  final String? accountOrGoalName;
  final String? notes;
  final DateTime createdAt;

  SavingsTransaction({
    required this.id,
    this.userId = 0,
    this.savingsGoalId,
    required this.type,
    required this.amount,
    required this.date,
    this.description,
    this.accountOrGoalName,
    this.notes,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isDeposit => type.toLowerCase() == 'deposit';
  bool get isWithdrawal => type.toLowerCase() == 'withdrawal';

  factory SavingsTransaction.fromJson(Map<String, dynamic> json) {
    return SavingsTransaction(
      id: json['id'] as int? ?? 0,
      userId: json['userId'] as int? ?? 0,
      savingsGoalId: json['savingsGoalId'] as int?,
      type: json['type'] as String? ?? 'Deposit',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      date: json['date'] != null
          ? DateTime.parse(json['date'] as String)
          : DateTime.now(),
      description: json['description'] as String?,
      accountOrGoalName: json['accountOrGoalName'] as String?,
      notes: json['notes'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id > 0) 'id': id,
      'savingsGoalId': savingsGoalId,
      'type': type,
      'amount': amount,
      'date': date.toIso8601String(),
      if (description != null) 'description': description,
      if (accountOrGoalName != null) 'accountOrGoalName': accountOrGoalName,
      if (notes != null) 'notes': notes,
    };
  }

  SavingsTransaction copyWith({
    int? id,
    int? userId,
    int? savingsGoalId,
    String? type,
    double? amount,
    DateTime? date,
    String? description,
    String? accountOrGoalName,
    String? notes,
    DateTime? createdAt,
  }) {
    return SavingsTransaction(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      savingsGoalId: savingsGoalId ?? this.savingsGoalId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      description: description ?? this.description,
      accountOrGoalName: accountOrGoalName ?? this.accountOrGoalName,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
