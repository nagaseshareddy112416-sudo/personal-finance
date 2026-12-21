using FinanceApi.Data;
using FinanceApi.DTOs;
using FinanceApi.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace FinanceApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class StatementImportController : ControllerBase
{
    private readonly IStatementImportService _importService;
    private readonly FinanceDbContext _db;

    public StatementImportController(IStatementImportService importService, FinanceDbContext db)
    {
        _importService = importService;
        _db = db;
    }

    /// <summary>
    /// Upload and process a bank statement file (CSV, Excel .xlsx, PDF)
    /// </summary>
    [HttpPost("upload")]
    [Consumes("multipart/form-data")]
    public async Task<IActionResult> UploadStatement([FromForm] StatementUploadRequest request)
    {
        var file = request.File;
        var bankAccountId = request.BankAccountId;
        if (file == null || file.Length == 0)
            return BadRequest(new { success = false, message = "No statement file was uploaded." });

        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { success = false, message = "User is not authenticated." });
        int uid = userId.Value;

        try
        {
            var (success, error, summary, rawResult) = await _importService.ProcessUploadAsync(file, uid, bankAccountId);

            if (!success)
                return BadRequest(new { success = false, message = error });

            if (summary != null && summary.Status == "NeedsColumnMapping")
            {
                return Ok(new
                {
                    success = true,
                    needsColumnMapping = true,
                    batchId = summary.BatchId,
                    fileName = summary.FileName,
                    detectedHeaders = rawResult?.DetectedHeaders ?? new List<string>(),
                    sampleRows = rawResult?.SampleRows ?? new List<List<string>>()
                });
            }

            return Ok(new
            {
                success = true,
                needsColumnMapping = false,
                data = summary
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { success = false, message = $"Failed to process statement: {ex.Message}" });
        }
    }

    /// <summary>
    /// Apply custom column mapping for unfamiliar statement formats
    /// </summary>
    [HttpPost("map-columns")]
    public async Task<IActionResult> MapColumns([FromBody] ColumnMappingRequest request)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { success = false, message = "User is not authenticated." });
        int uid = userId.Value;

        var (success, error, summary) = await _importService.ProcessColumnMappingAsync(request, uid);

        if (!success)
            return BadRequest(new { success = false, message = error });

        return Ok(new { success = true, data = summary });
    }

    /// <summary>
    /// Confirm and atomic commit of selected transactions into Incomes, Expenses, and Bank Accounts
    /// </summary>
    [HttpPost("confirm")]
    public async Task<IActionResult> ConfirmImport([FromBody] ConfirmImportRequest request)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { success = false, message = "User is not authenticated." });
        int uid = userId.Value;

        var result = await _importService.ConfirmImportBatchAsync(request, uid);

        if (!result.Success)
            return BadRequest(new { success = false, message = result.Message });

        return Ok(new { success = true, data = result });
    }

    /// <summary>
    /// Get import history batches for current user
    /// </summary>
    [HttpGet("history")]
    public async Task<IActionResult> GetHistory()
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { success = false, message = "User is not authenticated." });
        int uid = userId.Value;

        var history = await _importService.GetImportHistoryAsync(uid);
        return Ok(new { success = true, data = history });
    }

    /// <summary>
    /// Get batch review transactions
    /// </summary>
    [HttpGet("batches/{id}")]
    public async Task<IActionResult> GetBatch(int id)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { success = false, message = "User is not authenticated." });
        int uid = userId.Value;

        var batch = await _importService.GetBatchDetailsAsync(id, uid);
        if (batch == null)
            return NotFound(new { success = false, message = "Import batch not found." });

        return Ok(new { success = true, data = batch });
    }

    /// <summary>
    /// Get associated transaction count before deleting an import batch
    /// </summary>
    [HttpGet("batches/{id}/impact")]
    public async Task<IActionResult> GetDeleteImpact(int id)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { success = false, message = "User is not authenticated." });
        int uid = userId.Value;

        var (expCount, incCount) = await _importService.GetBatchAssociatedCountAsync(id, uid);
        return Ok(new
        {
            success = true,
            batchId = id,
            associatedExpensesCount = expCount,
            associatedIncomesCount = incCount,
            totalAssociatedTransactions = expCount + incCount
        });
    }

    /// <summary>
    /// Delete an import batch with optional transaction deletion
    /// </summary>
    [HttpDelete("batches/{id}")]
    public async Task<IActionResult> DeleteBatch(int id, [FromQuery] bool deleteTransactions = false)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { success = false, message = "User is not authenticated." });
        int uid = userId.Value;

        var (success, message, deletedExpenses, deletedIncomes) = await _importService.DeleteBatchAsync(id, uid, deleteTransactions);
        if (!success)
            return NotFound(new { success = false, message });

        return Ok(new
        {
            success = true,
            message,
            deletedExpensesCount = deletedExpenses,
            deletedIncomesCount = deletedIncomes,
            totalDeleted = deletedExpenses + deletedIncomes
        });
    }

    /// <summary>
    /// Edit an extracted transaction before confirming
    /// </summary>
    [HttpPut("transactions/{id}")]
    public async Task<IActionResult> UpdateTransaction(int id, [FromBody] ImportedTransactionItemDto update)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { success = false, message = "User is not authenticated." });
        int uid = userId.Value;

        var ok = await _importService.UpdateTransactionAsync(id, uid, update);
        if (!ok)
            return NotFound(new { success = false, message = "Transaction not found." });

        return Ok(new { success = true, message = "Transaction updated successfully." });
    }

    /// <summary>
    /// Smart Reports: Aggregate metrics on imported statements
    /// </summary>
    [HttpGet("reports")]
    public async Task<IActionResult> GetImportReports()
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { success = false, message = "User is not authenticated." });
        int uid = userId.Value;

        var batches = await _db.StatementImportBatches
            .Where(b => b.UserId == uid && b.Status == "Completed")
            .ToListAsync();

        var confirmedTxns = await _db.ImportedTransactions
            .Where(t => t.UserId == uid && t.ReviewStatus == "Confirmed")
            .ToListAsync();

        var totalImportedIncome = confirmedTxns.Where(t => t.SuggestedType == "Income").Sum(t => t.CreditAmount > 0 ? t.CreditAmount : t.DebitAmount);
        var totalImportedExpense = confirmedTxns.Where(t => t.SuggestedType == "Expense" || t.SuggestedType == "Cash Withdrawal").Sum(t => t.DebitAmount > 0 ? t.DebitAmount : t.CreditAmount);

        var topMerchants = confirmedTxns
            .Where(t => !string.IsNullOrEmpty(t.CleanMerchantName) && (t.SuggestedType == "Expense" || t.SuggestedType == "Cash Withdrawal"))
            .GroupBy(t => t.CleanMerchantName)
            .Select(g => new
            {
                Merchant = g.Key,
                Count = g.Count(),
                TotalSpent = g.Sum(x => x.DebitAmount > 0 ? x.DebitAmount : x.CreditAmount)
            })
            .OrderByDescending(x => x.TotalSpent)
            .Take(5)
            .ToList();

        var categoryBreakdown = confirmedTxns
            .Where(t => t.SuggestedType == "Expense" || t.SuggestedType == "Cash Withdrawal")
            .GroupBy(t => t.SuggestedCategory)
            .Select(g => new
            {
                Category = g.Key,
                Count = g.Count(),
                TotalAmount = g.Sum(x => x.DebitAmount > 0 ? x.DebitAmount : x.CreditAmount)
            })
            .OrderByDescending(x => x.TotalAmount)
            .ToList();

        return Ok(new
        {
            success = true,
            data = new
            {
                totalStatementsProcessed = batches.Count,
                totalTransactionsImported = confirmedTxns.Count,
                totalImportedIncome,
                totalImportedExpense,
                topMerchants,
                categoryBreakdown
            }
        });
    }
}
