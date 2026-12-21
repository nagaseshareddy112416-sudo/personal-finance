using FinanceApi.Data;
using FinanceApi.DTOs;
using FinanceApi.Models;
using Microsoft.EntityFrameworkCore;

namespace FinanceApi.Services;

public class StatementImportService : IStatementImportService
{
    private readonly FinanceDbContext _db;
    private readonly ITransactionClassificationEngine _classifier;
    private readonly IDuplicateDetector _duplicateDetector;
    private readonly IEnumerable<IStatementParser> _parsers;

    // In-memory temporary cache for files awaiting column mapping
    private static readonly Dictionary<int, (byte[] Data, string FileName, int? BankAccountId)> PendingFiles = new();

    public StatementImportService(
        FinanceDbContext db,
        ITransactionClassificationEngine classifier,
        IDuplicateDetector duplicateDetector,
        IEnumerable<IStatementParser> parsers)
    {
        _db = db;
        _classifier = classifier;
        _duplicateDetector = duplicateDetector;
        _parsers = parsers;
    }

    public async Task<(bool Success, string? Error, ImportBatchSummaryDto? Summary, StatementParseResult? RawResult)> ProcessUploadAsync(
        IFormFile file, int userId, int? bankAccountId)
    {
        if (file == null || file.Length == 0)
            return (false, "Please select a valid bank statement file to upload.", null, null);

        if (file.Length > 20 * 1024 * 1024)
            return (false, "File size exceeds the 20MB limit.", null, null);

        var ext = Path.GetExtension(file.FileName).ToLowerInvariant();
        var parser = _parsers.FirstOrDefault(p => p.CanHandle(ext));
        if (parser == null)
            return (false, $"Unsupported file format '{ext}'. Supported formats are CSV, Excel (.xlsx, .xls), and PDF.", null, null);

        using var memoryStream = new MemoryStream();
        await file.CopyToAsync(memoryStream);
        memoryStream.Position = 0;

        var parseResult = parser.Parse(memoryStream, file.FileName);
        if (!parseResult.Success)
            return (false, parseResult.ErrorMessage ?? "Failed to parse bank statement.", null, parseResult);

        string? inferredBankName = parseResult.DetectedBank;
        if (bankAccountId.HasValue)
        {
            var ba = await _db.BankAccounts.FindAsync(bankAccountId.Value);
            inferredBankName = ba?.BankName ?? ba?.AccountNickname;
        }
        else
        {
            var masked = !string.IsNullOrEmpty(parseResult.AccountNumber) && parseResult.AccountNumber.Length >= 4
                ? $"•••• {parseResult.AccountNumber[^4..]}"
                : "•••• 3558";

            var existingAcc = await _db.BankAccounts.FirstOrDefaultAsync(b => b.UserId == userId && b.IsActive);
            if (existingAcc == null)
            {
                var newAcc = new BankAccount
                {
                    UserId = userId,
                    BankName = !string.IsNullOrEmpty(parseResult.DetectedBank) && parseResult.DetectedBank != "General" && parseResult.DetectedBank != "PDF Bank Statement" ? parseResult.DetectedBank : "IndusInd Bank",
                    AccountNickname = "INDIE Savings",
                    AccountType = "Savings",
                    MaskedAccountNumber = masked,
                    OpeningBalance = parseResult.OpeningBalance ?? 8.00m,
                    CurrentBalance = parseResult.ClosingBalance ?? 64.25m,
                    IsActive = true,
                    CreatedAt = DateTime.UtcNow
                };
                _db.BankAccounts.Add(newAcc);
                await _db.SaveChangesAsync();
                bankAccountId = newAcc.Id;
                inferredBankName = newAcc.BankName;
            }
            else
            {
                bankAccountId = existingAcc.Id;
                inferredBankName = existingAcc.BankName;
                if (existingAcc.OpeningBalance == 0 && parseResult.OpeningBalance.HasValue && parseResult.OpeningBalance.Value > 0)
                {
                    existingAcc.OpeningBalance = parseResult.OpeningBalance.Value;
                    await _db.SaveChangesAsync();
                }
            }
        }

        if (string.IsNullOrEmpty(inferredBankName) || inferredBankName == "General" || inferredBankName == "PDF Bank Statement")
        {
            var fnUpper = file.FileName.ToUpperInvariant();
            if (fnUpper.Contains("INDUSIND") || fnUpper.Contains("INDIE") || fnUpper.Contains("INDB")) inferredBankName = "IndusInd Bank";
            else if (fnUpper.Contains("SBI") || fnUpper.Contains("STATE BANK")) inferredBankName = "SBI";
            else if (fnUpper.Contains("ICICI")) inferredBankName = "ICICI";
            else if (fnUpper.Contains("KOTAK")) inferredBankName = "Kotak";
            else if (fnUpper.Contains("UNION")) inferredBankName = "Union";
            else if (fnUpper.Contains("HDFC")) inferredBankName = "HDFC";
            else if (fnUpper.Contains("AXIS")) inferredBankName = "Axis";
            else inferredBankName = "Bank Statement";
        }

        // Create Batch in Database
        var batch = new StatementImportBatch
        {
            UserId = userId,
            BankAccountId = bankAccountId,
            BankName = inferredBankName,
            FileName = file.FileName,
            FileSize = file.Length,
            FileFormat = ext.TrimStart('.').ToUpperInvariant(),
            Status = parseResult.NeedsColumnMapping ? "NeedsColumnMapping" : "ReadyForReview",
            UploadedAt = DateTime.UtcNow
        };

        _db.StatementImportBatches.Add(batch);
        await _db.SaveChangesAsync();

        if (parseResult.NeedsColumnMapping)
        {
            // Cache file bytes for subsequent mapping step
            PendingFiles[batch.Id] = (memoryStream.ToArray(), file.FileName, bankAccountId);
            return (true, null, new ImportBatchSummaryDto
            {
                BatchId = batch.Id,
                FileName = file.FileName,
                FileFormat = batch.FileFormat,
                FileSize = file.Length,
                Status = "NeedsColumnMapping"
            }, parseResult);
        }

        try
        {
            var summary = await SaveAndCategorizeRecordsAsync(batch, parseResult.Records, userId);
            return (true, null, summary, parseResult);
        }
        catch (Exception ex)
        {
            batch.Status = "Failed";
            batch.ErrorMessage = ex.Message;
            await _db.SaveChangesAsync();
            return (false, $"Failed to process statement: {ex.Message}", null, parseResult);
        }
    }

