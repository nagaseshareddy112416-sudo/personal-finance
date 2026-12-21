import 'imported_transaction.dart';

class StatementImportBatch {
  final int batchId;
  final String fileName;
  final String bankName;
  final String fileFormat;
  final int fileSize;
  final int totalRecords;
  final int needsReviewCount;
  final int highConfidenceCount;
  final int duplicateCount;
  final double totalDebits;
  final double totalCredits;
  final String status;
  final DateTime uploadedAt;
  final int associatedExpensesCount;
  final int associatedIncomesCount;
  final List<ImportedTransaction> transactions;

  StatementImportBatch({
    required this.batchId,
    required this.fileName,
    this.bankName = 'Bank Statement',
    required this.fileFormat,
    required this.fileSize,
    required this.totalRecords,
    required this.needsReviewCount,
    required this.highConfidenceCount,
    required this.duplicateCount,
    required this.totalDebits,
    required this.totalCredits,
    required this.status,
    required this.uploadedAt,
    this.associatedExpensesCount = 0,
    this.associatedIncomesCount = 0,
    this.transactions = const [],
  });

  factory StatementImportBatch.fromJson(Map<String, dynamic> json) {
    var rawTxns = json['transactions'] as List<dynamic>? ?? [];
    return StatementImportBatch(
      batchId: json['batchId'] as int? ?? json['id'] as int? ?? 0,
      fileName: json['fileName'] as String? ?? 'Statement',
      bankName: json['bankName'] as String? ?? 'Bank Statement',
      fileFormat: json['fileFormat'] as String? ?? 'CSV',
      fileSize: json['fileSize'] as int? ?? 0,
      totalRecords: json['totalRecords'] as int? ?? 0,
      needsReviewCount: json['needsReviewCount'] as int? ?? 0,
      highConfidenceCount: json['highConfidenceCount'] as int? ?? 0,
      duplicateCount: json['duplicateCount'] as int? ?? 0,
      totalDebits: (json['totalDebits'] as num?)?.toDouble() ?? 0.0,
      totalCredits: (json['totalCredits'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? 'ReadyForReview',
      uploadedAt: json['uploadedAt'] != null
          ? DateTime.tryParse(json['uploadedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      associatedExpensesCount: json['associatedExpensesCount'] as int? ?? 0,
      associatedIncomesCount: json['associatedIncomesCount'] as int? ?? 0,
      transactions: rawTxns
          .map((e) => ImportedTransaction.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
