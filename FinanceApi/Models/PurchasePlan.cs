using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace FinanceApi.Models;

public class PurchasePlan
{
    [Key]
    public int Id { get; set; }

    public int UserId { get; set; } = 1;

    [Required]
    [MaxLength(50)]
    public string ItemType { get; set; } = string.Empty; // Bike, Car, House, Land, Custom

    [Required]
    [MaxLength(100)]
    public string ItemName { get; set; } = string.Empty;

    [Required]
    [Column(TypeName = "decimal(18,2)")]
    public decimal TargetAmount { get; set; }

    [Required]
    [Column(TypeName = "decimal(18,2)")]
    public decimal DownPaymentPercentage { get; set; }

    [Required]
    [Column(TypeName = "decimal(18,2)")]
    public decimal DownPaymentAmount { get; set; }

    [Required]
    public int TargetMonths { get; set; }

    [Required]
    [Column(TypeName = "decimal(18,2)")]
    public decimal MonthlySavingsRequired { get; set; }

    [Required]
    [Column(TypeName = "decimal(18,2)")]
    public decimal EstimatedLoanAmount { get; set; }

    [Required]
    public int LoanTenureYears { get; set; }

    [Required]
    [Column(TypeName = "decimal(18,2)")]
    public decimal AnnualInterestRate { get; set; }

    [Required]
    [Column(TypeName = "decimal(18,2)")]
    public decimal EstimatedEmi { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}

