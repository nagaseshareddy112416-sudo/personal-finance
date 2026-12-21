using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using FinanceApi.Data;
using FinanceApi.Models;
using FinanceApi.Services;

namespace FinanceApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class ExpensesController : ControllerBase
{
    private readonly FinanceDbContext _context;

    public ExpensesController(FinanceDbContext context)
    {
        _context = context;
    }

    // GET: api/expenses?year=2026&month=11&date=2026-11-12&category=Food
    [HttpGet]
    public async Task<ActionResult<IEnumerable<Expense>>> GetExpenses(
        [FromQuery] int? year,
        [FromQuery] int? month,
        [FromQuery] DateTime? date,
        [FromQuery] string? category)
    {
        var userId = this.GetAuthenticatedUserId();
        if (!userId.HasValue)
        {
            return Unauthorized(new { success = false, message = "Authentication required." });
        }

        var query = _context.Expenses.Where(e => e.UserId == userId.Value).AsQueryable();

        if (date.HasValue)
        {
            var start = date.Value.Date;
            var end = start.AddDays(1);
            query = query.Where(e => e.Date >= start && e.Date < end);
        }
        else
        {
            if (year.HasValue)
            {
                query = query.Where(e => e.Date.Year == year.Value);
            }
            if (month.HasValue)
            {
                query = query.Where(e => e.Date.Month == month.Value);
            }
        }

        if (!string.IsNullOrWhiteSpace(category))
        {
            query = query.Where(e => e.Category.ToLower() == category.ToLower());
        }

        return await query.OrderByDescending(e => e.Date).ToListAsync();
    }

    // GET: api/expenses/5
    [HttpGet("{id}")]
    public async Task<ActionResult<Expense>> GetExpense(int id)
    {
        var userId = this.GetAuthenticatedUserId();
        if (!userId.HasValue)
        {
            return Unauthorized(new { success = false, message = "Authentication required." });
        }

        var expense = await _context.Expenses.FirstOrDefaultAsync(e => e.Id == id && e.UserId == userId.Value);
        if (expense == null)
        {
            return NotFound(new { message = $"Expense with ID {id} not found." });
        }
        return expense;
    }

    // POST: api/expenses
    [HttpPost]
    public async Task<ActionResult<Expense>> CreateExpense([FromBody] Expense expense)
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

        if (expense.Date == default)
        {
            expense.Date = DateTime.Now;
        }

        expense.UserId = userId.Value;
        expense.CreatedAt = DateTime.UtcNow;

        _context.Expenses.Add(expense);
        await _context.SaveChangesAsync();

        await GenerateExpenseAndBudgetNotificationsAsync(userId.Value, expense, isUpdate: false);

