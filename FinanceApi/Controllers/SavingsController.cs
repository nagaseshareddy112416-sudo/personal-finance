using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using FinanceApi.Data;
using FinanceApi.DTOs;
using FinanceApi.Models;
using FinanceApi.Services;
using System.Globalization;

namespace FinanceApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class SavingsController : ControllerBase
{
    private readonly FinanceDbContext _context;

    public SavingsController(FinanceDbContext context)
    {
        _context = context;
    }

    // GET: api/savings/summary?year=2026&month=11
    [HttpGet("summary")]
    public async Task<ActionResult<SavingsSummaryDto>> GetSavingsSummary([FromQuery] int? year, [FromQuery] int? month)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        var now = DateTime.Now;
        int targetYear = year ?? now.Year;
        int targetMonth = month ?? now.Month;

        // 1. Monthly savings for selected month
        var monthlyIncome = await _context.Incomes
            .Where(i => i.UserId == uid && i.Date.Year == targetYear && i.Date.Month == targetMonth)
            .SumAsync(i => (decimal?)i.Amount) ?? 0m;

        var monthlyExpenses = await _context.Expenses
            .Where(e => e.UserId == uid && e.Date.Year == targetYear && e.Date.Month == targetMonth)
            .SumAsync(e => (decimal?)e.Amount) ?? 0m;

        var monthlySavings = monthlyIncome - monthlyExpenses;

        // 2. Yearly savings for selected year
        var yearlyIncome = await _context.Incomes
            .Where(i => i.UserId == uid && i.Date.Year == targetYear)
            .SumAsync(i => (decimal?)i.Amount) ?? 0m;

        var yearlyExpenses = await _context.Expenses
            .Where(e => e.UserId == uid && e.Date.Year == targetYear)
            .SumAsync(e => (decimal?)e.Amount) ?? 0m;

        var yearlySavings = yearlyIncome - yearlyExpenses;

        // 3. Savings percentage for selected month
        double savingsPercentage = 0;
        if (monthlyIncome > 0)
        {
            savingsPercentage = (double)Math.Round((monthlySavings / monthlyIncome) * 100, 1);
        }

        // 4. Total accumulated savings across all time
        var totalAllIncome = await _context.Incomes.Where(i => i.UserId == uid).SumAsync(i => (decimal?)i.Amount) ?? 0m;
        var totalAllExpense = await _context.Expenses.Where(e => e.UserId == uid).SumAsync(e => (decimal?)e.Amount) ?? 0m;
        var totalAccumulatedSavings = totalAllIncome - totalAllExpense;

        // 5. Savings Transactions totals
        var allTimeDeposits = await _context.SavingsTransactions
            .Where(s => s.UserId == uid && s.Type == "Deposit")
            .SumAsync(s => (decimal?)s.Amount) ?? 0m;

        var allTimeWithdrawals = await _context.SavingsTransactions
            .Where(s => s.UserId == uid && s.Type == "Withdrawal")
            .SumAsync(s => (decimal?)s.Amount) ?? 0m;

        var totalSavingsBalance = allTimeDeposits - allTimeWithdrawals;

        var periodDeposits = await _context.SavingsTransactions
            .Where(s => s.UserId == uid && s.Type == "Deposit" && s.Date.Year == targetYear && s.Date.Month == targetMonth)
            .SumAsync(s => (decimal?)s.Amount) ?? 0m;

        var periodWithdrawals = await _context.SavingsTransactions
            .Where(s => s.UserId == uid && s.Type == "Withdrawal" && s.Date.Year == targetYear && s.Date.Month == targetMonth)
            .SumAsync(s => (decimal?)s.Amount) ?? 0m;

        var periodNetSavings = periodDeposits - periodWithdrawals;

        // Recent savings transactions
        var recentTransactions = await _context.SavingsTransactions
            .Where(s => s.UserId == uid)
            .OrderByDescending(s => s.Date)
            .Take(20)
            .Select(s => new SavingsTransactionDto
            {
                Id = s.Id,
                UserId = s.UserId,
                SavingsGoalId = s.SavingsGoalId,
                Type = s.Type,
                Amount = s.Amount,
                Date = s.Date,
                Description = s.Description,
                AccountOrGoalName = s.AccountOrGoalName,
                Notes = s.Notes,
                CreatedAt = s.CreatedAt
            })
            .ToListAsync();

