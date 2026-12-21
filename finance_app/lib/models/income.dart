class Income {
  final int id;
  final int? userId;
  final String source;
  final double amount;
  final DateTime date;
  final String paymentMethod;
  final String? description;
  final String? notes;

  Income({
    this.id = 0,
    this.userId,
    required this.source,
    required this.amount,
    required this.date,
    this.paymentMethod = 'Bank Transfer',
    this.description,
    this.notes,
  });

  factory Income.fromJson(Map<String, dynamic> json) {
    return Income(
      id: json['id'] as int? ?? 0,
      userId: json['userId'] as int?,
      source: json['source'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      date: json['date'] != null
          ? DateTime.parse(json['date'] as String)
          : DateTime.now(),
      paymentMethod: json['paymentMethod'] as String? ?? 'Bank Transfer',
      description: json['description'] as String?,
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (userId != null) 'userId': userId,
      'source': source,
      'amount': amount,
      'date': date.toIso8601String(),
      'paymentMethod': paymentMethod,
      'description': description,
      'notes': notes,
    };
  }

  Income copyWith({
    int? id,
    int? userId,
    String? source,
    double? amount,
    DateTime? date,
    String? paymentMethod,
    String? description,
    String? notes,
  }) {
    return Income(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      source: source ?? this.source,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      description: description ?? this.description,
      notes: notes ?? this.notes,
    );
  }
}
