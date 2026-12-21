using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace FinanceApi.Models;

public class BankAccount
{
    [Key]
    public int Id { get; set; }

    public int UserId { get; set; } = 1;

    [Required]
    [MaxLength(100)]
    public string BankName { get; set; } = string.Empty; // HDFC, SBI, ICICI, Axis, Kotak, etc.

    [Required]
    [MaxLength(100)]
    public string AccountNickname { get; set; } = string.Empty; // Primary Savings, Salary A/c, etc.

    [Required]
    [MaxLength(50)]
    public string AccountType { get; set; } = "Savings"; // Savings, Current, Salary, Credit Card, Wallet

    [MaxLength(30)]
    public string? MaskedAccountNumber { get; set; } // e.g. "•••• 4321"

    [Column(TypeName = "decimal(18,2)")]
    public decimal OpeningBalance { get; set; } = 0;

    [Column(TypeName = "decimal(18,2)")]
    public decimal CurrentBalance { get; set; } = 0;

    public bool IsActive { get; set; } = true;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
