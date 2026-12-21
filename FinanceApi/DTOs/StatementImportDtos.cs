using Microsoft.AspNetCore.Http;

namespace FinanceApi.DTOs;

public class StatementUploadRequest
{
    public IFormFile File { get; set; } = null!;
    public int? BankAccountId { get; set; }
}


public class RawExtractedRecord
{
    public DateTime Date { get; set; } = DateTime.UtcNow;
    public string Description { get; set; } = string.Empty;
    public string? ReferenceNumber { get; set; }
    public decimal Debit { get; set; }
    public decimal Credit { get; set; }
    public decimal? Balance { get; set; }
    public string? RawDateStr { get; set; }
}

public class StatementParseResult
{
    public bool Success { get; set; } = true;
    public string? ErrorMessage { get; set; }
    public bool NeedsColumnMapping { get; set; } = false;
    public List<string> DetectedHeaders { get; set; } = new();
    public List<List<string>> SampleRows { get; set; } = new();
    public List<RawExtractedRecord> Records { get; set; } = new();
    public string DetectedBank { get; set; } = "General";
    public decimal? OpeningBalance { get; set; }
    public decimal? ClosingBalance { get; set; }
    public string? AccountNumber { get; set; }
}

public class ColumnMappingRequest
{
    public int BatchId { get; set; }
    public int DateColIndex { get; set; } = 0;
    public int DescColIndex { get; set; } = 1;
    public int? DebitColIndex { get; set; } = 2;
    public int? CreditColIndex { get; set; } = 3;
    public int? AmountColIndex { get; set; }
    public int? TypeColIndex { get; set; } // Dr/Cr indicator
    public int? BalanceColIndex { get; set; }
    public int? RefColIndex { get; set; }
    public string? DateFormat { get; set; } // "dd/MM/yyyy", "yyyy-MM-dd", etc.
}

public class ImportBatchSummaryDto
{
    public int BatchId { get; set; }
    public string FileName { get; set; } = string.Empty;
    public string? BankName { get; set; }
    public string FileFormat { get; set; } = "CSV";
    public long FileSize { get; set; }
    public int TotalRecords { get; set; }
    public int NeedsReviewCount { get; set; }
    public int HighConfidenceCount { get; set; }
    public int DuplicateCount { get; set; }
    public decimal TotalDebits { get; set; }
    public decimal TotalCredits { get; set; }
    public string Status { get; set; } = "ReadyForReview";
    public DateTime UploadedAt { get; set; }
    public int AssociatedExpensesCount { get; set; }
    public int AssociatedIncomesCount { get; set; }
    public List<ImportedTransactionItemDto> Transactions { get; set; } = new();
}

public class ImportedTransactionItemDto
{
    public int Id { get; set; }
    public int BatchId { get; set; }
    public DateTime TransactionDate { get; set; }
    public string RawDescription { get; set; } = string.Empty;
    public string CleanMerchantName { get; set; } = string.Empty;
    public string? ReferenceNumber { get; set; }
    public string? UpiOrUtr { get; set; }
    public decimal DebitAmount { get; set; }
    public decimal CreditAmount { get; set; }
    public decimal? Balance { get; set; }
    public string Direction { get; set; } = "Debit";
    public string SuggestedType { get; set; } = "Expense";
    public string SuggestedCategory { get; set; } = "Other";
    public string? SubCategory { get; set; }
    public double ConfidenceScore { get; set; }
    public string CategorizationSource { get; set; } = "MerchantMatch";
    public string ReviewStatus { get; set; } = "HighConfidence";
    public bool IsDuplicate { get; set; }
    public string? PaymentMethod { get; set; } = "UPI";
    public string? UserNotes { get; set; }
    public bool IsSelected { get; set; } = true;
}

public class ConfirmImportRequest
{
    public int BatchId { get; set; }
    public int? BankAccountId { get; set; }
    public List<int>? SelectedTransactionIds { get; set; }
    public List<UserRuleToSaveDto>? NewRulesToLearn { get; set; }
}

public class UserRuleToSaveDto
{
    public string MerchantPattern { get; set; } = string.Empty;
    public string MatchType { get; set; } = "Contains";
    public string AssignedCategory { get; set; } = "Other";
    public string AssignedType { get; set; } = "Expense";
}

public class ConfirmImportResult
{
    public bool Success { get; set; } = true;
    public int ConfirmedIncomes { get; set; }
    public int ConfirmedExpenses { get; set; }
    public int ConfirmedTransfers { get; set; }
    public int SkippedCount { get; set; }
    public decimal TotalIncomeAdded { get; set; }
    public decimal TotalExpenseAdded { get; set; }
    public int RulesSaved { get; set; }
    public string Message { get; set; } = string.Empty;
}
