class ImportedTransaction {
  final int id;
  final int batchId;
  final DateTime transactionDate;
  final String rawDescription;
  String cleanMerchantName;
  final String? referenceNumber;
  final String? upiOrUtr;
  double debitAmount;
  double creditAmount;
  final double? balance;
  final String direction;
  String suggestedType;
  String suggestedCategory;
  String? subCategory;
  final double confidenceScore;
  final String categorizationSource;
  String reviewStatus;
  final bool isDuplicate;
  final String? paymentMethod;
  String? userNotes;
  bool isSelected;

  ImportedTransaction({
    required this.id,
    required this.batchId,
    required this.transactionDate,
    required this.rawDescription,
    required this.cleanMerchantName,
    this.referenceNumber,
    this.upiOrUtr,
    required this.debitAmount,
    required this.creditAmount,
    this.balance,
    required this.direction,
    required this.suggestedType,
    required this.suggestedCategory,
    this.subCategory,
    required this.confidenceScore,
    required this.categorizationSource,
    required this.reviewStatus,
    required this.isDuplicate,
    this.paymentMethod,
    this.userNotes,
    this.isSelected = true,
  });

  factory ImportedTransaction.fromJson(Map<String, dynamic> json) {
    return ImportedTransaction(
      id: json['id'] as int? ?? 0,
      batchId: json['batchId'] as int? ?? 0,
      transactionDate: json['transactionDate'] != null
          ? DateTime.tryParse(json['transactionDate'] as String) ?? DateTime.now()
          : DateTime.now(),
      rawDescription: json['rawDescription'] as String? ?? '',
      cleanMerchantName: json['cleanMerchantName'] as String? ?? 'Merchant',
      referenceNumber: json['referenceNumber'] as String?,
      upiOrUtr: json['upiOrUtr'] as String?,
      debitAmount: (json['debitAmount'] as num?)?.toDouble() ?? 0.0,
      creditAmount: (json['creditAmount'] as num?)?.toDouble() ?? 0.0,
      balance: (json['balance'] as num?)?.toDouble(),
      direction: json['direction'] as String? ?? 'Debit',
      suggestedType: json['suggestedType'] as String? ?? 'Expense',
      suggestedCategory: json['suggestedCategory'] as String? ?? 'Other Expenses',
      subCategory: json['subCategory'] as String?,
      confidenceScore: (json['confidenceScore'] as num?)?.toDouble() ?? 1.0,
      categorizationSource: json['categorizationSource'] as String? ?? 'MerchantMatch',
      reviewStatus: json['reviewStatus'] as String? ?? 'HighConfidence',
      isDuplicate: json['isDuplicate'] as bool? ?? false,
      paymentMethod: json['paymentMethod'] as String? ?? 'UPI',
      userNotes: json['userNotes'] as String?,
      isSelected: json['isSelected'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'batchId': batchId,
        'transactionDate': transactionDate.toIso8601String(),
        'rawDescription': rawDescription,
        'cleanMerchantName': cleanMerchantName,
        'referenceNumber': referenceNumber,
        'upiOrUtr': upiOrUtr,
        'debitAmount': debitAmount,
        'creditAmount': creditAmount,
        'balance': balance,
        'direction': direction,
        'suggestedType': suggestedType,
        'suggestedCategory': suggestedCategory,
        'subCategory': subCategory,
        'confidenceScore': confidenceScore,
        'categorizationSource': categorizationSource,
        'reviewStatus': reviewStatus,
        'isDuplicate': isDuplicate,
        'paymentMethod': paymentMethod,
        'userNotes': userNotes,
        'isSelected': isSelected,
      };

  double get amount => creditAmount > 0 ? creditAmount : debitAmount;
  bool get isIncome => suggestedType == 'Income' || direction == 'Credit';
  bool get isExpense => suggestedType == 'Expense' || direction == 'Debit';
}
