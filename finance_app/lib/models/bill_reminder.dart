class BillReminder {
  final int id;
  final String title;
  final String category;
  final double amount;
  final int dueDay;
  final DateTime? dueDate;
  final String? reminderTime;
  final bool isActive;
  final String? notes;

  BillReminder({
    this.id = 0,
    required this.title,
    required this.category,
    required this.amount,
    required this.dueDay,
    this.dueDate,
    this.reminderTime = '09:00',
    this.isActive = true,
    this.notes,
  });

  factory BillReminder.fromJson(Map<String, dynamic> json) {
    return BillReminder(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      category: json['category'] as String? ?? 'General',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      dueDay: json['dueDay'] as int? ?? 1,
      dueDate: json['dueDate'] != null
          ? DateTime.tryParse(json['dueDate'].toString())
          : null,
      reminderTime: json['reminderTime'] as String? ?? '09:00',
      isActive: json['isActive'] as bool? ?? true,
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'amount': amount,
      'dueDay': dueDay,
      if (dueDate != null) 'dueDate': dueDate!.toIso8601String(),
      'reminderTime': reminderTime,
      'isActive': isActive,
      if (notes != null) 'notes': notes,
    };
  }

  BillReminder copyWith({
    int? id,
    String? title,
    String? category,
    double? amount,
    int? dueDay,
    DateTime? dueDate,
    String? reminderTime,
    bool? isActive,
    String? notes,
  }) {
    return BillReminder(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      dueDay: dueDay ?? this.dueDay,
      dueDate: dueDate ?? this.dueDate,
      reminderTime: reminderTime ?? this.reminderTime,
      isActive: isActive ?? this.isActive,
      notes: notes ?? this.notes,
    );
  }
}