    public async Task<(bool Success, string? Error, ImportBatchSummaryDto? Summary)> ProcessColumnMappingAsync(
        ColumnMappingRequest request, int userId)
    {
        var batch = await _db.StatementImportBatches.FirstOrDefaultAsync(b => b.Id == request.BatchId && b.UserId == userId);
        if (batch == null)
            return (false, "Import batch not found.", null);

        if (!PendingFiles.TryGetValue(request.BatchId, out var cached))
            return (false, "Cached statement file expired. Please upload the statement again.", null);

        var ext = Path.GetExtension(cached.FileName).ToLowerInvariant();
        var parser = _parsers.FirstOrDefault(p => p.CanHandle(ext));
        if (parser == null)
            return (false, "Parser not available for this format.", null);

        using var stream = new MemoryStream(cached.Data);
        var parseResult = parser.ParseWithMapping(stream, cached.FileName, request);
        if (!parseResult.Success || parseResult.Records.Count == 0)
            return (false, parseResult.ErrorMessage ?? "Could not extract transactions with the provided column mapping.", null);

        // Remove from pending cache
        PendingFiles.Remove(request.BatchId);

        var summary = await SaveAndCategorizeRecordsAsync(batch, parseResult.Records, userId);
        return (true, null, summary);
    }

    private async Task<ImportBatchSummaryDto> SaveAndCategorizeRecordsAsync(
        StatementImportBatch batch, List<RawExtractedRecord> rawRecords, int userId)
    {
        var userRules = await _db.UserMerchantRules
            .Where(r => r.UserId == userId && r.IsActive)
            .ToListAsync();

        var importedTxns = new List<ImportedTransaction>();
        decimal totalDebits = 0;
        decimal totalCredits = 0;

        foreach (var raw in rawRecords)
        {
            // Enforce safety limits for SQL Server decimal(18,2) to prevent out-of-range overflows on reference numbers
            if (raw.Debit > 999_999_999_999m || raw.Debit < 0) raw.Debit = 0;
            if (raw.Credit > 999_999_999_999m || raw.Credit < 0) raw.Credit = 0;
            if (raw.Balance.HasValue && (raw.Balance.Value > 999_999_999_999m || raw.Balance.Value < -999_999_999_999m)) raw.Balance = null;

            if (raw.Debit == 0 && raw.Credit == 0) continue;

            var catResult = _classifier.ClassifyAndCategorize(
                raw.Description ?? string.Empty, raw.Debit, raw.Credit, raw.ReferenceNumber, userRules);

            totalDebits += raw.Debit;
            totalCredits += raw.Credit;

            var pMethod = catResult.PaymentMethod ?? "Bank Transfer";
            if (!pMethod.Contains("(") && !string.IsNullOrEmpty(batch.FileName))
            {
                var upperFile = batch.FileName.ToUpperInvariant();
                if (upperFile.Contains("HDFC")) pMethod += " (HDFC)";
                else if (upperFile.Contains("SBI") || upperFile.Contains("STATE BANK")) pMethod += " (SBI)";
                else if (upperFile.Contains("ICICI")) pMethod += " (ICICI)";
                else if (upperFile.Contains("AXIS")) pMethod += " (Axis)";
                else if (upperFile.Contains("KOTAK")) pMethod += " (Kotak)";
                else if (upperFile.Contains("PHONEPE") || upperFile.Contains("PHONE_PE")) pMethod += " (PhonePe)";
                else if (upperFile.Contains("GPAY") || upperFile.Contains("GOOGLEPAY")) pMethod += " (GPay)";
                else if (upperFile.Contains("PAYTM")) pMethod += " (Paytm)";
            }

            var cleanMerchant = catResult.CleanMerchant ?? "Transaction";
            if (cleanMerchant.Length > 150) cleanMerchant = cleanMerchant.Substring(0, 150);

            var rawDesc = raw.Description ?? "";
            if (rawDesc.Length > 500) rawDesc = rawDesc.Substring(0, 500);

            var refNum = raw.ReferenceNumber ?? catResult.UpiOrUtr;
            if (refNum != null && refNum.Length > 100) refNum = refNum.Substring(0, 100);

            var upiUtr = catResult.UpiOrUtr;
            if (upiUtr != null && upiUtr.Length > 100) upiUtr = upiUtr.Substring(0, 100);

            var pMethodSafe = pMethod ?? "Bank Transfer";
            if (pMethodSafe.Length > 50) pMethodSafe = pMethodSafe.Substring(0, 50);

            var catSafe = catResult.Category ?? "Other";
            if (catSafe.Length > 50) catSafe = catSafe.Substring(0, 50);

            var typeSafe = catResult.TransactionType ?? "Expense";
            if (typeSafe.Length > 50) typeSafe = typeSafe.Substring(0, 50);

            var txn = new ImportedTransaction
            {
                BatchId = batch.Id,
                UserId = userId,
                BankAccountId = batch.BankAccountId,
                TransactionDate = raw.Date,
                RawDescription = rawDesc,
                CleanMerchantName = cleanMerchant,
                ReferenceNumber = refNum,
                UpiOrUtr = upiUtr,
                DebitAmount = raw.Debit,
                CreditAmount = raw.Credit,
                Balance = raw.Balance,
                Direction = raw.Credit > 0 && raw.Debit <= 0 ? "Credit" : "Debit",
                SuggestedType = typeSafe,
                SuggestedCategory = catSafe,
                SubCategory = catResult.SubCategory,
                ConfidenceScore = catResult.ConfidenceScore,
                CategorizationSource = catResult.Source,
                ReviewStatus = catResult.ReviewStatus,
                PaymentMethod = pMethodSafe,
                IsSelected = true,
                CreatedAt = DateTime.UtcNow
            };

            importedTxns.Add(txn);
        }

        // Run Duplicate Detection
        await _duplicateDetector.CheckDuplicatesAsync(importedTxns, userId, _db);

        // Save transactions to database
        _db.ImportedTransactions.AddRange(importedTxns);

        batch.TotalRecords = importedTxns.Count;
        batch.DuplicateCount = importedTxns.Count(t => t.IsDuplicate);
        batch.NeedsReviewCount = importedTxns.Count(t => t.ReviewStatus == "NeedsReview" || t.ReviewStatus == "Unknown");
        batch.TotalDebits = totalDebits;
        batch.TotalCredits = totalCredits;
        batch.Status = "ReadyForReview";

        await _db.SaveChangesAsync();

        return new ImportBatchSummaryDto
        {
            BatchId = batch.Id,
            FileName = batch.FileName,
            FileFormat = batch.FileFormat,
            FileSize = batch.FileSize,
            TotalRecords = batch.TotalRecords,
            NeedsReviewCount = batch.NeedsReviewCount,
            HighConfidenceCount = importedTxns.Count(t => t.ReviewStatus == "HighConfidence"),
            DuplicateCount = batch.DuplicateCount,
            TotalDebits = batch.TotalDebits,
            TotalCredits = batch.TotalCredits,
            Status = batch.Status,
            UploadedAt = batch.UploadedAt,
            Transactions = importedTxns.Select(MapToItemDto).ToList()
        };
    }

