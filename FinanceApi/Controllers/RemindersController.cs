using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using FinanceApi.Data;
using FinanceApi.DTOs;
using FinanceApi.Models;
using FinanceApi.Services;

namespace FinanceApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class RemindersController : ControllerBase
{
    private readonly FinanceDbContext _context;

    public RemindersController(FinanceDbContext context)
    {
        _context = context;
    }

    [HttpGet]
    public async Task<ActionResult<List<BillReminderDto>>> GetReminders([FromHeader(Name = "Authorization")] string? authHeader)
    {
        var uid = this.GetAuthenticatedUserId();
        if (uid == null) return Unauthorized(new { message = "User is not authenticated." });
        int userId = uid.Value;

        // Seed default sample bill reminders if none exist for this user
        if (!await _context.BillReminders.AnyAsync(r => r.UserId == userId))
        {
            _context.BillReminders.AddRange(new[]
            {
                new BillReminder { UserId = userId, Title = "Room Rent / PG Fees", Category = "Living", Amount = 8500, DueDay = 5, ReminderTime = "09:00 AM", IsActive = true },
                new BillReminder { UserId = userId, Title = "Electricity Bill", Category = "Utility", Amount = 1200, DueDay = 10, ReminderTime = "10:00 AM", IsActive = true },
                new BillReminder { UserId = userId, Title = "Wi-Fi & Internet", Category = "Utility", Amount = 799, DueDay = 15, ReminderTime = "10:00 AM", IsActive = true },
                new BillReminder { UserId = userId, Title = "Mobile Recharge", Category = "Commute", Amount = 666, DueDay = 20, ReminderTime = "11:00 AM", IsActive = true },
            });
            await _context.SaveChangesAsync();
        }

        var list = await _context.BillReminders
            .Where(r => r.UserId == userId)
            .OrderBy(r => r.DueDay)
            .Select(r => new BillReminderDto
            {
                Id = r.Id,
                Title = r.Title,
                Category = r.Category,
                Amount = r.Amount,
                DueDay = r.DueDay,
                DueDate = r.DueDate,
                ReminderTime = r.ReminderTime,
                IsActive = r.IsActive,
                Notes = r.Notes,
                CreatedAt = r.CreatedAt
            })
            .ToListAsync();

        return Ok(list);
    }

    [HttpPost]
    public async Task<ActionResult<BillReminderDto>> CreateReminder(
        [FromHeader(Name = "Authorization")] string? authHeader,
        [FromBody] CreateBillReminderRequest req)
    {
        var uid = this.GetAuthenticatedUserId();
        if (uid == null) return Unauthorized(new { message = "User is not authenticated." });
        int userId = uid.Value;

        if (string.IsNullOrWhiteSpace(req.Title))
        {
            return BadRequest(new { message = "Title is required." });
        }

        if (req.Amount <= 0)
        {
            return BadRequest(new { message = "Amount must be greater than zero." });
        }

        var reminder = new BillReminder
        {
            UserId = userId,
            Title = req.Title.Trim(),
            Category = string.IsNullOrWhiteSpace(req.Category) ? "Utility" : req.Category.Trim(),
            Amount = req.Amount,
            DueDay = req.DueDay > 0 ? req.DueDay : 1,
            DueDate = req.DueDate,
            ReminderTime = string.IsNullOrWhiteSpace(req.ReminderTime) ? "10:00 AM" : req.ReminderTime.Trim(),
            IsActive = true,
            Notes = req.Notes?.Trim(),
            CreatedAt = DateTime.UtcNow
        };

        _context.BillReminders.Add(reminder);
        await _context.SaveChangesAsync();

        return CreatedAtAction(nameof(GetReminders), new { id = reminder.Id }, new BillReminderDto
        {
            Id = reminder.Id,
            Title = reminder.Title,
            Category = reminder.Category,
            Amount = reminder.Amount,
            DueDay = reminder.DueDay,
            DueDate = reminder.DueDate,
            ReminderTime = reminder.ReminderTime,
            IsActive = reminder.IsActive,
            Notes = reminder.Notes,
            CreatedAt = reminder.CreatedAt
        });
    }

    [HttpPut("{id}")]
    public async Task<ActionResult<BillReminderDto>> UpdateReminder(
        int id,
        [FromHeader(Name = "Authorization")] string? authHeader,
        [FromBody] UpdateBillReminderRequest req)
    {
        var uid = this.GetAuthenticatedUserId();
        if (uid == null) return Unauthorized(new { message = "User is not authenticated." });
        int userId = uid.Value;

        var reminder = await _context.BillReminders.FirstOrDefaultAsync(r => r.Id == id && r.UserId == userId);
        if (reminder == null) return NotFound();

        reminder.Title = string.IsNullOrWhiteSpace(req.Title) ? reminder.Title : req.Title.Trim();
        reminder.Category = string.IsNullOrWhiteSpace(req.Category) ? reminder.Category : req.Category.Trim();
        if (req.Amount.HasValue && req.Amount.Value > 0) reminder.Amount = req.Amount.Value;
        if (req.DueDay.HasValue && req.DueDay.Value > 0) reminder.DueDay = req.DueDay.Value;
        if (req.DueDate.HasValue) reminder.DueDate = req.DueDate.Value;
        if (!string.IsNullOrWhiteSpace(req.ReminderTime)) reminder.ReminderTime = req.ReminderTime.Trim();
        if (req.IsActive.HasValue) reminder.IsActive = req.IsActive.Value;
        if (req.Notes != null) reminder.Notes = req.Notes.Trim();

        await _context.SaveChangesAsync();

        return Ok(new BillReminderDto
        {
            Id = reminder.Id,
            Title = reminder.Title,
            Category = reminder.Category,
            Amount = reminder.Amount,
            DueDay = reminder.DueDay,
            DueDate = reminder.DueDate,
            ReminderTime = reminder.ReminderTime,
            IsActive = reminder.IsActive,
            Notes = reminder.Notes,
            CreatedAt = reminder.CreatedAt
        });
    }

    [HttpDelete("{id}")]
    public async Task<IActionResult> DeleteReminder(int id, [FromHeader(Name = "Authorization")] string? authHeader)
    {
        var uid = this.GetAuthenticatedUserId();
        if (uid == null) return Unauthorized(new { message = "User is not authenticated." });
        int userId = uid.Value;

        var reminder = await _context.BillReminders.FirstOrDefaultAsync(r => r.Id == id && r.UserId == userId);
        if (reminder == null) return NotFound();

        _context.BillReminders.Remove(reminder);
        await _context.SaveChangesAsync();
        return Ok(new { success = true });
    }
}
