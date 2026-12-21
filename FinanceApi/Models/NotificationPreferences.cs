using System.ComponentModel.DataAnnotations;

namespace FinanceApi.Models;

public class NotificationPreferences
{
    [Key]
    public int Id { get; set; }

    public int UserId { get; set; } = 1;

    public bool BillReminders { get; set; } = true;

    public bool BudgetAlerts { get; set; } = true;

    public bool ExpenseNotifications { get; set; } = true;

    public bool SavingsAlerts { get; set; } = true;

    public bool DailySummary { get; set; } = true;

    public bool WeeklySummary { get; set; } = true;

    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
}
