class Expense {
  final int id;
  final int? userId;
  final String name;
  final String category;
  final String? subCategory;
  final double amount;
  final DateTime date;
  final String paymentMethod;
  final String? notes;

  Expense({
    this.id = 0,
    this.userId,
    required this.name,
    required this.category,
    this.subCategory,
    required this.amount,
    required this.date,
    this.paymentMethod = 'UPI',
    this.notes,
  });

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['id'] as int? ?? 0,
      userId: json['userId'] as int?,
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? 'Other Expenses',
      subCategory: json['subCategory'] as String?,
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      date: json['date'] != null
          ? DateTime.parse(json['date'] as String)
          : DateTime.now(),
      paymentMethod: json['paymentMethod'] as String? ?? 'UPI',
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (userId != null) 'userId': userId,
      'name': name,
      'category': category,
      if (subCategory != null) 'subCategory': subCategory,
      'amount': amount,
      'date': date.toIso8601String(),
      'paymentMethod': paymentMethod,
      'notes': notes,
    };
  }

  Expense copyWith({
    int? id,
    int? userId,
    String? name,
    String? category,
    String? subCategory,
    double? amount,
    DateTime? date,
    String? paymentMethod,
    String? notes,
  }) {
    return Expense(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      category: category ?? this.category,
      subCategory: subCategory ?? this.subCategory,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
    );
  }
}
