using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using FinanceApi.Data;
using FinanceApi.DTOs;
using FinanceApi.Services;
using System.Globalization;

namespace FinanceApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class ReportsController : ControllerBase
{
    private readonly FinanceDbContext _context;

    public ReportsController(FinanceDbContext context)
    {
        _context = context;
    }

    // GET: api/reports/summary?year=2026&month=11
    [HttpGet("summary")]
    public async Task<ActionResult<ReportsSummaryDto>> GetReportsSummary([FromQuery] int? year, [FromQuery] int? month)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        var now = DateTime.Now;
        int targetYear = year ?? now.Year;
        int targetMonth = month ?? now.Month;

        var incomeQuery = _context.Incomes.Where(i => i.UserId == uid && i.Date.Year == targetYear);
        var expenseQuery = _context.Expenses.Where(e => e.UserId == uid && e.Date.Year == targetYear);

        if (month.HasValue)
        {
            incomeQuery = incomeQuery.Where(i => i.Date.Month == targetMonth);
            expenseQuery = expenseQuery.Where(e => e.Date.Month == targetMonth);
        }

        var totalIncome = await incomeQuery.SumAsync(i => (decimal?)i.Amount) ?? 0m;
        var totalExpenses = await expenseQuery.SumAsync(e => (decimal?)e.Amount) ?? 0m;
        var netSavings = totalIncome - totalExpenses;

        // 1. Category-wise expenses
        var expensesList = await expenseQuery.ToListAsync();
        var categoryGroups = expensesList
            .GroupBy(e => string.IsNullOrWhiteSpace(e.Category) ? "Other" : e.Category)
            .Select(g =>
            {
                var sum = g.Sum(x => x.Amount);
                var pct = totalExpenses > 0 ? (double)Math.Round((sum / totalExpenses) * 100, 1) : 0;
                return new CategoryExpenseReportDto
                {
                    Category = g.Key,
                    TotalAmount = sum,
                    Percentage = pct,
                    TransactionCount = g.Count()
                };
            })
            .OrderByDescending(c => c.TotalAmount)
            .ToList();

        // 2. Daily expense report
        var dailyExpenses = expensesList
            .GroupBy(e => e.Date.Date)
            .Select(g => new DailyExpenseReportDto
            {
                Date = g.Key,
                DateFormatted = g.Key.ToString("dd MMM yyyy", CultureInfo.InvariantCulture),
                TotalAmount = g.Sum(x => x.Amount),
                TransactionCount = g.Count()
            })
            .OrderByDescending(d => d.Date)
            .ToList();

        // 3. Monthly comparison (last 6 months or 12 months)
        var monthlyList = new List<MonthlyReportDto>();
        for (int m = 1; m <= 12; m++)
        {
            var mIncome = await _context.Incomes
                .Where(i => i.UserId == uid && i.Date.Year == targetYear && i.Date.Month == m)
                .SumAsync(i => (decimal?)i.Amount) ?? 0m;

            var mExpense = await _context.Expenses
                .Where(e => e.UserId == uid && e.Date.Year == targetYear && e.Date.Month == m)
                .SumAsync(e => (decimal?)e.Amount) ?? 0m;

            if (mIncome > 0 || mExpense > 0 || m <= now.Month)
            {
                monthlyList.Add(new MonthlyReportDto
                {
                    MonthName = new DateTime(targetYear, m, 1).ToString("MMM", CultureInfo.InvariantCulture),
                    Year = targetYear,
                    Month = m,
                    Income = mIncome,
                    Expense = mExpense,
                    Savings = mIncome - mExpense
                });
            }
        }

        var result = new ReportsSummaryDto
        {
            TotalIncome = totalIncome,
            TotalExpenses = totalExpenses,
            NetSavings = netSavings,
            CategoryExpenses = categoryGroups,
            DailyExpenses = dailyExpenses,
            MonthlyComparison = monthlyList
        };

        return Ok(result);
    }
}
