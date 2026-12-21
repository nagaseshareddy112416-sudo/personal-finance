using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace FinanceApi.Models;

public class StatementImportBatch
{
    [Key]
    public int Id { get; set; }

    public int UserId { get; set; } = 1;

    public int? BankAccountId { get; set; }

    [MaxLength(100)]
    public string? BankName { get; set; }

    [Required]
    [MaxLength(255)]
    public string FileName { get; set; } = string.Empty;

    public long FileSize { get; set; }

    [Required]
    [MaxLength(20)]
    public string FileFormat { get; set; } = "CSV"; // CSV, XLSX, PDF

    public int TotalRecords { get; set; }

    public int ImportedCount { get; set; }

    public int DuplicateCount { get; set; }

    public int NeedsReviewCount { get; set; }

    [Column(TypeName = "decimal(18,2)")]
    public decimal TotalDebits { get; set; }

    [Column(TypeName = "decimal(18,2)")]
    public decimal TotalCredits { get; set; }

    [Required]
    [MaxLength(50)]
    public string Status { get; set; } = "ReadyForReview"; // Processing, ReadyForReview, PartiallyConfirmed, Completed, Failed

    [MaxLength(500)]
    public string? ErrorMessage { get; set; }

    public DateTime UploadedAt { get; set; } = DateTime.UtcNow;

    public DateTime? CompletedAt { get; set; }

    // Navigation
    public virtual BankAccount? BankAccount { get; set; }
    public virtual ICollection<ImportedTransaction> Transactions { get; set; } = new List<ImportedTransaction>();
}
