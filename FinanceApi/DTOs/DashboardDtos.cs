namespace FinanceApi.DTOs;

public class DashboardSummaryDto
{
    public decimal MonthlyIncome { get; set; }
    public decimal MonthlyExpenses { get; set; }
    public decimal MonthlySavingsDeposits { get; set; }
    public decimal MonthlySavingsWithdrawals { get; set; }
    public decimal RemainingBalance { get; set; }
    public decimal TotalSavingsBalance { get; set; }
    public decimal TodayExpenses { get; set; }
    public decimal MonthlySavings { get; set; }
    public decimal AvailableBalance { get; set; }
    public decimal TotalSavings { get; set; }
    public decimal ExistingEmi { get; set; }
    public double SavingsPercentage { get; set; }
    public decimal CarriedForwardBalance { get; set; }
    public string? PreviousMonthName { get; set; }
    public decimal MonthlyNetSavings { get; set; }
    public List<BankSpendingBreakdownDto> BankBreakdown { get; set; } = new();
    public List<RecentTransactionDto> RecentTransactions { get; set; } = new();
    public List<MonthlyChartPointDto> MonthlyChart { get; set; } = new();
    public List<CategoryExpenseDto> CategoryBreakdown { get; set; } = new();
}

public class BankSpendingBreakdownDto
{
    public string BankName { get; set; } = string.Empty;
    public decimal TotalSent { get; set; }
    public decimal TotalReceived { get; set; }
    public decimal NetFlow { get; set; }
    public int TransactionCount { get; set; }
}

public class CategoryExpenseDto
{
    public string Category { get; set; } = string.Empty;
    public decimal Amount { get; set; }
    public double Percentage { get; set; }
    public int TransactionCount { get; set; }
}

public class RecentTransactionDto
{
    public int Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Type { get; set; } = "Expense"; // "Income" or "Expense"
    public string CategoryOrSource { get; set; } = string.Empty;
    public decimal Amount { get; set; }
    public DateTime Date { get; set; }
    public string? PaymentMethod { get; set; }
}

public class MonthlyChartPointDto
{
    public string MonthName { get; set; } = string.Empty; // e.g. "Jun", "Jul"
    public int Year { get; set; }
    public int Month { get; set; }
    public decimal Income { get; set; }
    public decimal Expense { get; set; }
    public decimal Savings { get; set; }
}

