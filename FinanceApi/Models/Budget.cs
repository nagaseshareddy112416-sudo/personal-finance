using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace FinanceApi.Models;

public class Budget
{
    [Key]
    public int Id { get; set; }

    public int UserId { get; set; } = 1;

    [Required]
    [MaxLength(50)]
    public string Category { get; set; } = "Overall";

    [Required]
    [Column(TypeName = "decimal(18,2)")]
    public decimal MonthlyLimit { get; set; }

    public int Month { get; set; } = DateTime.UtcNow.Month;

    public int Year { get; set; } = DateTime.UtcNow.Year;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
