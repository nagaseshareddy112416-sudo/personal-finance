class BankAccount {
  final int id;
  final int userId;
  final String bankName;
  final String accountNickname;
  final String accountType;
  final String? maskedAccountNumber;
  final double openingBalance;
  final double currentBalance;
  final bool isActive;
  final bool isDefault;
  final DateTime createdAt;

  BankAccount({
    required this.id,
    required this.userId,
    required this.bankName,
    required this.accountNickname,
    required this.accountType,
    this.maskedAccountNumber,
    required this.openingBalance,
    required this.currentBalance,
    required this.isActive,
    this.isDefault = false,
    required this.createdAt,
  });

  factory BankAccount.fromJson(Map<String, dynamic> json) {
    return BankAccount(
      id: json['id'] as int? ?? 0,
      userId: json['userId'] as int? ?? 1,
      bankName: json['bankName'] as String? ?? 'Bank',
      accountNickname: json['accountNickname'] as String? ?? 'Account',
      accountType: json['accountType'] as String? ?? 'Savings',
      maskedAccountNumber: json['maskedAccountNumber'] as String?,
      openingBalance: (json['openingBalance'] as num?)?.toDouble() ?? 0.0,
      currentBalance: (json['currentBalance'] as num?)?.toDouble() ?? 0.0,
      isActive: json['isActive'] as bool? ?? true,
      isDefault: json['isDefault'] as bool? ?? json['isActive'] as bool? ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'bankName': bankName,
        'accountNickname': accountNickname,
        'accountType': accountType,
        'maskedAccountNumber': maskedAccountNumber,
        'openingBalance': openingBalance,
        'currentBalance': currentBalance,
        'isActive': isActive,
        'isDefault': isDefault,
      };
}
