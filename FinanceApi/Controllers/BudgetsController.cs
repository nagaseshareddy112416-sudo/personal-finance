using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using FinanceApi.Data;
using FinanceApi.Models;
using FinanceApi.Services;

namespace FinanceApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class BudgetsController : ControllerBase
{
    private readonly FinanceDbContext _context;

    public BudgetsController(FinanceDbContext context)
    {
        _context = context;
    }

    // GET: api/budgets?month=11&year=2026
    [HttpGet]
    public async Task<ActionResult<object>> GetBudgets([FromQuery] int? month, [FromQuery] int? year)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        var targetMonth = month ?? DateTime.UtcNow.Month;
        var targetYear = year ?? DateTime.UtcNow.Year;

        var budgets = await _context.Budgets
            .Where(b => b.UserId == uid && b.Month == targetMonth && b.Year == targetYear)
            .OrderBy(b => b.Category)
            .ToListAsync();

        var expenses = await _context.Expenses
            .Where(e => e.UserId == uid && e.Date.Month == targetMonth && e.Date.Year == targetYear)
            .ToListAsync();

        var totalMonthExpense = expenses.Sum(e => e.Amount);

        var budgetItems = budgets.Select(b =>
        {
            decimal spent;
            var normBudgetCat = CategoryNormalizer.Normalize(b.Category);
            if (normBudgetCat.Equals("Overall", StringComparison.OrdinalIgnoreCase))
            {
                spent = totalMonthExpense;
            }
            else
            {
                spent = expenses
                    .Where(e => CategoryNormalizer.Normalize(e.Category).Equals(normBudgetCat, StringComparison.OrdinalIgnoreCase))
                    .Sum(e => e.Amount);
            }

            var remaining = Math.Max(0, b.MonthlyLimit - spent);
            var utilizationPct = b.MonthlyLimit > 0
                ? Math.Round((double)(spent / b.MonthlyLimit) * 100.0, 1)
                : 0.0;

            return new
            {
                b.Id,
                Category = normBudgetCat,
                b.MonthlyLimit,
                b.Month,
                b.Year,
                Spent = spent,
                Remaining = remaining,
                UtilizationPercentage = utilizationPct,
                IsAlert80 = utilizationPct >= 80.0 && utilizationPct < 100.0,
                IsExceeded = utilizationPct >= 100.0,
                b.CreatedAt
            };
        }).ToList();

        var overallBudget = budgets.FirstOrDefault(b => b.Category.Equals("Overall", StringComparison.OrdinalIgnoreCase));
        decimal totalBudgetLimit = overallBudget?.MonthlyLimit ?? budgets.Sum(b => b.MonthlyLimit);
        decimal totalRemaining = Math.Max(0, totalBudgetLimit - totalMonthExpense);
        double totalUtilizationPct = totalBudgetLimit > 0
            ? Math.Round((double)(totalMonthExpense / totalBudgetLimit) * 100.0, 1)
            : 0.0;

        return Ok(new
        {
            Month = targetMonth,
            Year = targetYear,
            TotalBudget = totalBudgetLimit,
            TotalSpent = totalMonthExpense,
            TotalRemaining = totalRemaining,
            TotalUtilizationPercentage = totalUtilizationPct,
            IsAlert80 = totalUtilizationPct >= 80.0 && totalUtilizationPct < 100.0,
            IsExceeded = totalUtilizationPct >= 100.0,
            Budgets = budgetItems
        });
    }

    // POST: api/budgets
    [HttpPost]
    public async Task<ActionResult<Budget>> SetBudget([FromBody] Budget input)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        if (input.MonthlyLimit <= 0)
        {
            return BadRequest(new { message = "Budget limit must be greater than zero." });
        }

        var targetMonth = input.Month > 0 ? input.Month : DateTime.UtcNow.Month;
        var targetYear = input.Year > 0 ? input.Year : DateTime.UtcNow.Year;
        var category = string.IsNullOrWhiteSpace(input.Category) ? "Overall" : CategoryNormalizer.Normalize(input.Category.Trim());

        // Check if a budget already exists for this category/month/year for this user
        var existing = await _context.Budgets
            .FirstOrDefaultAsync(b => b.UserId == uid &&
                                      CategoryNormalizer.Normalize(b.Category).ToLower() == category.ToLower() &&
                                      b.Month == targetMonth &&
                                      b.Year == targetYear);

        if (existing != null)
        {
            existing.MonthlyLimit = input.MonthlyLimit;
            await _context.SaveChangesAsync();
            return Ok(existing);
        }

        var budget = new Budget
        {
            UserId = uid,
            Category = category,
            MonthlyLimit = input.MonthlyLimit,
            Month = targetMonth,
            Year = targetYear,
            CreatedAt = DateTime.UtcNow
        };

        _context.Budgets.Add(budget);
        await _context.SaveChangesAsync();

        return CreatedAtAction(nameof(GetBudgets), new { month = budget.Month, year = budget.Year }, budget);
    }

    // DELETE: api/budgets/{id}
    [HttpDelete("{id}")]
    public async Task<IActionResult> DeleteBudget(int id)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        var budget = await _context.Budgets.FirstOrDefaultAsync(b => b.Id == id && b.UserId == uid);
        if (budget == null)
        {
            return NotFound(new { message = "Budget not found." });
        }

        _context.Budgets.Remove(budget);
        await _context.SaveChangesAsync();

        return Ok(new { success = true, message = "Budget removed successfully." });
    }
}