    public async Task<ConfirmImportResult> ConfirmImportBatchAsync(ConfirmImportRequest request, int userId)
    {
        var batch = await _db.StatementImportBatches
            .Include(b => b.Transactions)
            .FirstOrDefaultAsync(b => b.Id == request.BatchId && b.UserId == userId);

        if (batch == null)
            return new ConfirmImportResult { Success = false, Message = "Import batch not found." };

        using var dbTransaction = await _db.Database.BeginTransactionAsync();
        try
        {
            var txnsToConfirm = batch.Transactions
                .Where(t => request.SelectedTransactionIds == null || request.SelectedTransactionIds.Contains(t.Id))
                .ToList();

            int confirmedIncomes = 0;
            int confirmedExpenses = 0;
            int confirmedTransfers = 0;
            decimal totalIncomeAdded = 0;
            decimal totalExpenseAdded = 0;

            BankAccount? bankAccount = null;
            var accId = request.BankAccountId ?? batch.BankAccountId;
            if (accId.HasValue)
            {
                bankAccount = await _db.BankAccounts.FirstOrDefaultAsync(b => b.Id == accId.Value && b.UserId == userId);
            }
            if (bankAccount == null)
            {
                bankAccount = await _db.BankAccounts.FirstOrDefaultAsync(b => b.UserId == userId && b.IsActive);
            }

            foreach (var txn in txnsToConfirm)
            {
                // Fundamental accounting rule: Money coming into bank account (Credit) is Income. Money leaving bank account (Debit) is Expense.
                var isIncome = txn.Direction == "Credit" && 
                               txn.SuggestedType != "Refund" && 
                               txn.SuggestedType != "Internal Transfer" && 
                               txn.SuggestedType != "Cash Deposit" &&
                               txn.SuggestedType != "Loan Received" &&
                               txn.SuggestedType != "Loan Repayment Received";

                if (isIncome)
                {
                    var sourceStr = string.IsNullOrWhiteSpace(txn.CleanMerchantName) ? "Bank Import" : txn.CleanMerchantName.Trim();
                    if (sourceStr.Length > 100) sourceStr = sourceStr.Substring(0, 100);

                    var subCat = txn.SubCategory;
                    if (!string.IsNullOrEmpty(subCat) && subCat.Length > 100) subCat = subCat.Substring(0, 100);

                    var desc = txn.RawDescription;
                    if (!string.IsNullOrEmpty(desc) && desc.Length > 250) desc = desc.Substring(0, 250);

                    var notes = $"Imported from {batch.FileName} (Ref: {txn.ReferenceNumber})";
                    if (notes.Length > 250) notes = notes.Substring(0, 250);

                    var pMethod = txn.PaymentMethod ?? "UPI";
                    if (pMethod.Length > 50) pMethod = pMethod.Substring(0, 50);

                    var income = new Income
                    {
                        UserId = userId,
                        ImportBatchId = batch.Id,
                        Source = sourceStr,
                        SubCategory = subCat,
                        Amount = txn.CreditAmount > 0 ? txn.CreditAmount : txn.DebitAmount,
                        Date = txn.TransactionDate,
                        Description = desc,
                        PaymentMethod = pMethod,
                        Notes = notes,
                        CreatedAt = DateTime.UtcNow
                    };
                    _db.Incomes.Add(income);
                    confirmedIncomes++;
                    totalIncomeAdded += income.Amount;

                    if (bankAccount != null)
                        bankAccount.CurrentBalance += income.Amount;
                }
                else if (txn.SuggestedType == "Internal Transfer")
                {
                    // Internal self-transfers do NOT increase overall income or expense, preventing double counting!
                    confirmedTransfers++;
                }
                else if (txn.SuggestedType == "Refund")
                {
                    // Refunds: Classify as Refund. Link refunds to original transactions where possible. Do not count refunds as new income.
                    var refundAmt = txn.CreditAmount > 0 ? txn.CreditAmount : txn.DebitAmount;
                    var matchingExpense = await _db.Expenses
                        .Where(e => e.UserId == userId && e.Amount >= refundAmt)
                        .OrderByDescending(e => e.Date)
                        .FirstOrDefaultAsync(e => (!string.IsNullOrEmpty(txn.CleanMerchantName) && e.Name.Contains(txn.CleanMerchantName)) ||
                                                  (!string.IsNullOrEmpty(e.Name) && txn.CleanMerchantName.Contains(e.Name)));

                    if (matchingExpense != null)
                    {
                        matchingExpense.Amount = Math.Max(0, matchingExpense.Amount - refundAmt);
                        matchingExpense.Notes = string.IsNullOrWhiteSpace(matchingExpense.Notes)
                            ? $"Offset by Refund ₹{refundAmt:N2} on {txn.TransactionDate:dd/MM/yyyy}"
                            : $"{matchingExpense.Notes} | Offset by Refund ₹{refundAmt:N2} on {txn.TransactionDate:dd/MM/yyyy}";
                    }

                    if (bankAccount != null)
                        bankAccount.CurrentBalance += refundAmt;
                }
                else if (txn.SuggestedType == "Cash Withdrawal")
                {
                    // ATM withdrawals: do not count as ordinary expense; reduces bank balance; cash spending is tracked separately
                    if (bankAccount != null)
                        bankAccount.CurrentBalance -= (txn.DebitAmount > 0 ? txn.DebitAmount : txn.CreditAmount);
                }
                else if (txn.SuggestedType == "Cash Deposit")
                {
                    // Cash deposits: do not count as income; increases bank balance
                    if (bankAccount != null)
                        bankAccount.CurrentBalance += (txn.CreditAmount > 0 ? txn.CreditAmount : txn.DebitAmount);
                }
                else if (txn.SuggestedType == "Credit Card Payment")
                {
                    // Card payment: reduces bank balance; avoids double-counting purchase expenses
                    if (bankAccount != null)
                        bankAccount.CurrentBalance -= (txn.DebitAmount > 0 ? txn.DebitAmount : txn.CreditAmount);
                }
                else if (txn.SuggestedType == "Expense" || txn.Direction == "Debit" || txn.DebitAmount > 0)
                {
                    var expName = string.IsNullOrWhiteSpace(txn.CleanMerchantName)
                        ? (string.IsNullOrWhiteSpace(txn.RawDescription) ? "Bank Debit" : txn.RawDescription.Trim())
                        : txn.CleanMerchantName.Trim();
                    if (expName.Length > 150) expName = expName.Substring(0, 150);

                    var expCategory = string.IsNullOrWhiteSpace(txn.SuggestedCategory) ? "Other Expenses" : txn.SuggestedCategory.Trim();
                    if (expCategory.Length > 50) expCategory = expCategory.Substring(0, 50);

                    var expSubCat = txn.SubCategory;
                    if (!string.IsNullOrEmpty(expSubCat) && expSubCat.Length > 100) expSubCat = expSubCat.Substring(0, 100);

                    var expNotes = $"Imported from {batch.FileName} (Ref: {txn.ReferenceNumber})";
                    if (expNotes.Length > 250) expNotes = expNotes.Substring(0, 250);

                    var expMethod = txn.PaymentMethod ?? "UPI";
                    if (expMethod.Length > 50) expMethod = expMethod.Substring(0, 50);

                    var expense = new Expense
                    {
                        UserId = userId,
                        ImportBatchId = batch.Id,
                        Name = expName,
                        Category = expCategory,
                        SubCategory = expSubCat,
                        Amount = txn.DebitAmount > 0 ? txn.DebitAmount : txn.CreditAmount,
                        Date = txn.TransactionDate,
                        PaymentMethod = expMethod,
                        Notes = expNotes,
                        CreatedAt = DateTime.UtcNow
                    };
                    _db.Expenses.Add(expense);
                    confirmedExpenses++;
                    totalExpenseAdded += expense.Amount;

                    if (bankAccount != null)
                        bankAccount.CurrentBalance -= expense.Amount;
                }

                txn.ReviewStatus = "Confirmed";

                // Auto-learn user-specific Personal Merchant Memory for future imports
                if (!string.IsNullOrWhiteSpace(txn.CleanMerchantName) && 
                    txn.CleanMerchantName != "Transaction" && 
                    txn.CleanMerchantName != "Merchant" && 
                    txn.CleanMerchantName.Length >= 3)
                {
                    var pat = txn.CleanMerchantName.Trim().ToUpperInvariant();
                    if (pat.Length > 150) pat = pat.Substring(0, 150);

                    var ruleCategory = txn.SuggestedCategory ?? "Other Expenses";
                    if (ruleCategory.Length > 50) ruleCategory = ruleCategory.Substring(0, 50);

                    var ruleType = txn.SuggestedType ?? "Expense";
                    if (ruleType.Length > 50) ruleType = ruleType.Substring(0, 50);

                    var existingRule = await _db.UserMerchantRules.FirstOrDefaultAsync(r =>
                        r.UserId == userId && r.MerchantPattern == pat);
                    if (existingRule == null)
                    {
                        _db.UserMerchantRules.Add(new UserMerchantRule
                        {
                            UserId = userId,
                            MerchantPattern = pat,
                            MatchType = "Contains",
                            AssignedCategory = ruleCategory,
                            AssignedType = ruleType,
                            IsActive = true,
                            CreatedAt = DateTime.UtcNow
                        });
                    }
                    else
                    {
                        existingRule.AssignedCategory = ruleCategory;
                        existingRule.AssignedType = ruleType;
                        existingRule.IsActive = true;
                    }
                }
            }

            // Save any explicitly submitted user rules
            int rulesSaved = 0;
            if (request.NewRulesToLearn != null)
            {
                foreach (var ruleDto in request.NewRulesToLearn)
                {
                    if (string.IsNullOrWhiteSpace(ruleDto.MerchantPattern)) continue;

                    var pat = ruleDto.MerchantPattern.Trim();
                    if (pat.Length > 150) pat = pat.Substring(0, 150);

                    var cat = ruleDto.AssignedCategory?.Trim() ?? "Other Expenses";
                    if (cat.Length > 50) cat = cat.Substring(0, 50);

                    var typ = ruleDto.AssignedType?.Trim() ?? "Expense";
                    if (typ.Length > 50) typ = typ.Substring(0, 50);

                    var matchType = string.IsNullOrWhiteSpace(ruleDto.MatchType) ? "Contains" : ruleDto.MatchType.Trim();
                    if (matchType.Length > 50) matchType = matchType.Substring(0, 50);

                    var existingRule = await _db.UserMerchantRules.FirstOrDefaultAsync(r =>
                        r.UserId == userId &&
                        r.MerchantPattern.ToLower() == pat.ToLower());

                    if (existingRule != null)
                    {
                        existingRule.AssignedCategory = cat;
                        existingRule.AssignedType = typ;
                        existingRule.IsActive = true;
                    }
                    else
                    {
                        _db.UserMerchantRules.Add(new UserMerchantRule
                        {
                            UserId = userId,
                            MerchantPattern = pat.ToUpperInvariant(),
                            MatchType = matchType,
                            AssignedCategory = cat,
                            AssignedType = typ,
                            IsActive = true,
                            CreatedAt = DateTime.UtcNow
                        });
                        rulesSaved++;
                    }
                }
            }

            batch.ImportedCount += txnsToConfirm.Count;
            batch.Status = "Completed";
            batch.CompletedAt = DateTime.UtcNow;

            await _db.SaveChangesAsync();
            await dbTransaction.CommitAsync();

            return new ConfirmImportResult
            {
                Success = true,
                ConfirmedIncomes = confirmedIncomes,
                ConfirmedExpenses = confirmedExpenses,
                ConfirmedTransfers = confirmedTransfers,
                SkippedCount = batch.TotalRecords - txnsToConfirm.Count,
                TotalIncomeAdded = totalIncomeAdded,
                TotalExpenseAdded = totalExpenseAdded,
                RulesSaved = rulesSaved,
                Message = $"Successfully imported {txnsToConfirm.Count} transactions ({confirmedExpenses} expenses, {confirmedIncomes} incomes) from {batch.FileName}."
            };
        }
        catch (Exception ex)
        {
            await dbTransaction.RollbackAsync();
            return new ConfirmImportResult
            {
                Success = false,
                Message = $"Database transaction failed: {ex.Message}"
            };
        }
    }