        return CreatedAtAction(nameof(GetExpense), new { id = expense.Id }, expense);
    }

    // PUT: api/expenses/5
    [HttpPut("{id}")]
    public async Task<IActionResult> UpdateExpense(int id, [FromBody] Expense expense)
    {
        var userId = this.GetAuthenticatedUserId();
        if (!userId.HasValue)
        {
            return Unauthorized(new { success = false, message = "Authentication required." });
        }

        if (id != expense.Id)
        {
            return BadRequest(new { message = "ID in URL does not match ID in payload." });
        }

        var existing = await _context.Expenses.FirstOrDefaultAsync(e => e.Id == id && e.UserId == userId.Value);
        if (existing == null)
        {
            return NotFound(new { message = $"Expense with ID {id} not found." });
        }

        existing.Name = expense.Name;
        existing.Category = expense.Category;
        existing.Amount = expense.Amount;
        existing.Date = expense.Date;
        existing.PaymentMethod = expense.PaymentMethod;
        existing.Notes = expense.Notes;

        await _context.SaveChangesAsync();
        await GenerateExpenseAndBudgetNotificationsAsync(userId.Value, existing, isUpdate: true);
        return Ok(existing);
    }

    private async Task GenerateExpenseAndBudgetNotificationsAsync(int userId, Expense expense, bool isUpdate)
    {
        try
        {
            var pref = await _context.NotificationPreferences.FirstOrDefaultAsync(p => p.UserId == userId);
            if (pref == null || pref.ExpenseNotifications)
            {
                _context.Notifications.Add(new NotificationItem
                {
                    UserId = userId,
                    Title = isUpdate ? $"Expense Updated: ₹{expense.Amount:N0}" : $"Expense Logged: ₹{expense.Amount:N0}",
                    Description = $"₹{expense.Amount:N0} {(isUpdate ? "updated" : "recorded")} for {expense.Name} ({expense.Category}).",
                    Category = "Expense",
                    RelatedScreen = "Transactions",
                    IsRead = false,
                    CreatedAt = DateTime.UtcNow
                });
            }

            if (pref == null || pref.BudgetAlerts)
            {
                var budgets = await _context.Budgets
                    .Where(b => b.UserId == userId &&
                                b.Month == expense.Date.Month &&
                                b.Year == expense.Date.Year &&
                                b.MonthlyLimit > 0 &&
                                (b.Category == "Overall" || b.Category == expense.Category))
                    .ToListAsync();

                foreach (var budget in budgets)
                {
                    var totalSpent = budget.Category == "Overall"
                        ? await _context.Expenses
                            .Where(e => e.UserId == userId && e.Date.Year == expense.Date.Year && e.Date.Month == expense.Date.Month)
                            .SumAsync(e => e.Amount)
                        : await _context.Expenses
                            .Where(e => e.UserId == userId && e.Date.Year == expense.Date.Year && e.Date.Month == expense.Date.Month && e.Category == budget.Category)
                            .SumAsync(e => e.Amount);

                    var label = budget.Category == "Overall" ? "monthly budget" : $"{budget.Category} budget";
                    var remaining = budget.MonthlyLimit - totalSpent;

                    if (totalSpent >= budget.MonthlyLimit)
                    {
                        _context.Notifications.Add(new NotificationItem
                        {
                            UserId = userId,
                            Title = $"{(budget.Category == "Overall" ? "Budget" : budget.Category + " Budget")} Exceeded!",
                            Description = $"Alert: You have reached 100% of your {label} (₹{totalSpent:N0} of ₹{budget.MonthlyLimit:N0}).",
                            Category = "Budget",
                            RelatedScreen = "Budget",
                            IsRead = false,
                            CreatedAt = DateTime.UtcNow
                        });
                    }
                    else if (totalSpent >= budget.MonthlyLimit * 0.8m)
                    {
                        _context.Notifications.Add(new NotificationItem
                        {
                            UserId = userId,
                            Title = "Budget Running Low!",
                            Description = $"Only ₹{remaining:N0} left in your {label} (₹{totalSpent:N0} of ₹{budget.MonthlyLimit:N0} spent).",
                            Category = "Budget",
                            RelatedScreen = "Budget",
                            IsRead = false,
                            CreatedAt = DateTime.UtcNow
                        });
                    }
                }
            }

            await _context.SaveChangesAsync();
        }
        catch { }
    }

    // DELETE: api/expenses/5
    [HttpDelete("{id}")]
    public async Task<IActionResult> DeleteExpense(int id)
    {
        var userId = this.GetAuthenticatedUserId();
        if (!userId.HasValue)
        {
            return Unauthorized(new { success = false, message = "Authentication required." });
        }

        var expense = await _context.Expenses.FirstOrDefaultAsync(e => e.Id == id && e.UserId == userId.Value);
        if (expense == null)
        {
            return NotFound(new { message = $"Expense with ID {id} not found." });
        }

        _context.Expenses.Remove(expense);
        await _context.SaveChangesAsync();

        return Ok(new { message = $"Expense record {id} deleted successfully." });
    }
}
