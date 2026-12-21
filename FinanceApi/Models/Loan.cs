using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace FinanceApi.Models;

public class Loan
{
    [Key]
    public int Id { get; set; }

    public int UserId { get; set; } = 1;

    [Required]
    [MaxLength(100)]
    public string Title { get; set; } = string.Empty;

    [Required]
    [Column(TypeName = "decimal(18,2)")]
    public decimal PrincipalAmount { get; set; }

    [Required]
    [Column(TypeName = "decimal(18,2)")]
    public decimal AnnualInterestRate { get; set; }

    [Required]
    public int TenureMonths { get; set; }

    [Required]
    [Column(TypeName = "decimal(18,2)")]
    public decimal MonthlyEmi { get; set; }

    [Required]
    [Column(TypeName = "decimal(18,2)")]
    public decimal TotalInterest { get; set; }

    [Required]
    [Column(TypeName = "decimal(18,2)")]
    public decimal TotalRepayment { get; set; }

    [Required]
    public DateTime StartDate { get; set; }

    public bool IsActive { get; set; } = true;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}

