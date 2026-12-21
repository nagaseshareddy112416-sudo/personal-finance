using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace FinanceApi.Models;

public class Expense
{
    [Key]
    public int Id { get; set; }

    public int UserId { get; set; } = 1;

    [Required]
    [MaxLength(150)]
    public string Name { get; set; } = string.Empty;

    [Required]
    [MaxLength(50)]
    public string Category { get; set; } = string.Empty; // Food, Rent, Shopping, Utilities, etc.

    [Required]
    [Column(TypeName = "decimal(18,2)")]
    public decimal Amount { get; set; }

    [Required]
    public DateTime Date { get; set; }

    [Required]
    [MaxLength(50)]
    public string PaymentMethod { get; set; } = "UPI"; // UPI, Cash, Credit Card, Debit Card, Net Banking

    [MaxLength(250)]
    public string? Notes { get; set; }

    public int? ImportBatchId { get; set; }

    [MaxLength(100)]
    public string? SubCategory { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}

