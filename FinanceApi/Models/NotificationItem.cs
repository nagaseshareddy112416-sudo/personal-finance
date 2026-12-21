using System.ComponentModel.DataAnnotations;

namespace FinanceApi.Models;

public class NotificationItem
{
    [Key]
    public int Id { get; set; }

    public int UserId { get; set; } = 1;

    [Required]
    [MaxLength(150)]
    public string Title { get; set; } = string.Empty;

    [Required]
    [MaxLength(500)]
    public string Description { get; set; } = string.Empty;

    [Required]
    [MaxLength(50)]
    public string Category { get; set; } = "General"; // Expense, Budget, Bill, Savings, Summary

    [MaxLength(50)]
    public string? RelatedScreen { get; set; } // Transactions, Budget, Reminders, Dashboard

    public bool IsRead { get; set; } = false;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
