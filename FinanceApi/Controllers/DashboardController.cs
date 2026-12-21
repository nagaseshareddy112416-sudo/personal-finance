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
public class DashboardController : ControllerBase
{
    private readonly FinanceDbContext _context;

    public DashboardController(FinanceDbContext context)
    {
        _context = context;
    }

    // GET: api/dashboard/summary?year=2026&month=11
    [HttpGet("summary")]
    public async Task<ActionResult<DashboardSummaryDto>> GetDashboardSummary([FromQuery] int? year, [FromQuery] int? month)
    {
        var userId = this.GetAuthenticatedUserId();
        if (!userId.HasValue)
        {
            return Unauthorized(new { success = false, message = "Authentication required." });
        }

        var uid = userId.Value;
        var targetDate = DateTime.Now;
        int targetYear = year ?? targetDate.Year;
        int targetMonth = month ?? targetDate.Month;

        // Ensure default monthly salary is applied for target month if configured by user
        await SalaryHelper.EnsureMonthlySalaryAsync(_context, uid, targetYear, targetMonth);

        // Monthly Incomes & Expenses for target month for this specific user
        var monthlyIncome = await _context.Incomes
            .Where(i => i.UserId == uid && i.Date.Year == targetYear && i.Date.Month == targetMonth)
            .SumAsync(i => (decimal?)i.Amount) ?? 0m;

        var monthlyExpenses = await _context.Expenses
            .Where(e => e.UserId == uid && e.Date.Year == targetYear && e.Date.Month == targetMonth)
            .SumAsync(e => (decimal?)e.Amount) ?? 0m;

        // Monthly Savings Deposits & Withdrawals for target month
        var monthlySavingsDeposits = await _context.SavingsTransactions
            .Where(s => s.UserId == uid && s.Type == "Deposit" && s.Date.Year == targetYear && s.Date.Month == targetMonth)
            .SumAsync(s => (decimal?)s.Amount) ?? 0m;

        var monthlySavingsWithdrawals = await _context.SavingsTransactions
            .Where(s => s.UserId == uid && s.Type == "Withdrawal" && s.Date.Year == targetYear && s.Date.Month == targetMonth)
            .SumAsync(s => (decimal?)s.Amount) ?? 0m;

        // Today's expenses
        var today = DateTime.Today;
        var todayExpenses = await _context.Expenses
            .Where(e => e.UserId == uid && e.Date.Date == today)
            .SumAsync(e => (decimal?)e.Amount) ?? 0m;

        // Category breakdown for target month
        var monthExpensesList = await _context.Expenses
            .Where(e => e.UserId == uid && e.Date.Year == targetYear && e.Date.Month == targetMonth)
            .ToListAsync();

        var categoryBreakdown = monthExpensesList
            .GroupBy(e => CategoryNormalizer.Normalize(e.Category))
            .Select(g => new CategoryExpenseDto
            {
                Category = g.Key,
                Amount = g.Sum(x => x.Amount),
                Percentage = monthlyExpenses > 0
                    ? Math.Round((double)(g.Sum(x => x.Amount) / monthlyExpenses) * 100.0, 1)
                    : 0.0,
                TransactionCount = g.Count()
            })
            .OrderByDescending(c => c.Amount)
            .ToList();

        // Existing active monthly EMIs
        var existingEmi = await _context.Loans
            .Where(l => l.UserId == uid && l.IsActive)
            .SumAsync(l => (decimal?)l.MonthlyEmi) ?? 0m;

        // All-time savings balance: Total Savings Deposits - Total Savings Withdrawals
        var allTimeDeposits = await _context.SavingsTransactions
            .Where(s => s.UserId == uid && s.Type == "Deposit")
            .SumAsync(s => (decimal?)s.Amount) ?? 0m;

        var allTimeWithdrawals = await _context.SavingsTransactions
            .Where(s => s.UserId == uid && s.Type == "Withdrawal")
            .SumAsync(s => (decimal?)s.Amount) ?? 0m;

        var totalSavingsBalance = allTimeDeposits - allTimeWithdrawals;

        // Start and End boundaries for target month
        var targetStartDate = new DateTime(targetYear, targetMonth, 1);
        var targetEndDate = targetStartDate.AddMonths(1);

        // Check if there is any activity (uploaded statements or manual entries) in this month
        var hasMonthExpenses = monthExpensesList.Count > 0;
        var hasMonthIncomes = await _context.Incomes.AnyAsync(i => i.UserId == uid && i.Date >= targetStartDate && i.Date < targetEndDate);
        var hasMonthSavings = (monthlySavingsDeposits > 0 || monthlySavingsWithdrawals > 0);
        bool hasMonthActivity = hasMonthExpenses || hasMonthIncomes || hasMonthSavings;

        decimal carriedForwardBalance = 0m;
        string? previousMonthName = null;
        decimal monthlyNetSavings = 0m;
        decimal remainingBalance = 0m;
        decimal availableBalance = 0m;
        decimal monthlySavings = 0m;
        decimal totalSavings = totalSavingsBalance;

        if (hasMonthActivity)
        {
            // The month has statement data or manual entries
            var hasPriorTransactions = await _context.Incomes.AnyAsync(i => i.UserId == uid && i.Date < targetStartDate)
                                    || await _context.Expenses.AnyAsync(e => e.UserId == uid && e.Date < targetStartDate)
                                    || await _context.SavingsTransactions.AnyAsync(s => s.UserId == uid && s.Date < targetStartDate);

            var bankOpeningBalance = await _context.BankAccounts
                .Where(b => b.UserId == uid && b.IsActive)
                .SumAsync(b => (decimal?)b.OpeningBalance) ?? 0m;

            if (hasPriorTransactions)
            {
                // Carried forward from previous active months
                var priorIncome = await _context.Incomes
                    .Where(i => i.UserId == uid && i.Date < targetStartDate)
                    .SumAsync(i => (decimal?)i.Amount) ?? 0m;

                var priorExpenses = await _context.Expenses
                    .Where(e => e.UserId == uid && e.Date < targetStartDate)
                    .SumAsync(e => (decimal?)e.Amount) ?? 0m;

                var priorSavingsDeposits = await _context.SavingsTransactions
                    .Where(s => s.UserId == uid && s.Type == "Deposit" && s.Date < targetStartDate)
                    .SumAsync(s => (decimal?)s.Amount) ?? 0m;

                var priorSavingsWithdrawals = await _context.SavingsTransactions
                    .Where(s => s.UserId == uid && s.Type == "Withdrawal" && s.Date < targetStartDate)
                    .SumAsync(s => (decimal?)s.Amount) ?? 0m;

                carriedForwardBalance = bankOpeningBalance + priorIncome - priorExpenses - priorSavingsDeposits + priorSavingsWithdrawals;
                previousMonthName = targetStartDate.AddMonths(-1).ToString("MMM yyyy", CultureInfo.InvariantCulture);
            }
            else
            {
                // First active month with data: the opening balance is the Starting Balance
                carriedForwardBalance = bankOpeningBalance;
                previousMonthName = "Starting Balance";
            }

            monthlyNetSavings = monthlyIncome - monthlyExpenses - monthlySavingsDeposits + monthlySavingsWithdrawals;
            remainingBalance = carriedForwardBalance + monthlyNetSavings;
            availableBalance = remainingBalance;
            monthlySavings = monthlySavingsDeposits - monthlySavingsWithdrawals;
        }
        else
        {
            // If the user has not uploaded statements or manually entered transactions for this month, show ZERO.
            carriedForwardBalance = 0m;
            previousMonthName = null;
            monthlyNetSavings = 0m;
            remainingBalance = 0m;
            availableBalance = 0m;
            monthlySavings = 0m;
        }

        // Bank-wise Breakdown for the target month
        var monthIncomesList = await _context.Incomes
            .Where(i => i.UserId == uid && i.Date >= targetStartDate && i.Date < targetEndDate)
            .ToListAsync();

        var bankDict = new Dictionary<string, (decimal sent, decimal received, int count)>(StringComparer.OrdinalIgnoreCase);

        foreach (var exp in monthExpensesList)
        {
            var bName = DetectBankName(exp.PaymentMethod, exp.Notes, exp.Name);
            if (!bankDict.TryGetValue(bName, out var entry)) entry = (0, 0, 0);
            bankDict[bName] = (entry.sent + exp.Amount, entry.received, entry.count + 1);
        }

        foreach (var inc in monthIncomesList)
        {
            var bName = DetectBankName(inc.PaymentMethod, inc.Description ?? inc.Notes, inc.Source);
            if (!bankDict.TryGetValue(bName, out var entry)) entry = (0, 0, 0);
            bankDict[bName] = (entry.sent, entry.received + inc.Amount, entry.count + 1);
        }

        var bankBreakdown = bankDict
            .Select(kv => new BankSpendingBreakdownDto
            {
                BankName = kv.Key,
                TotalSent = kv.Value.sent,
                TotalReceived = kv.Value.received,
                NetFlow = kv.Value.received - kv.Value.sent,
                TransactionCount = kv.Value.count
            })
            .OrderByDescending(b => b.TotalSent + b.TotalReceived)
            .ToList();

        // Savings percentage of income
        double savingsPercentage = 0;
        if (monthlyIncome > 0)
        {
            savingsPercentage = (double)Math.Round((monthlySavingsDeposits / monthlyIncome) * 100, 1);
        }

        // Recent transactions for this user for target month (Top 10 combined)
        var recentIncomes = await _context.Incomes
            .Where(i => i.UserId == uid && i.Date.Year == targetYear && i.Date.Month == targetMonth)
            .OrderByDescending(i => i.Date)
            .Take(10)
            .Select(i => new RecentTransactionDto
            {
                Id = i.Id,
                Title = i.Source,
                Type = "Income",
                CategoryOrSource = i.Source,
                Amount = i.Amount,
                Date = i.Date,
                PaymentMethod = i.PaymentMethod ?? "Bank / Direct"
            })
            .ToListAsync();

        var recentExpenses = await _context.Expenses
            .Where(e => e.UserId == uid && e.Date.Year == targetYear && e.Date.Month == targetMonth)
            .OrderByDescending(e => e.Date)
            .Take(10)
            .Select(e => new RecentTransactionDto
            {
                Id = e.Id,
                Title = e.Name,
                Type = "Expense",
                CategoryOrSource = e.Category,
                Amount = e.Amount,
                Date = e.Date,
                PaymentMethod = e.PaymentMethod
            })
            .ToListAsync();

        var recentTransactions = recentIncomes
            .Concat(recentExpenses)
            .OrderByDescending(t => t.Date)
            .Take(10)
            .ToList();

        // Monthly income vs expenses chart for past 6 months
        var monthlyChart = new List<MonthlyChartPointDto>();
        for (int i = 5; i >= 0; i--)
        {
            var date = new DateTime(targetYear, targetMonth, 1).AddMonths(-i);
            int y = date.Year;
            int m = date.Month;

            var inc = await _context.Incomes
                .Where(x => x.UserId == uid && x.Date.Year == y && x.Date.Month == m)
                .SumAsync(x => (decimal?)x.Amount) ?? 0m;

            var exp = await _context.Expenses
                .Where(x => x.UserId == uid && x.Date.Year == y && x.Date.Month == m)
                .SumAsync(x => (decimal?)x.Amount) ?? 0m;

            monthlyChart.Add(new MonthlyChartPointDto
            {
                MonthName = date.ToString("MMM", CultureInfo.InvariantCulture),
                Year = y,
                Month = m,
                Income = inc,
                Expense = exp,
                Savings = inc - exp
            });
        }

        var response = new DashboardSummaryDto
        {
            MonthlyIncome = monthlyIncome,
            MonthlyExpenses = monthlyExpenses,
            MonthlySavingsDeposits = monthlySavingsDeposits,
            MonthlySavingsWithdrawals = monthlySavingsWithdrawals,
            RemainingBalance = remainingBalance,
            CarriedForwardBalance = carriedForwardBalance,
            PreviousMonthName = previousMonthName,
            MonthlyNetSavings = monthlyNetSavings,
            TotalSavingsBalance = totalSavingsBalance,
            TodayExpenses = todayExpenses,
            MonthlySavings = monthlySavings,
            AvailableBalance = availableBalance,
            TotalSavings = totalSavings,
            ExistingEmi = existingEmi,
            SavingsPercentage = savingsPercentage,
            RecentTransactions = recentTransactions,
            MonthlyChart = monthlyChart,
            CategoryBreakdown = categoryBreakdown,
            BankBreakdown = bankBreakdown
        };

        return Ok(response);
    }

