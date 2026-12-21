using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace FinanceApi.Models;

public class Income
{
    [Key]
    public int Id { get; set; }

    public int UserId { get; set; } = 1;

    [Required]
    [MaxLength(100)]
    public string Source { get; set; } = string.Empty;

    [Required]
    [Column(TypeName = "decimal(18,2)")]
    public decimal Amount { get; set; }

    [Required]
    public DateTime Date { get; set; }

    [MaxLength(250)]
    public string? Description { get; set; }

    [MaxLength(50)]
    public string PaymentMethod { get; set; } = "Bank Transfer";

    [MaxLength(250)]
    public string? Notes { get; set; }

    public int? ImportBatchId { get; set; }

    [MaxLength(100)]
    public string? SubCategory { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}

