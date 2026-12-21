using System.ComponentModel.DataAnnotations;

namespace FinanceApi.Models;

public class UserMerchantRule
{
    [Key]
    public int Id { get; set; }

    public int UserId { get; set; } = 1;

    [Required]
    [MaxLength(150)]
    public string MerchantPattern { get; set; } = string.Empty; // e.g. "SWIGGY", "AMAZON", "DMART"

    [Required]
    [MaxLength(50)]
    public string MatchType { get; set; } = "Contains"; // Contains, Exact, StartsWith

    [Required]
    [MaxLength(50)]
    public string AssignedCategory { get; set; } = "Other";

    [Required]
    [MaxLength(50)]
    public string AssignedType { get; set; } = "Expense";

    public bool IsActive { get; set; } = true;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