        // 6. Month by month breakdown for the current year (12 months)
        var history = new List<MonthlySavingsHistoryDto>();
        for (int m = 1; m <= 12; m++)
        {
            var inc = await _context.Incomes
                .Where(i => i.UserId == uid && i.Date.Year == targetYear && i.Date.Month == m)
                .SumAsync(i => (decimal?)i.Amount) ?? 0m;

            var exp = await _context.Expenses
                .Where(e => e.UserId == uid && e.Date.Year == targetYear && e.Date.Month == m)
                .SumAsync(e => (decimal?)e.Amount) ?? 0m;

            var sav = inc - exp;
            double pct = inc > 0 ? (double)Math.Round((sav / inc) * 100, 1) : 0;

            history.Add(new MonthlySavingsHistoryDto
            {
                MonthName = new DateTime(targetYear, m, 1).ToString("MMM", CultureInfo.InvariantCulture),
                Year = targetYear,
                Month = m,
                Income = inc,
                Expense = exp,
                Savings = sav,
                SavingsPercentage = pct
            });
        }

        var result = new SavingsSummaryDto
        {
            TotalSavingsBalance = totalSavingsBalance,
            TotalDeposits = allTimeDeposits,
            TotalWithdrawals = allTimeWithdrawals,
            PeriodDeposits = periodDeposits,
            PeriodWithdrawals = periodWithdrawals,
            PeriodNetSavings = periodNetSavings,
            MonthlySavings = periodNetSavings,
            YearlySavings = yearlySavings,
            SavingsPercentage = savingsPercentage,
            TotalAccumulatedSavings = totalSavingsBalance,
            CurrentMonthIncome = monthlyIncome,
            CurrentMonthExpenses = monthlyExpenses,
            SavingsHistory = history,
            RecentTransactions = recentTransactions
        };

