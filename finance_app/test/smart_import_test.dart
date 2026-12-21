import 'package:flutter_test/flutter_test.dart';
import 'package:finance_app/models/bank_account.dart';
import 'package:finance_app/models/imported_transaction.dart';
import 'package:finance_app/models/statement_import_batch.dart';
import 'package:finance_app/models/user_merchant_rule.dart';

void main() {
  group('Smart Bank Import & Categorization Tests', () {
    test('BankAccount model serializes and deserializes correctly', () {
      final json = {
        'id': 1,
        'userId': 1,
        'bankName': 'HDFC Bank',
        'accountNickname': 'Salary Account',
        'accountType': 'Savings',
        'maskedAccountNumber': '•••• 4321',
        'openingBalance': 10000.0,
        'currentBalance': 50000.0,
        'isActive': true,
        'isDefault': true,
        'createdAt': '2026-11-19T10:00:00Z',
      };

      final account = BankAccount.fromJson(json);
      expect(account.id, 1);
      expect(account.bankName, 'HDFC Bank');
      expect(account.accountNickname, 'Salary Account');
      expect(account.currentBalance, 50000.0);
      expect(account.isDefault, true);

      final outJson = account.toJson();
      expect(outJson['bankName'], 'HDFC Bank');
      expect(outJson['accountType'], 'Savings');
    });

    test('UserMerchantRule model holds pattern and assignment correctly', () {
      final json = {
        'id': 10,
        'userId': 1,
        'merchantPattern': 'SWIGGY',
        'matchType': 'Contains',
        'assignedCategory': 'Food & Dining',
        'assignedType': 'Expense',
        'isActive': true,
        'createdAt': '2026-11-19T10:00:00Z',
      };

      final rule = UserMerchantRule.fromJson(json);
      expect(rule.id, 10);
      expect(rule.merchantPattern, 'SWIGGY');
      expect(rule.assignedCategory, 'Food & Dining');
      expect(rule.assignedType, 'Expense');
      expect(rule.isActive, true);
    });

    test('ImportedTransaction correctly parses Indian banking fields and detects direction', () {
      final expenseJson = {
        'id': 101,
        'batchId': 5,
        'transactionDate': '2026-11-15T00:00:00Z',
        'rawDescription': 'UPI/432109876543/SWIGGY/PAYTM',
        'cleanMerchantName': 'Swiggy',
        'referenceNumber': '432109876543',
        'paymentMethod': 'UPI',
        'debitAmount': 420.50,
        'creditAmount': 0.0,
        'balanceAfter': 18500.00,
        'direction': 'Debit',
        'suggestedType': 'Expense',
        'suggestedCategory': 'Food & Dining',
        'suggestedSubcategory': 'Restaurants',
        'confidenceScore': 0.95,
        'reviewStatus': 'HighConfidence',
        'isDuplicate': false,
        'isSelected': true,
      };

      final txn = ImportedTransaction.fromJson(expenseJson);
      expect(txn.id, 101);
      expect(txn.cleanMerchantName, 'Swiggy');
      expect(txn.amount, 420.50);
      expect(txn.isExpense, true);
      expect(txn.isIncome, false);
      expect(txn.isSelected, true);
      expect(txn.isDuplicate, false);
      expect(txn.reviewStatus, 'HighConfidence');
    });

    test('ImportedTransaction correctly handles Salary credit without misclassifying', () {
      final incomeJson = {
        'id': 102,
        'batchId': 5,
        'transactionDate': '2026-11-01T00:00:00Z',
        'rawDescription': 'SALARY CREDIT FOR OCT 2026',
        'cleanMerchantName': 'Employer',
        'referenceNumber': 'CMS987654321',
        'paymentMethod': 'NEFT',
        'debitAmount': 0.0,
        'creditAmount': 75000.00,
        'balanceAfter': 93500.00,
        'direction': 'Credit',
        'suggestedType': 'Income',
        'suggestedCategory': 'Salary',
        'confidenceScore': 0.98,
        'reviewStatus': 'HighConfidence',
        'isDuplicate': false,
        'isSelected': true,
      };

      final txn = ImportedTransaction.fromJson(incomeJson);
      expect(txn.isIncome, true);
      expect(txn.isExpense, false);
      expect(txn.amount, 75000.00);
      expect(txn.suggestedType, 'Income');
      expect(txn.suggestedCategory, 'Salary');
    });

    test('ImportedTransaction correctly handles Internal Transfer and Refund isolation', () {
      final transferJson = {
        'id': 103,
        'batchId': 5,
        'transactionDate': '2026-11-05T00:00:00Z',
        'rawDescription': 'TRANSFER TO OWN A/C 9876',
        'cleanMerchantName': 'Self Transfer',
        'referenceNumber': 'IMPS112233',
        'paymentMethod': 'IMPS',
        'debitAmount': 5000.00,
        'creditAmount': 0.0,
        'balanceAfter': 88500.00,
        'direction': 'Debit',
        'suggestedType': 'Internal Transfer',
        'suggestedCategory': 'Transfers',
        'confidenceScore': 0.90,
        'reviewStatus': 'HighConfidence',
        'isDuplicate': false,
        'isSelected': true,
      };

      final refundJson = {
        'id': 104,
        'batchId': 5,
        'transactionDate': '2026-11-08T00:00:00Z',
        'rawDescription': 'REFUND AMAZON PAY REF123',
        'cleanMerchantName': 'Amazon',
        'referenceNumber': 'REF123',
        'paymentMethod': 'UPI',
        'debitAmount': 0.0,
        'creditAmount': 1299.00,
        'balanceAfter': 89799.00,
        'direction': 'Credit',
        'suggestedType': 'Refund',
        'suggestedCategory': 'Refunds',
        'confidenceScore': 0.95,
        'reviewStatus': 'HighConfidence',
        'isDuplicate': false,
        'isSelected': true,
      };

      final transferTxn = ImportedTransaction.fromJson(transferJson);
      final refundTxn = ImportedTransaction.fromJson(refundJson);

      expect(transferTxn.suggestedType, 'Internal Transfer');
      expect(refundTxn.suggestedType, 'Refund');
      // Transfers and refunds are distinguished from standard Income/Expenses
      expect(transferTxn.suggestedType != 'Expense', true);
      expect(refundTxn.suggestedType != 'Income', true);
    });

    test('StatementImportBatch aggregates extracted transaction metrics correctly', () {
      final batchJson = {
        'batchId': 1,
        'fileName': 'HDFC_Statement_Nov2026.csv',
        'fileFormat': 'CSV',
        'uploadedAt': '2026-11-19T10:00:00Z',
        'bankAccountId': 1,
        'bankName': 'HDFC Bank',
        'totalRecords': 4,
        'needsReviewCount': 0,
        'highConfidenceCount': 4,
        'duplicateCount': 0,
        'totalDebits': 5420.50,
        'totalCredits': 76299.00,
        'status': 'ReadyForReview',
        'transactions': [
          {
            'id': 1,
            'batchId': 1,
            'transactionDate': '2026-11-15T00:00:00Z',
            'rawDescription': 'SWIGGY',
            'cleanMerchantName': 'Swiggy',
            'direction': 'Debit',
            'debitAmount': 420.50,
            'creditAmount': 0.0,
            'suggestedType': 'Expense',
            'suggestedCategory': 'Food & Dining',
            'confidenceScore': 0.95,
            'reviewStatus': 'HighConfidence',
            'isDuplicate': false,
            'isSelected': true,
          },
          {
            'id': 2,
            'batchId': 1,
            'transactionDate': '2026-11-01T00:00:00Z',
            'rawDescription': 'SALARY',
            'cleanMerchantName': 'Employer',
            'direction': 'Credit',
            'debitAmount': 0.0,
            'creditAmount': 75000.0,
            'suggestedType': 'Income',
            'suggestedCategory': 'Salary',
            'confidenceScore': 0.98,
            'reviewStatus': 'HighConfidence',
            'isDuplicate': false,
            'isSelected': true,
          }
        ]
      };

      final batch = StatementImportBatch.fromJson(batchJson);
      expect(batch.batchId, 1);
      expect(batch.fileName, 'HDFC_Statement_Nov2026.csv');
      expect(batch.transactions.length, 2);
      expect(batch.totalDebits, 5420.50);
      expect(batch.totalCredits, 76299.00);
      expect(batch.status, 'ReadyForReview');
    });
  });
}