    private static string DetectBankName(string? paymentMethod, string? narration, string? sourceOrName)
    {
        var text = $"{paymentMethod} {narration} {sourceOrName}".ToUpperInvariant();

        if (text.Contains("KKBK") || text.Contains("KOTAK")) return "Kotak Mahindra Bank";
        if (text.Contains("SBIN") || text.Contains("STATE BANK") || text.Contains("SBI")) return "State Bank of India";
        if (text.Contains("HDFC")) return "HDFC Bank";
        if (text.Contains("ICIC")) return "ICICI Bank";
        if (text.Contains("UTIB") || text.Contains("AXIS")) return "Axis Bank";
        if (text.Contains("FEDERAL")) return "Federal Bank";
        if (text.Contains("BARB") || text.Contains("BOB") || text.Contains("BARODA")) return "Bank of Baroda";
        if (text.Contains("UBIN") || text.Contains("UNION BANK")) return "Union Bank of India";
        if (text.Contains("PNB") || text.Contains("PUNJAB")) return "Punjab National Bank";
        if (text.Contains("CANARA") || text.Contains("CNRB")) return "Canara Bank";
        if (text.Contains("YESB") || text.Contains("YES BANK")) return "Yes Bank";
        if (text.Contains("AIRP") || text.Contains("AIRTEL")) return "Airtel Payments Bank";
        if (text.Contains("PYTM") || text.Contains("PAYTM")) return "Paytm Payments Bank";
        if (text.Contains("IDFC")) return "IDFC FIRST Bank";
        if (text.Contains("INDUSIND") || text.Contains("INDB")) return "IndusInd Bank";

        if (!string.IsNullOrWhiteSpace(paymentMethod) && 
            !paymentMethod.Equals("Cash", StringComparison.OrdinalIgnoreCase) &&
            !paymentMethod.Equals("Other", StringComparison.OrdinalIgnoreCase) &&
            !paymentMethod.Equals("UPI", StringComparison.OrdinalIgnoreCase))
        {
            return paymentMethod.Trim();
        }

        return "Other / Direct";
    }
}
