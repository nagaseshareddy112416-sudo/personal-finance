using System.ComponentModel.DataAnnotations;

namespace FinanceApi.Models;

public class BillReminder
{
    [Key]
    public int Id { get; set; }

    public int UserId { get; set; } = 1;

    [Required]
    [MaxLength(100)]
    public string Title { get; set; } = string.Empty;

    [Required]
    [MaxLength(50)]
    public string Category { get; set; } = "Living";

    public decimal Amount { get; set; }

    public int DueDay { get; set; } = 1;

    public DateTime? DueDate { get; set; }

    [MaxLength(20)]
    public string ReminderTime { get; set; } = "09:00 AM";

    public bool IsActive { get; set; } = true;

    [MaxLength(250)]
    public string? Notes { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
