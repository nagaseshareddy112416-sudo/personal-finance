using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using FinanceApi.Data;
using FinanceApi.Models;
using FinanceApi.Services;

namespace FinanceApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class IncomesController : ControllerBase
{
    private readonly FinanceDbContext _context;

    public IncomesController(FinanceDbContext context)
    {
        _context = context;
    }

    // GET: api/incomes
    [HttpGet]
    public async Task<ActionResult<IEnumerable<Income>>> GetIncomes([FromQuery] int? year, [FromQuery] int? month)
    {
        var userId = this.GetAuthenticatedUserId();
        if (!userId.HasValue)
        {
            return Unauthorized(new { success = false, message = "Authentication required." });
        }

        var query = _context.Incomes.Where(i => i.UserId == userId.Value).AsQueryable();

        if (year.HasValue && month.HasValue)
        {
            await SalaryHelper.EnsureMonthlySalaryAsync(_context, userId.Value, year.Value, month.Value);
        }

        if (year.HasValue)
        {
            query = query.Where(i => i.Date.Year == year.Value);
        }

        if (month.HasValue)
        {
            query = query.Where(i => i.Date.Month == month.Value);
        }

        return await query.OrderByDescending(i => i.Date).ToListAsync();
    }

    // GET: api/incomes/5
    [HttpGet("{id}")]
    public async Task<ActionResult<Income>> GetIncome(int id)
    {
        var userId = this.GetAuthenticatedUserId();
        if (!userId.HasValue)
        {
            return Unauthorized(new { success = false, message = "Authentication required." });
        }

        var income = await _context.Incomes.FirstOrDefaultAsync(i => i.Id == id && i.UserId == userId.Value);
        if (income == null)
        {
            return NotFound(new { message = $"Income record with ID {id} not found." });
        }
        return income;
    }

    // POST: api/incomes
    [HttpPost]
    public async Task<ActionResult<Income>> CreateIncome([FromBody] Income income)
    {
        var userId = this.GetAuthenticatedUserId();
        if (!userId.HasValue)
        {
            return Unauthorized(new { success = false, message = "Authentication required." });
        }

        if (!ModelState.IsValid)
        {
            return BadRequest(ModelState);
        }

        if (income.Date == default)
        {
            income.Date = DateTime.Now;
        }

        income.UserId = userId.Value;
        income.CreatedAt = DateTime.UtcNow;

        _context.Incomes.Add(income);
        await _context.SaveChangesAsync();

        await GenerateIncomeNotificationAsync(userId.Value, income, isUpdate: false);

        return CreatedAtAction(nameof(GetIncome), new { id = income.Id }, income);
    }

    // PUT: api/incomes/5
    [HttpPut("{id}")]
    public async Task<IActionResult> UpdateIncome(int id, [FromBody] Income income)
    {
        var userId = this.GetAuthenticatedUserId();
        if (!userId.HasValue)
        {
            return Unauthorized(new { success = false, message = "Authentication required." });
        }

        if (id != income.Id)
        {
            return BadRequest(new { message = "ID in URL does not match ID in payload." });
        }

        var existing = await _context.Incomes.FirstOrDefaultAsync(i => i.Id == id && i.UserId == userId.Value);
        if (existing == null)
        {
            return NotFound(new { message = $"Income record with ID {id} not found." });
        }

        existing.Source = income.Source;
        existing.Amount = income.Amount;
        existing.Date = income.Date;
        existing.Description = income.Description;
        existing.PaymentMethod = income.PaymentMethod;
        existing.Notes = income.Notes;

        await _context.SaveChangesAsync();
        await GenerateIncomeNotificationAsync(userId.Value, existing, isUpdate: true);
        return Ok(existing);
    }

    private async Task GenerateIncomeNotificationAsync(int userId, Income income, bool isUpdate)
    {
        try
        {
            var pref = await _context.NotificationPreferences.FirstOrDefaultAsync(p => p.UserId == userId);
            if (pref == null || pref.ExpenseNotifications)
            {
                var sourceName = string.IsNullOrWhiteSpace(income.Source) ? "Income" : income.Source;
                var payment = string.IsNullOrWhiteSpace(income.PaymentMethod) ? "Direct Credit" : income.PaymentMethod;
                _context.Notifications.Add(new NotificationItem
                {
                    UserId = userId,
                    Title = isUpdate ? $"Income Updated: ₹{income.Amount:N0}" : $"Income Received: ₹{income.Amount:N0}",
                    Description = $"₹{income.Amount:N0} {(isUpdate ? "updated for" : "received from")} {sourceName} ({payment}).",
                    Category = "Income",
                    RelatedScreen = "Transactions",
                    IsRead = false,
                    CreatedAt = DateTime.UtcNow
                });
                await _context.SaveChangesAsync();
            }
        }
        catch { }
    }

    // DELETE: api/incomes/5
    [HttpDelete("{id}")]
    public async Task<IActionResult> DeleteIncome(int id)
    {
        var userId = this.GetAuthenticatedUserId();
        if (!userId.HasValue)
        {
            return Unauthorized(new { success = false, message = "Authentication required." });
        }

        var income = await _context.Incomes.FirstOrDefaultAsync(i => i.Id == id && i.UserId == userId.Value);
        if (income == null)
        {
            return NotFound(new { message = $"Income record with ID {id} not found." });
        }

        _context.Incomes.Remove(income);
        await _context.SaveChangesAsync();

        return Ok(new { message = $"Income record {id} deleted successfully." });
    }
}
