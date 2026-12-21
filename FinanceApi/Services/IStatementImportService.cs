using FinanceApi.DTOs;
using FinanceApi.Models;

namespace FinanceApi.Services;

public interface IStatementImportService
{
    Task<(bool Success, string? Error, ImportBatchSummaryDto? Summary, StatementParseResult? RawResult)> ProcessUploadAsync(
        IFormFile file, int userId, int? bankAccountId);

    Task<(bool Success, string? Error, ImportBatchSummaryDto? Summary)> ProcessColumnMappingAsync(
        ColumnMappingRequest request, int userId);

    Task<ConfirmImportResult> ConfirmImportBatchAsync(
        ConfirmImportRequest request, int userId);

    Task<List<StatementImportBatch>> GetImportHistoryAsync(int userId);

    Task<ImportBatchSummaryDto?> GetBatchDetailsAsync(int batchId, int userId);

    Task<(int AssociatedExpensesCount, int AssociatedIncomesCount)> GetBatchAssociatedCountAsync(int batchId, int userId);

    Task<(bool Success, string Message, int DeletedExpensesCount, int DeletedIncomesCount)> DeleteBatchAsync(int batchId, int userId, bool deleteTransactions = false);

    Task<bool> UpdateTransactionAsync(int transactionId, int userId, ImportedTransactionItemDto update);
}