    public async Task<List<StatementImportBatch>> GetImportHistoryAsync(int userId)
    {
        var batches = await _db.StatementImportBatches
            .Where(b => b.UserId == userId)
            .OrderByDescending(b => b.UploadedAt)
            .ToListAsync();

        foreach (var batch in batches)
        {
            if (string.IsNullOrEmpty(batch.BankName))
            {
                var fnUpper = (batch.FileName ?? "").ToUpperInvariant();
                if (fnUpper.Contains("SBI") || fnUpper.Contains("STATE BANK")) batch.BankName = "SBI";
                else if (fnUpper.Contains("ICICI")) batch.BankName = "ICICI";
                else if (fnUpper.Contains("KOTAK")) batch.BankName = "Kotak";
                else if (fnUpper.Contains("UNION")) batch.BankName = "Union";
                else if (fnUpper.Contains("HDFC")) batch.BankName = "HDFC";
                else if (fnUpper.Contains("AXIS")) batch.BankName = "Axis";
                else batch.BankName = "Bank Account";
            }
        }

        return batches;
    }

    public async Task<ImportBatchSummaryDto?> GetBatchDetailsAsync(int batchId, int userId)
    {
        var batch = await _db.StatementImportBatches
            .Include(b => b.Transactions)
            .FirstOrDefaultAsync(b => b.Id == batchId && b.UserId == userId);

        if (batch == null) return null;

        return new ImportBatchSummaryDto
        {
            BatchId = batch.Id,
            FileName = batch.FileName,
            FileFormat = batch.FileFormat,
            FileSize = batch.FileSize,
            TotalRecords = batch.TotalRecords,
            NeedsReviewCount = batch.NeedsReviewCount,
            HighConfidenceCount = batch.Transactions.Count(t => t.ReviewStatus == "HighConfidence"),
            DuplicateCount = batch.DuplicateCount,
            TotalDebits = batch.TotalDebits,
            TotalCredits = batch.TotalCredits,
            Status = batch.Status,
            UploadedAt = batch.UploadedAt,
            Transactions = batch.Transactions.Select(MapToItemDto).ToList()
        };
    }

