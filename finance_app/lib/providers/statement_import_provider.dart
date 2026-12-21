import 'package:flutter/material.dart';
import '../models/bank_account.dart';
import '../models/imported_transaction.dart';
import '../models/statement_import_batch.dart';
import '../models/user_merchant_rule.dart';
import '../services/api_service.dart';

class StatementImportProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  StatementImportBatch? _currentBatch;
  StatementImportBatch? get currentBatch => _currentBatch;

  List<ImportedTransaction> _transactions = [];
  List<ImportedTransaction> get transactions => _transactions;

  List<BankAccount> _bankAccounts = [];
  List<BankAccount> get bankAccounts => _bankAccounts;

  BankAccount? _selectedAccount;
  BankAccount? get selectedAccount => _selectedAccount;

  List<StatementImportBatch> _history = [];
  List<StatementImportBatch> get history => _history;

  List<UserMerchantRule> _userRules = [];
  List<UserMerchantRule> get userRules => _userRules;

  // Filter tab: 'All', 'Income', 'Expenses', 'Transfers', 'Refunds', 'NeedsReview', 'Duplicates'
  String _activeFilter = 'All';
  String get activeFilter => _activeFilter;

  // Learned rules to submit with confirmation
  final List<Map<String, dynamic>> _newRulesToLearn = [];
  List<Map<String, dynamic>> get newRulesToLearn => _newRulesToLearn;

  /// Resets all statement import state to fresh defaults (called on logout/account switch)
  void clear() {
    _currentBatch = null;
    _transactions = [];
    _bankAccounts = [];
    _selectedAccount = null;
    _history = [];
    _userRules = [];
    _newRulesToLearn.clear();
    _activeFilter = 'All';
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void setActiveFilter(String filter) {
    _activeFilter = filter;
    notifyListeners();
  }

  void setSelectedAccount(BankAccount? account) {
    _selectedAccount = account;
    notifyListeners();
  }

  List<ImportedTransaction> get filteredTransactions {
    return _transactions.where((t) {
      switch (_activeFilter) {
        case 'Income':
          return t.suggestedType == 'Income' || t.suggestedType == 'Money Received' || (t.direction == 'Credit' && t.suggestedType != 'Refund' && t.suggestedType != 'Internal Transfer');
        case 'Expenses':
          return t.suggestedType == 'Expense' || t.suggestedType == 'Cash Withdrawal' || t.suggestedType == 'Loan Payment' || (t.direction == 'Debit' && t.suggestedType != 'Internal Transfer');
        case 'MoneyReceived':
        case 'Money Received':
          return t.suggestedType == 'Money Received' || t.suggestedCategory.contains('Money Received');
        case 'PersonalTransfers':
        case 'Personal Transfers':
          return t.suggestedType == 'Personal Transfer' || t.suggestedCategory.contains('Personal Transfer') || t.suggestedCategory.contains('Friend') || t.suggestedCategory.contains('Relatives');
        case 'Transfers':
          return t.suggestedType == 'Internal Transfer';
        case 'Refunds':
          return t.suggestedType == 'Refund';
        case 'NeedsReview':
          return t.reviewStatus == 'NeedsReview' || t.reviewStatus == 'Unknown' || t.suggestedType == 'Needs Review' || t.confidenceScore < 0.60;
        case 'Duplicates':
          return t.isDuplicate;
        default:
          return true;
      }
    }).toList();
  }

  // --- Financial calculation metrics for review bottom bar ---
  int get selectedCount => _transactions.where((t) => t.isSelected).length;

  double get selectedIncomeTotal => _transactions
      .where((t) => t.isSelected && (t.suggestedType == 'Income' || t.suggestedType == 'Money Received' || (t.direction == 'Credit' && t.suggestedType != 'Refund' && t.suggestedType != 'Internal Transfer')))
      .fold(0.0, (sum, t) => sum + (t.creditAmount > 0 ? t.creditAmount : (t.debitAmount > 0 ? t.debitAmount : t.amount)));

  double get selectedExpenseTotal => _transactions
      .where((t) => t.isSelected && (t.suggestedType == 'Expense' || t.suggestedType == 'Cash Withdrawal' || t.suggestedType == 'Loan Payment' || (t.direction == 'Debit' && t.suggestedType != 'Internal Transfer')))
      .fold(0.0, (sum, t) => sum + (t.debitAmount > 0 ? t.debitAmount : (t.creditAmount > 0 ? t.creditAmount : t.amount)));

  double get selectedTransfersTotal => _transactions
      .where((t) => t.isSelected && t.suggestedType == 'Internal Transfer')
      .fold(0.0, (sum, t) => sum + (t.debitAmount > 0 ? t.debitAmount : (t.creditAmount > 0 ? t.creditAmount : t.amount)));

  double get selectedRefundsTotal => _transactions
      .where((t) => t.isSelected && t.suggestedType == 'Refund')
      .fold(0.0, (sum, t) => sum + (t.creditAmount > 0 ? t.creditAmount : (t.debitAmount > 0 ? t.debitAmount : t.amount)));

  // --- Load Initial Data ---
  Future<void> loadInitialData() async {
    _isLoading = true;
    notifyListeners();

    try {
      final accountsFuture = _api.getBankAccounts();
      final historyFuture = _api.getStatementImportHistory();
      final rulesFuture = _api.getMerchantRules();

      final results = await Future.wait([accountsFuture, historyFuture, rulesFuture]);

      _bankAccounts = results[0] as List<BankAccount>;
      _history = results[1] as List<StatementImportBatch>;
      _userRules = results[2] as List<UserMerchantRule>;

      if (_bankAccounts.isNotEmpty && _selectedAccount == null) {
        _selectedAccount = _bankAccounts.first;
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- Upload Statement ---
  Future<Map<String, dynamic>?> uploadFile({
    required List<int> bytes,
    required String fileName,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _api.uploadStatementFile(
        bytes: bytes,
        fileName: fileName,
        bankAccountId: _selectedAccount?.id,
      );

      if (res['needsColumnMapping'] == true) {
        _isLoading = false;
        notifyListeners();
        return res; // Signal to open column mapping screen
      }

      final data = res['data'] as Map<String, dynamic>;
      _currentBatch = StatementImportBatch.fromJson(data);
      _transactions = List.from(_currentBatch!.transactions);
      _activeFilter = 'All';
      _newRulesToLearn.clear();

      _isLoading = false;
      notifyListeners();
      return null; // Ready for review
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception:', '').trim();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  // --- Submit Column Mapping ---
  Future<bool> submitColumnMapping({
    required int batchId,
    required Map<String, dynamic> mapping,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _api.mapStatementColumns(batchId: batchId, mapping: mapping);
      final data = res['data'] as Map<String, dynamic>;
      _currentBatch = StatementImportBatch.fromJson(data);
      _transactions = List.from(_currentBatch!.transactions);
      _activeFilter = 'All';
      _newRulesToLearn.clear();

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception:', '').trim();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // --- Load Existing Batch for Review ---
  Future<bool> loadBatch(int batchId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final batch = await _api.getStatementBatchDetails(batchId);
      if (batch != null) {
        _currentBatch = batch;
        _transactions = List.from(batch.transactions);
        _activeFilter = 'All';
        _isLoading = false;
        notifyListeners();
        return true;
      }
      _errorMessage = 'Batch not found.';
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // --- Toggle Selection ---
  void toggleSelectAll(bool select) {
    for (var t in filteredTransactions) {
      t.isSelected = select;
    }
    notifyListeners();
  }

  void toggleTransactionSelect(int id) {
    final txn = _transactions.firstWhere((t) => t.id == id);
    txn.isSelected = !txn.isSelected;
    notifyListeners();
  }

  // --- Inline Edit of Transaction ---
  Future<void> updateTransaction({
    required int id,
    required String merchant,
    required String category,
    String? subCategory,
    required String type,
    required double amount,
    bool rememberForFuture = false,
  }) async {
    final txn = _transactions.firstWhere((t) => t.id == id);
    txn.cleanMerchantName = merchant.trim();
    txn.suggestedCategory = category;
    if (subCategory != null) {
      txn.subCategory = subCategory;
    }
    txn.suggestedType = type;
    if (txn.direction == 'Debit') {
      txn.debitAmount = amount;
    } else {
      txn.creditAmount = amount;
    }
    txn.reviewStatus = 'HighConfidence';

    // If user chose to remember this rule for future transactions
    if (rememberForFuture && merchant.trim().isNotEmpty) {
      _newRulesToLearn.removeWhere((r) =>
          (r['merchantPattern'] as String).toLowerCase() == merchant.trim().toLowerCase());
      _newRulesToLearn.add({
        'merchantPattern': merchant.trim().toUpperCase(),
        'matchType': 'Contains',
        'assignedCategory': category,
        'assignedType': type,
      });
    }

    notifyListeners();

    // Async persist to staging table
    await _api.updateImportedTransaction(id, txn.toJson());
  }

  // --- Bulk Category Assignment ---
  Future<void> bulkAssignCategory(String newCategory, String newType) async {
    for (var t in filteredTransactions.where((t) => t.isSelected)) {
      t.suggestedCategory = newCategory;
      t.suggestedType = newType;
      t.reviewStatus = 'HighConfidence';
      _api.updateImportedTransaction(t.id, t.toJson());
    }
    notifyListeners();
  }

  // --- Confirm Import ---
  Future<Map<String, dynamic>?> confirmImport() async {
    if (_currentBatch == null) return null;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final selectedIds = _transactions.where((t) => t.isSelected).map((t) => t.id).toList();

    try {
      final res = await _api.confirmStatementImport(
        batchId: _currentBatch!.batchId,
        bankAccountId: _selectedAccount?.id,
        selectedTransactionIds: selectedIds,
        newRules: _newRulesToLearn.isNotEmpty ? _newRulesToLearn : null,
      );

      // Refresh history and accounts
      await loadInitialData();

      _isLoading = false;
      notifyListeners();
      return res['data'] as Map<String, dynamic>?;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception:', '').trim();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  // --- Delete Statement Batch ---
  Future<Map<String, int>?> getDeleteBatchImpact(int batchId) async {
    return await _api.getDeleteStatementImpact(batchId);
  }

  Future<Map<String, dynamic>> deleteBatch(int batchId, {bool deleteTransactions = false}) async {
    _isLoading = true;
    notifyListeners();

    final result = await _api.deleteStatementBatch(batchId, deleteTransactions: deleteTransactions);
    if (result['success'] == true) {
      _history.removeWhere((b) => b.batchId == batchId);
      if (_currentBatch?.batchId == batchId) {
        _currentBatch = null;
        _transactions = [];
      }
    }

    _isLoading = false;
    notifyListeners();
    return result;
  }

  // --- Bank Account CRUD ---
  Future<bool> addBankAccount(Map<String, dynamic> data) async {
    final ok = await _api.createBankAccount(data);
    if (ok) await loadInitialData();
    return ok;
  }

  Future<bool> removeBankAccount(int id) async {
    final ok = await _api.deleteBankAccount(id);
    if (ok) await loadInitialData();
    return ok;
  }

  // --- Merchant Rules CRUD ---
  Future<bool> addMerchantRule(Map<String, dynamic> data) async {
    final ok = await _api.createMerchantRule(data);
    if (ok) await loadInitialData();
    return ok;
  }

  Future<bool> removeMerchantRule(int id) async {
    final ok = await _api.deleteMerchantRule(id);
    if (ok) await loadInitialData();
    return ok;
  }
}
