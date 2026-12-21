class UserMerchantRule {
  final int id;
  final int userId;
  final String merchantPattern;
  final String matchType;
  final String assignedCategory;
  final String assignedType;
  final bool isActive;
  final DateTime createdAt;

  UserMerchantRule({
    required this.id,
    required this.userId,
    required this.merchantPattern,
    required this.matchType,
    required this.assignedCategory,
    required this.assignedType,
    required this.isActive,
    required this.createdAt,
  });

  factory UserMerchantRule.fromJson(Map<String, dynamic> json) {
    return UserMerchantRule(
      id: json['id'] as int? ?? 0,
      userId: json['userId'] as int? ?? 1,
      merchantPattern: json['merchantPattern'] as String? ?? '',
      matchType: json['matchType'] as String? ?? 'Contains',
      assignedCategory: json['assignedCategory'] as String? ?? 'Other',
      assignedType: json['assignedType'] as String? ?? 'Expense',
      isActive: json['isActive'] as bool? ?? true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'merchantPattern': merchantPattern,
        'matchType': matchType,
        'assignedCategory': assignedCategory,
        'assignedType': assignedType,
        'isActive': isActive,
      };
}