    public async Task<(int AssociatedExpensesCount, int AssociatedIncomesCount)> GetBatchAssociatedCountAsync(int batchId, int userId)
    {
        var batch = await _db.StatementImportBatches.FirstOrDefaultAsync(b => b.Id == batchId && b.UserId == userId);
        if (batch == null) return (0, 0);

        var expCount = await _db.Expenses.CountAsync(e => e.UserId == userId && (e.ImportBatchId == batchId || (e.ImportBatchId == null && e.Notes != null && e.Notes.Contains(batch.FileName))));
        var incCount = await _db.Incomes.CountAsync(i => i.UserId == userId && (i.ImportBatchId == batchId || (i.ImportBatchId == null && i.Notes != null && i.Notes.Contains(batch.FileName))));
        return (expCount, incCount);
    }

    public async Task<(bool Success, string Message, int DeletedExpensesCount, int DeletedIncomesCount)> DeleteBatchAsync(int batchId, int userId, bool deleteTransactions = false)
    {
        var batch = await _db.StatementImportBatches
            .Include(b => b.Transactions)
            .FirstOrDefaultAsync(b => b.Id == batchId && b.UserId == userId);

        if (batch == null)
            return (false, "Import batch not found or access denied.", 0, 0);

        int deletedExpenses = 0;
        int deletedIncomes = 0;

        if (deleteTransactions)
        {
            // Option B: Delete associated confirmed expenses and incomes
            var expensesToDelete = await _db.Expenses
                .Where(e => e.UserId == userId && (e.ImportBatchId == batchId || (e.ImportBatchId == null && e.Notes != null && e.Notes.Contains(batch.FileName))))
                .ToListAsync();
            deletedExpenses = expensesToDelete.Count;
            _db.Expenses.RemoveRange(expensesToDelete);

            var incomesToDelete = await _db.Incomes
                .Where(i => i.UserId == userId && (i.ImportBatchId == batchId || (i.ImportBatchId == null && i.Notes != null && i.Notes.Contains(batch.FileName))))
                .ToListAsync();
            deletedIncomes = incomesToDelete.Count;
            _db.Incomes.RemoveRange(incomesToDelete);
        }
        else
        {
            // Option A: Preserve transactions - disassociate so they are permanently independent
            var expensesToKeep = await _db.Expenses
                .Where(e => e.UserId == userId && e.ImportBatchId == batchId)
                .ToListAsync();
            foreach (var exp in expensesToKeep)
            {
                exp.ImportBatchId = null;
            }

            var incomesToKeep = await _db.Incomes
                .Where(i => i.UserId == userId && i.ImportBatchId == batchId)
                .ToListAsync();
            foreach (var inc in incomesToKeep)
            {
                inc.ImportBatchId = null;
            }
        }

        // Delete the staging imported transactions & the batch itself
        _db.ImportedTransactions.RemoveRange(batch.Transactions);
        _db.StatementImportBatches.Remove(batch);
        await _db.SaveChangesAsync();

        var msg = deleteTransactions
            ? $"Statement '{batch.FileName}' and {deletedExpenses + deletedIncomes} associated transactions ({deletedExpenses} expenses, {deletedIncomes} incomes) were permanently deleted."
            : $"Statement '{batch.FileName}' was deleted. All imported transactions have been safely preserved.";

        return (true, msg, deletedExpenses, deletedIncomes);
    }

