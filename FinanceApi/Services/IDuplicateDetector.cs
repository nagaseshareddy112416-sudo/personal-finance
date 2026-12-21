using FinanceApi.Data;
using FinanceApi.Models;
using Microsoft.EntityFrameworkCore;

namespace FinanceApi.Services;

public interface IDuplicateDetector
{
    Task CheckDuplicatesAsync(List<ImportedTransaction> transactions, int userId, FinanceDbContext context);
}

public class DuplicateDetector : IDuplicateDetector
{
    public async Task CheckDuplicatesAsync(List<ImportedTransaction> transactions, int userId, FinanceDbContext context)
    {
        // 1. Fetch existing reference numbers from previous imported transactions
        var existingRefs = await context.ImportedTransactions
            .Where(t => t.UserId == userId && t.ReviewStatus == "Confirmed" && !string.IsNullOrEmpty(t.ReferenceNumber))
            .Select(t => t.ReferenceNumber!)
            .ToListAsync();

        var existingRefSet = new HashSet<string>(existingRefs, StringComparer.OrdinalIgnoreCase);

        // 2. Fetch existing expenses and incomes to compare FOR THIS USER ONLY
        var existingExpenses = await context.Expenses
            .Where(e => e.UserId == userId)
            .Select(e => new { e.Id, e.Date, e.Amount, e.Name })
            .ToListAsync();

        var existingIncomes = await context.Incomes
            .Where(i => i.UserId == userId)
            .Select(i => new { i.Id, i.Date, i.Amount, i.Source })
            .ToListAsync();

        foreach (var txn in transactions)
        {
            // Strong match: Reference Number / UTR
            if (!string.IsNullOrEmpty(txn.ReferenceNumber) && existingRefSet.Contains(txn.ReferenceNumber))
            {
                txn.IsDuplicate = true;
                txn.ReviewStatus = "Duplicate";
                txn.IsSelected = false;
                txn.UserNotes = "Duplicate transaction (matched Reference/UTR)";
                continue;
            }

            // Fuzzy match for Debits against Expenses
            if (txn.Direction == "Debit" && txn.DebitAmount > 0)
            {
                var match = existingExpenses.FirstOrDefault(e =>
                    e.Date.Date == txn.TransactionDate.Date &&
                    Math.Abs(e.Amount - txn.DebitAmount) < 0.01m);

                if (match != null)
                {
                    txn.IsDuplicate = true;
                    txn.ReviewStatus = "Duplicate";
                    txn.PossibleDuplicateOfId = match.Id;
                    txn.IsSelected = false;
                    txn.UserNotes = $"Possible duplicate of existing expense #{match.Id} ({match.Name} - ₹{match.Amount:N2})";
                }
            }
            // Fuzzy match for Credits against Incomes
            else if (txn.Direction == "Credit" && txn.CreditAmount > 0)
            {
                var match = existingIncomes.FirstOrDefault(i =>
                    i.Date.Date == txn.TransactionDate.Date &&
                    Math.Abs(i.Amount - txn.CreditAmount) < 0.01m);

                if (match != null)
                {
                    txn.IsDuplicate = true;
                    txn.ReviewStatus = "Duplicate";
                    txn.PossibleDuplicateOfId = match.Id;
                    txn.IsSelected = false;
                    txn.UserNotes = $"Possible duplicate of existing income #{match.Id} ({match.Source} - ₹{match.Amount:N2})";
                }
            }
        }
    }
}
