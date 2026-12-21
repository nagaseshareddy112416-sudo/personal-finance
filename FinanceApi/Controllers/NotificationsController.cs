using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using FinanceApi.Data;
using FinanceApi.DTOs;
using FinanceApi.Models;
using FinanceApi.Services;

namespace FinanceApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class NotificationsController : ControllerBase
{
    private readonly FinanceDbContext _context;
    private readonly ILogger<NotificationsController> _logger;

    public NotificationsController(FinanceDbContext context, ILogger<NotificationsController> logger)
    {
        _context = context;
        _logger = logger;
    }

    [HttpGet]
    public async Task<ActionResult<NotificationSummaryResponse>> GetNotifications(
        [FromHeader(Name = "Authorization")] string? authHeader)
    {
        var uid = this.GetAuthenticatedUserId();
        if (uid == null) return Unauthorized(new { message = "User is not authenticated." });
        int userId = uid.Value;

        // Check for upcoming bill reminders and auto-generate notifications if needed
        await CheckAndGenerateDueRemindersAsync(userId);

        var list = await _context.Notifications
            .Where(n => n.UserId == userId)
            .OrderByDescending(n => n.CreatedAt)
            .Take(50)
            .Select(n => new NotificationItemDto
            {
                Id = n.Id,
                Title = n.Title,
                Description = n.Description,
                Category = n.Category,
                RelatedScreen = n.RelatedScreen,
                IsRead = n.IsRead,
                CreatedAt = n.CreatedAt
            })
            .ToListAsync();

        var unreadCount = await _context.Notifications
            .Where(n => n.UserId == userId && !n.IsRead)
            .CountAsync();

        return Ok(new NotificationSummaryResponse
        {
            UnreadCount = unreadCount,
            Notifications = list
        });
    }

    [HttpPut("{id}/read")]
    public async Task<IActionResult> MarkAsRead(int id, [FromHeader(Name = "Authorization")] string? authHeader)
    {
        var uid = this.GetAuthenticatedUserId();
        if (uid == null) return Unauthorized(new { message = "User is not authenticated." });
        int userId = uid.Value;

        var notification = await _context.Notifications.FirstOrDefaultAsync(n => n.Id == id && n.UserId == userId);
        if (notification == null) return NotFound();

        notification.IsRead = true;
        await _context.SaveChangesAsync();
        return Ok(new { success = true });
    }

    [HttpPut("read-all")]
    public async Task<IActionResult> MarkAllAsRead([FromHeader(Name = "Authorization")] string? authHeader)
    {
        var uid = this.GetAuthenticatedUserId();
        if (uid == null) return Unauthorized(new { message = "User is not authenticated." });
        int userId = uid.Value;

        var unread = await _context.Notifications.Where(n => n.UserId == userId && !n.IsRead).ToListAsync();
        foreach (var n in unread)
        {
            n.IsRead = true;
        }
        await _context.SaveChangesAsync();
        return Ok(new { success = true, markedCount = unread.Count });
    }

    [HttpDelete("{id}")]
    public async Task<IActionResult> DeleteNotification(int id, [FromHeader(Name = "Authorization")] string? authHeader)
    {
        var uid = this.GetAuthenticatedUserId();
        if (uid == null) return Unauthorized(new { message = "User is not authenticated." });
        int userId = uid.Value;

        var notification = await _context.Notifications.FirstOrDefaultAsync(n => n.Id == id && n.UserId == userId);
        if (notification == null) return NotFound();

        _context.Notifications.Remove(notification);
        await _context.SaveChangesAsync();
        return Ok(new { success = true });
    }

    [HttpGet("preferences")]
    public async Task<ActionResult<NotificationPreferencesDto>> GetPreferences([FromHeader(Name = "Authorization")] string? authHeader)
    {
        var uid = this.GetAuthenticatedUserId();
        if (uid == null) return Unauthorized(new { message = "User is not authenticated." });
        int userId = uid.Value;

        var pref = await _context.NotificationPreferences.FirstOrDefaultAsync(p => p.UserId == userId);
        if (pref == null)
        {
            pref = new NotificationPreferences { UserId = userId };
            _context.NotificationPreferences.Add(pref);
            await _context.SaveChangesAsync();
        }

        return Ok(new NotificationPreferencesDto
        {
            BillReminders = pref.BillReminders,
            BudgetAlerts = pref.BudgetAlerts,
            ExpenseNotifications = pref.ExpenseNotifications,
            SavingsAlerts = pref.SavingsAlerts,
            DailySummary = pref.DailySummary,
            WeeklySummary = pref.WeeklySummary
        });
    }

    [HttpPut("preferences")]
    public async Task<ActionResult<NotificationPreferencesDto>> UpdatePreferences(
        [FromHeader(Name = "Authorization")] string? authHeader,
        [FromBody] NotificationPreferencesDto dto)
    {
        var uid = this.GetAuthenticatedUserId();
        if (uid == null) return Unauthorized(new { message = "User is not authenticated." });
        int userId = uid.Value;

        var pref = await _context.NotificationPreferences.FirstOrDefaultAsync(p => p.UserId == userId);
        if (pref == null)
        {
            pref = new NotificationPreferences { UserId = userId };
            _context.NotificationPreferences.Add(pref);
        }

        pref.BillReminders = dto.BillReminders;
        pref.BudgetAlerts = dto.BudgetAlerts;
        pref.ExpenseNotifications = dto.ExpenseNotifications;
        pref.SavingsAlerts = dto.SavingsAlerts;
        pref.DailySummary = dto.DailySummary;
        pref.WeeklySummary = dto.WeeklySummary;
        pref.UpdatedAt = DateTime.UtcNow;

        await _context.SaveChangesAsync();
        return Ok(dto);
    }

    private async Task CheckAndGenerateDueRemindersAsync(int userId)
    {
        var pref = await _context.NotificationPreferences.FirstOrDefaultAsync(p => p.UserId == userId);
        if (pref != null && !pref.BillReminders) return;

        var today = DateTime.UtcNow;
        var todayDay = today.Day;

        // Find active bill reminders due today or within next 3 days
        var reminders = await _context.BillReminders
            .Where(r => r.UserId == userId && r.IsActive)
            .ToListAsync();

        foreach (var r in reminders)
        {
            var isDueSoon = r.DueDay >= todayDay && r.DueDay <= (todayDay + 3);
            if (isDueSoon)
            {
                var tag = $"Bill Due: {r.Title} on Day {r.DueDay}";
                var alreadySentToday = await _context.Notifications.AnyAsync(n =>
                    n.UserId == userId &&
                    n.Title.Contains(r.Title) &&
                    n.CreatedAt.Date == today.Date);

                if (!alreadySentToday)
                {
                    _context.Notifications.Add(new NotificationItem
                    {
                        UserId = userId,
                        Title = $"Bill Reminder: {r.Title}",
                        Description = $"Your {r.Title} payment of ₹{r.Amount:N0} is due on day {r.DueDay} of this month ({r.ReminderTime}).",
                        Category = "Bill",
                        RelatedScreen = "Reminders",
                        IsRead = false,
                        CreatedAt = DateTime.UtcNow
                    });
                }
            }
        }

        await _context.SaveChangesAsync();
    }
}
