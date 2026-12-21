namespace FinanceApi.DTOs;

public class SavingsSummaryDto
{
    public decimal TotalSavingsBalance { get; set; }
    public decimal TotalDeposits { get; set; }
    public decimal TotalWithdrawals { get; set; }
    public decimal PeriodDeposits { get; set; }
    public decimal PeriodWithdrawals { get; set; }
    public decimal PeriodNetSavings { get; set; }
    public decimal MonthlySavings { get; set; }
    public decimal YearlySavings { get; set; }
    public double SavingsPercentage { get; set; }
    public decimal TotalAccumulatedSavings { get; set; }
    public decimal CurrentMonthIncome { get; set; }
    public decimal CurrentMonthExpenses { get; set; }
    public List<MonthlySavingsHistoryDto> SavingsHistory { get; set; } = new();
    public List<SavingsTransactionDto> RecentTransactions { get; set; } = new();
}

public class SavingsTransactionDto
{
    public int Id { get; set; }
    public int UserId { get; set; }
    public int? SavingsGoalId { get; set; }
    public string Type { get; set; } = "Deposit"; // "Deposit" or "Withdrawal"
    public decimal Amount { get; set; }
    public DateTime Date { get; set; }
    public string? Description { get; set; }
    public string? AccountOrGoalName { get; set; }
    public string? Notes { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class CreateSavingsTransactionDto
{
    public int? SavingsGoalId { get; set; }
    public string Type { get; set; } = "Deposit"; // "Deposit" or "Withdrawal"
    public decimal Amount { get; set; }
    public DateTime Date { get; set; } = DateTime.UtcNow;
    public string? Description { get; set; }
    public string? AccountOrGoalName { get; set; }
    public string? Notes { get; set; }
}

public class UpdateSavingsTransactionDto
{
    public int? SavingsGoalId { get; set; }
    public string Type { get; set; } = "Deposit";
    public decimal Amount { get; set; }
    public DateTime Date { get; set; }
    public string? Description { get; set; }
    public string? AccountOrGoalName { get; set; }
    public string? Notes { get; set; }
}

public class MonthlySavingsHistoryDto
{
    public string MonthName { get; set; } = string.Empty;
    public int Year { get; set; }
    public int Month { get; set; }
    public decimal Income { get; set; }
    public decimal Expense { get; set; }
    public decimal Savings { get; set; }
    public double SavingsPercentage { get; set; }
}

public class EmiCalculationRequest
{
    public decimal LoanAmount { get; set; }
    public decimal AnnualInterestRate { get; set; }
    public int TenureMonths { get; set; } // in months
    public int? TenureYears { get; set; }  // optional in years
}

public class EmiCalculationResponse
{
    public decimal LoanAmount { get; set; }
    public decimal AnnualInterestRate { get; set; }
    public int TenureMonths { get; set; }
    public decimal MonthlyEmi { get; set; }
    public decimal TotalInterest { get; set; }
    public decimal TotalRepayment { get; set; }
    public List<AmortizationScheduleItemDto> AmortizationSchedule { get; set; } = new();
}

public class AmortizationScheduleItemDto
{
    public int MonthNumber { get; set; }
    public decimal Emi { get; set; }
    public decimal PrincipalPaid { get; set; }
    public decimal InterestPaid { get; set; }
    public decimal RemainingBalance { get; set; }
}

public class PurchasePlannerRequest
{
    public string ItemType { get; set; } = "Bike"; // Bike, Car, House, Land, Custom
    public string ItemName { get; set; } = string.Empty;
    public decimal TargetAmount { get; set; }
    public decimal DownPaymentPercentage { get; set; } = 20; // percentage (e.g. 20)
    public decimal DownPaymentAmount { get; set; } // explicit amount (e.g. 70000)
    public int TargetMonths { get; set; } = 12; // months to save for down payment
    public int LoanTenureYears { get; set; } = 5; // loan repayment tenure in years
    public decimal AnnualInterestRate { get; set; } = 9.5m; // annual interest rate
}

public class PurchasePlannerResponse
{
    public string ItemType { get; set; } = string.Empty;
    public string ItemName { get; set; } = string.Empty;
    public decimal TargetAmount { get; set; }
    public decimal DownPaymentPercentage { get; set; }
    public decimal DownPaymentAmount { get; set; }
    public int TargetMonths { get; set; }
    public decimal MonthlySavingsRequired { get; set; }
    public decimal EstimatedLoanAmount { get; set; }
    public int LoanTenureYears { get; set; }
    public decimal AnnualInterestRate { get; set; }
    public decimal EstimatedEmi { get; set; }
    public decimal TotalInterest { get; set; }
    public decimal TotalRepayment { get; set; }
}

public class ReportsSummaryDto
{
    public decimal TotalIncome { get; set; }
    public decimal TotalExpenses { get; set; }
    public decimal NetSavings { get; set; }
    public List<CategoryExpenseReportDto> CategoryExpenses { get; set; } = new();
    public List<DailyExpenseReportDto> DailyExpenses { get; set; } = new();
    public List<MonthlyReportDto> MonthlyComparison { get; set; } = new();
}

public class CategoryExpenseReportDto
{
    public string Category { get; set; } = string.Empty;
    public decimal TotalAmount { get; set; }
    public double Percentage { get; set; }
    public int TransactionCount { get; set; }
}

public class DailyExpenseReportDto
{
    public DateTime Date { get; set; }
    public string DateFormatted { get; set; } = string.Empty;
    public decimal TotalAmount { get; set; }
    public int TransactionCount { get; set; }
}

public class MonthlyReportDto
{
    public string MonthName { get; set; } = string.Empty;
    public int Year { get; set; }
    public int Month { get; set; }
    public decimal Income { get; set; }
    public decimal Expense { get; set; }
    public decimal Savings { get; set; }
}

