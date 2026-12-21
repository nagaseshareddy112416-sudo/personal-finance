using FinanceApi.Models;

namespace FinanceApi.Services;

public class CategorizationResult
{
    public string TransactionType { get; set; } = "Expense";
    public string Category { get; set; } = "Other";
    public string? SubCategory { get; set; }
    public string CleanMerchant { get; set; } = string.Empty;
    public double ConfidenceScore { get; set; } = 0.5;
    public string Source { get; set; } = "KeywordMatch";
    public string ReviewStatus { get; set; } = "NeedsReview";
    public string? PaymentMethod { get; set; } = "UPI";
    public string? UpiOrUtr { get; set; }
}

public interface ITransactionClassificationEngine
{
    CategorizationResult ClassifyAndCategorize(
        string rawDescription, 
        decimal debit, 
        decimal credit, 
        string? refNumber, 
        IEnumerable<UserMerchantRule>? userRules);
}
