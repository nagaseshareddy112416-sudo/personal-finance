namespace FinanceApi.Models;

public class SavingsTransaction
{
    public int Id { get; set; }
    public int UserId { get; set; }
    public int? SavingsGoalId { get; set; }
    public string Type { get; set; } = "Deposit"; // "Deposit" or "Withdrawal"
    public decimal Amount { get; set; }
    public DateTime Date { get; set; } = DateTime.UtcNow;
    public string? Description { get; set; }
    public string? AccountOrGoalName { get; set; }
    public string? Notes { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
