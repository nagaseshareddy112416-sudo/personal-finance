namespace FinanceApi.DTOs;

public class CreateNotificationRequest
{
    public string Title { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public string Category { get; set; } = "General";
    public string? RelatedScreen { get; set; }
}

public class NotificationSummaryResponse
{
    public int UnreadCount { get; set; }
    public List<NotificationItemDto> Notifications { get; set; } = new();
}

public class NotificationItemDto
{
    public int Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public string? RelatedScreen { get; set; }
    public bool IsRead { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class BillReminderDto
{
    public int Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Category { get; set; } = "Living";
    public decimal Amount { get; set; }
    public int DueDay { get; set; } = 1;
    public DateTime? DueDate { get; set; }
    public string ReminderTime { get; set; } = "09:00 AM";
    public bool IsActive { get; set; } = true;
    public string? Notes { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class CreateBillReminderRequest
{
    public string Title { get; set; } = string.Empty;
    public string Category { get; set; } = "Living";
    public decimal Amount { get; set; }
    public int DueDay { get; set; } = 1;
    public DateTime? DueDate { get; set; }
    public string ReminderTime { get; set; } = "09:00 AM";
    public string? Notes { get; set; }
}

public class UpdateBillReminderRequest
{
    public string? Title { get; set; }
    public string? Category { get; set; }
    public decimal? Amount { get; set; }
    public int? DueDay { get; set; }
    public DateTime? DueDate { get; set; }
    public string? ReminderTime { get; set; }
    public bool? IsActive { get; set; }
    public string? Notes { get; set; }
}

public class NotificationPreferencesDto
{
    public bool BillReminders { get; set; } = true;
    public bool BudgetAlerts { get; set; } = true;
    public bool ExpenseNotifications { get; set; } = true;
    public bool SavingsAlerts { get; set; } = true;
    public bool DailySummary { get; set; } = true;
    public bool WeeklySummary { get; set; } = true;
}