        return Ok(result);
    }

    // GET: api/savings/transactions?year=2026&month=11
    [HttpGet("transactions")]
    public async Task<ActionResult<IEnumerable<SavingsTransactionDto>>> GetSavingsTransactions([FromQuery] int? year, [FromQuery] int? month)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        var query = _context.SavingsTransactions.Where(s => s.UserId == uid);
        if (year.HasValue) query = query.Where(s => s.Date.Year == year.Value);
        if (month.HasValue) query = query.Where(s => s.Date.Month == month.Value);

        var list = await query
            .OrderByDescending(s => s.Date)
            .Select(s => new SavingsTransactionDto
            {
                Id = s.Id,
                UserId = s.UserId,
                SavingsGoalId = s.SavingsGoalId,
                Type = s.Type,
                Amount = s.Amount,
                Date = s.Date,
                Description = s.Description,
                AccountOrGoalName = s.AccountOrGoalName,
                Notes = s.Notes,
                CreatedAt = s.CreatedAt
            })
            .ToListAsync();

        return Ok(list);
    }

    // POST: api/savings/transactions
    [HttpPost("transactions")]
    public async Task<ActionResult<SavingsTransactionDto>> CreateSavingsTransaction([FromBody] CreateSavingsTransactionDto dto)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        if (dto.Amount <= 0)
        {
            return BadRequest(new { message = "Savings amount must be greater than zero." });
        }

        var normalizedType = string.Equals(dto.Type?.Trim(), "Withdrawal", StringComparison.OrdinalIgnoreCase)
            ? "Withdrawal"
            : "Deposit";

        if (normalizedType == "Withdrawal")
        {
            var totalDep = await _context.SavingsTransactions
                .Where(s => s.UserId == uid && s.Type == "Deposit")
                .SumAsync(s => (decimal?)s.Amount) ?? 0m;
            var totalWith = await _context.SavingsTransactions
                .Where(s => s.UserId == uid && s.Type == "Withdrawal")
                .SumAsync(s => (decimal?)s.Amount) ?? 0m;
            var currentSavings = totalDep - totalWith;

            if (dto.Amount > currentSavings)
            {
                return BadRequest(new { message = $"Cannot withdraw ₹{dto.Amount:N0}. Current available savings balance is ₹{currentSavings:N0}." });
            }
        }

        var tx = new SavingsTransaction
        {
            UserId = uid,
            SavingsGoalId = dto.SavingsGoalId,
            Type = normalizedType,
            Amount = dto.Amount,
            Date = dto.Date == default ? DateTime.UtcNow : dto.Date,
            Description = string.IsNullOrWhiteSpace(dto.Description)
                ? (normalizedType == "Deposit" ? "Savings Deposit" : "Savings Withdrawal")
                : dto.Description.Trim(),
            AccountOrGoalName = dto.AccountOrGoalName?.Trim(),
            Notes = dto.Notes?.Trim(),
            CreatedAt = DateTime.UtcNow
        };

        if (dto.SavingsGoalId.HasValue && dto.SavingsGoalId.Value > 0)
        {
            var goal = await _context.SavingsGoals.FirstOrDefaultAsync(g => g.Id == dto.SavingsGoalId.Value && g.UserId == uid);
            if (goal != null)
            {
                if (string.IsNullOrWhiteSpace(tx.AccountOrGoalName)) tx.AccountOrGoalName = goal.Title;
                if (normalizedType == "Deposit")
                {
                    goal.CurrentAmount += dto.Amount;
                    if (goal.CurrentAmount >= goal.TargetAmount) goal.IsCompleted = true;
                }
                else
                {
                    goal.CurrentAmount = Math.Max(0m, goal.CurrentAmount - dto.Amount);
                    if (goal.CurrentAmount < goal.TargetAmount) goal.IsCompleted = false;
                }
            }
        }

        _context.SavingsTransactions.Add(tx);
        await _context.SaveChangesAsync();

        var resultDto = new SavingsTransactionDto
        {
            Id = tx.Id,
            UserId = tx.UserId,
            SavingsGoalId = tx.SavingsGoalId,
            Type = tx.Type,
            Amount = tx.Amount,
            Date = tx.Date,
            Description = tx.Description,
            AccountOrGoalName = tx.AccountOrGoalName,
            Notes = tx.Notes,
            CreatedAt = tx.CreatedAt
        };

        return Ok(resultDto);
    }

    // PUT: api/savings/transactions/{id}
    [HttpPut("transactions/{id}")]
    public async Task<ActionResult<SavingsTransactionDto>> UpdateSavingsTransaction(int id, [FromBody] UpdateSavingsTransactionDto dto)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        if (dto.Amount <= 0)
        {
            return BadRequest(new { message = "Savings amount must be greater than zero." });
        }

        var tx = await _context.SavingsTransactions.FirstOrDefaultAsync(t => t.Id == id && t.UserId == uid);
        if (tx == null) return NotFound(new { message = "Savings transaction not found." });

        // Revert previous effect on previous goal
        if (tx.SavingsGoalId.HasValue && tx.SavingsGoalId.Value > 0)
        {
            var prevGoal = await _context.SavingsGoals.FirstOrDefaultAsync(g => g.Id == tx.SavingsGoalId.Value && g.UserId == uid);
            if (prevGoal != null)
            {
                if (tx.Type == "Deposit")
                {
                    prevGoal.CurrentAmount = Math.Max(0m, prevGoal.CurrentAmount - tx.Amount);
                }
                else
                {
                    prevGoal.CurrentAmount += tx.Amount;
                }
                prevGoal.IsCompleted = prevGoal.CurrentAmount >= prevGoal.TargetAmount;
            }
        }

        var normalizedType = string.Equals(dto.Type?.Trim(), "Withdrawal", StringComparison.OrdinalIgnoreCase)
            ? "Withdrawal"
            : "Deposit";

        tx.SavingsGoalId = dto.SavingsGoalId;
        tx.Type = normalizedType;
        tx.Amount = dto.Amount;
        if (dto.Date != default) tx.Date = dto.Date;
        if (!string.IsNullOrWhiteSpace(dto.Description)) tx.Description = dto.Description.Trim();
        if (dto.AccountOrGoalName != null) tx.AccountOrGoalName = dto.AccountOrGoalName.Trim();
        if (dto.Notes != null) tx.Notes = dto.Notes.Trim();

        // Apply new effect on new goal
        if (tx.SavingsGoalId.HasValue && tx.SavingsGoalId.Value > 0)
        {
            var newGoal = await _context.SavingsGoals.FirstOrDefaultAsync(g => g.Id == tx.SavingsGoalId.Value && g.UserId == uid);
            if (newGoal != null)
            {
                if (string.IsNullOrWhiteSpace(tx.AccountOrGoalName)) tx.AccountOrGoalName = newGoal.Title;
                if (normalizedType == "Deposit")
                {
                    newGoal.CurrentAmount += dto.Amount;
                }
                else
                {
                    newGoal.CurrentAmount = Math.Max(0m, newGoal.CurrentAmount - dto.Amount);
                }
                newGoal.IsCompleted = newGoal.CurrentAmount >= newGoal.TargetAmount;
            }
        }

        await _context.SaveChangesAsync();

        var resultDto = new SavingsTransactionDto
        {
            Id = tx.Id,
            UserId = tx.UserId,
            SavingsGoalId = tx.SavingsGoalId,
            Type = tx.Type,
            Amount = tx.Amount,
            Date = tx.Date,
            Description = tx.Description,
            AccountOrGoalName = tx.AccountOrGoalName,
            Notes = tx.Notes,
            CreatedAt = tx.CreatedAt
        };

        return Ok(resultDto);
    }

    // DELETE: api/savings/transactions/{id}
    [HttpDelete("transactions/{id}")]
    public async Task<IActionResult> DeleteSavingsTransaction(int id)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        var tx = await _context.SavingsTransactions.FirstOrDefaultAsync(t => t.Id == id && t.UserId == uid);
        if (tx == null) return NotFound(new { message = "Savings transaction not found." });

        if (tx.SavingsGoalId.HasValue && tx.SavingsGoalId.Value > 0)
        {
            var goal = await _context.SavingsGoals.FirstOrDefaultAsync(g => g.Id == tx.SavingsGoalId.Value && g.UserId == uid);
            if (goal != null)
            {
                if (tx.Type == "Deposit")
                {
                    goal.CurrentAmount = Math.Max(0m, goal.CurrentAmount - tx.Amount);
                }
                else
                {
                    goal.CurrentAmount += tx.Amount;
                }
                goal.IsCompleted = goal.CurrentAmount >= goal.TargetAmount;
            }
        }

        _context.SavingsTransactions.Remove(tx);
        await _context.SaveChangesAsync();

        return Ok(new { success = true, message = "Savings transaction deleted." });
    }

    // GET: api/savings/goals
    [HttpGet("goals")]
    public async Task<ActionResult<IEnumerable<SavingsGoal>>> GetSavingsGoals()
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        return await _context.SavingsGoals
            .Where(g => g.UserId == uid)
            .OrderByDescending(g => g.CreatedAt)
            .ToListAsync();
    }

    // POST: api/savings/goals
    [HttpPost("goals")]
    public async Task<ActionResult<SavingsGoal>> CreateSavingsGoal([FromBody] SavingsGoal goal)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        if (goal.TargetAmount <= 0)
        {
            return BadRequest(new { message = "Target amount must be greater than zero." });
        }

        if (string.IsNullOrWhiteSpace(goal.Title))
        {
            return BadRequest(new { message = "Goal title is required." });
        }

        goal.UserId = uid;
        goal.CreatedAt = DateTime.UtcNow;
        if (goal.CurrentAmount >= goal.TargetAmount)
        {
            goal.IsCompleted = true;
        }

        _context.SavingsGoals.Add(goal);
        await _context.SaveChangesAsync();

        // Smart Savings Notification
        try
        {
            var pref = await _context.NotificationPreferences.FirstOrDefaultAsync(p => p.UserId == uid);
            if (pref == null || pref.SavingsAlerts)
            {
                _context.Notifications.Add(new NotificationItem
                {
                    UserId = uid,
                    Title = $"Goal Created: {goal.Title}",
                    Description = $"Target: ₹{goal.TargetAmount:N0}. Track and add funds regularly to reach your goal.",
                    Category = "Savings",
                    RelatedScreen = "Budget",
                    IsRead = false,
                    CreatedAt = DateTime.UtcNow
                });
                await _context.SaveChangesAsync();
            }
        }
        catch { }

        return CreatedAtAction(nameof(GetSavingsGoals), new { id = goal.Id }, goal);
    }

    // PUT: api/savings/goals/{id}
    [HttpPut("goals/{id}")]
    public async Task<IActionResult> UpdateSavingsGoal(int id, [FromBody] SavingsGoal updated)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        var goal = await _context.SavingsGoals.FirstOrDefaultAsync(g => g.Id == id && g.UserId == uid);
        if (goal == null)
        {
            return NotFound(new { message = "Goal not found." });
        }

        goal.Title = updated.Title;
        goal.TargetAmount = updated.TargetAmount;
        goal.CurrentAmount = updated.CurrentAmount;
        goal.TargetDate = updated.TargetDate;
        goal.Category = updated.Category;
        goal.Notes = updated.Notes;
        var wasCompleted = goal.IsCompleted;
        goal.IsCompleted = goal.CurrentAmount >= goal.TargetAmount;

        await _context.SaveChangesAsync();

        // Smart Savings Goal Progress Alert
        try
        {
            var pref = await _context.NotificationPreferences.FirstOrDefaultAsync(p => p.UserId == uid);
            if (pref == null || pref.SavingsAlerts)
            {
                if (!wasCompleted && goal.IsCompleted)
                {
                    _context.Notifications.Add(new NotificationItem
                    {
                        UserId = uid,
                        Title = $"Goal Achieved! 🎉",
                        Description = $"Congratulations! You have reached your savings target for {goal.Title} (₹{goal.TargetAmount:N0}).",
                        Category = "Savings",
                        RelatedScreen = "Budget",
                        IsRead = false,
                        CreatedAt = DateTime.UtcNow
                    });
                    await _context.SaveChangesAsync();
                }
            }
        }
        catch { }

        return Ok(goal);
    }

    // DELETE: api/savings/goals/{id}
    [HttpDelete("goals/{id}")]
    public async Task<IActionResult> DeleteSavingsGoal(int id)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        var goal = await _context.SavingsGoals.FirstOrDefaultAsync(g => g.Id == id && g.UserId == uid);
        if (goal == null)
        {
            return NotFound(new { message = "Goal not found." });
        }

        _context.SavingsGoals.Remove(goal);
        await _context.SaveChangesAsync();

        return Ok(new { success = true, message = "Savings goal deleted." });
    }
}
