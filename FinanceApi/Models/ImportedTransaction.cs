using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace FinanceApi.Models;

public class ImportedTransaction
{
    [Key]
    public int Id { get; set; }

    public int BatchId { get; set; }

    public int UserId { get; set; } = 1;

    public int? BankAccountId { get; set; }

    public DateTime TransactionDate { get; set; }

    [Required]
    [MaxLength(500)]
    public string RawDescription { get; set; } = string.Empty;

    [MaxLength(150)]
    public string CleanMerchantName { get; set; } = string.Empty;

    [MaxLength(100)]
    public string? ReferenceNumber { get; set; }

    [MaxLength(100)]
    public string? UpiOrUtr { get; set; }

    [Column(TypeName = "decimal(18,2)")]
    public decimal DebitAmount { get; set; }

    [Column(TypeName = "decimal(18,2)")]
    public decimal CreditAmount { get; set; }

    [Column(TypeName = "decimal(18,2)")]
    public decimal? Balance { get; set; }

    [Required]
    [MaxLength(20)]
    public string Direction { get; set; } = "Debit"; // Debit or Credit

    [Required]
    [MaxLength(50)]
    public string SuggestedType { get; set; } = "Expense"; // Income, Expense, Internal Transfer, Money Received, Refund, Cash Withdrawal, Cash Deposit, Loan Payment, Investment, Unknown

    [Required]
    [MaxLength(50)]
    public string SuggestedCategory { get; set; } = "Other"; // Food & Dining, Groceries, Transportation, Housing, Education, Shopping, Entertainment, Healthcare, Financial, Income, Transfer, Other

    [MaxLength(100)]
    public string? SubCategory { get; set; }

    public double ConfidenceScore { get; set; } = 1.0; // 0.0 to 1.0

    [MaxLength(50)]
    public string CategorizationSource { get; set; } = "MerchantMatch"; // UserRule, MerchantMatch, KeywordMatch, AIHeuristic, Manual

    [Required]
    [MaxLength(50)]
    public string ReviewStatus { get; set; } = "HighConfidence"; // HighConfidence, NeedsReview, Unknown, Confirmed, Skipped, Duplicate

    public bool IsDuplicate { get; set; } = false;

    public int? PossibleDuplicateOfId { get; set; }

    [MaxLength(50)]
    public string? PaymentMethod { get; set; } = "UPI"; // UPI, Net Banking, Debit Card, ATM, NEFT, IMPS, RTGS, NACH

    [MaxLength(250)]
    public string? UserNotes { get; set; }

    public bool IsSelected { get; set; } = true;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    // Navigation
    [ForeignKey(nameof(BatchId))]
    public virtual StatementImportBatch? Batch { get; set; }
}