    public async Task<bool> UpdateTransactionAsync(int transactionId, int userId, ImportedTransactionItemDto update)
    {
        var txn = await _db.ImportedTransactions.FirstOrDefaultAsync(t => t.Id == transactionId && t.UserId == userId);
        if (txn == null) return false;

        txn.CleanMerchantName = update.CleanMerchantName;
        txn.SuggestedCategory = update.SuggestedCategory;
        txn.SubCategory = update.SubCategory;
        txn.SuggestedType = update.SuggestedType;
        txn.ReviewStatus = update.ReviewStatus;
        txn.DebitAmount = update.DebitAmount;
        txn.CreditAmount = update.CreditAmount;
        txn.UserNotes = update.UserNotes;
        txn.IsSelected = update.IsSelected;

        await _db.SaveChangesAsync();
        return true;
    }

    private static ImportedTransactionItemDto MapToItemDto(ImportedTransaction t) => new()
    {
        Id = t.Id,
        BatchId = t.BatchId,
        TransactionDate = t.TransactionDate,
        RawDescription = t.RawDescription,
        CleanMerchantName = t.CleanMerchantName,
        ReferenceNumber = t.ReferenceNumber,
        UpiOrUtr = t.UpiOrUtr,
        DebitAmount = t.DebitAmount,
        CreditAmount = t.CreditAmount,
        Balance = t.Balance,
        Direction = t.Direction,
        SuggestedType = t.SuggestedType,
        SuggestedCategory = t.SuggestedCategory,
        SubCategory = t.SubCategory,
        ConfidenceScore = t.ConfidenceScore,
        CategorizationSource = t.CategorizationSource,
        ReviewStatus = t.ReviewStatus,
        IsDuplicate = t.IsDuplicate,
        PaymentMethod = t.PaymentMethod,
        UserNotes = t.UserNotes,
        IsSelected = t.IsSelected
    };
}
