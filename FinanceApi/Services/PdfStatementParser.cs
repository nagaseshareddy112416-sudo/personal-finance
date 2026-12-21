using System.Globalization;
using System.Text.RegularExpressions;
using UglyToad.PdfPig;
using FinanceApi.DTOs;

namespace FinanceApi.Services;

public class PdfStatementParser : IStatementParser
{
    // Regex matching Indian dates: 
    // e.g. 15 Nov, 2024 | Nov 15, 2024 | 15-Nov-2024 | 15/11/2024 | 15-11-2024 | 2024-11-15 | 15 Nov 2024
    private static readonly Regex DateExtractorRegex = new(
        @"(?i)\b(" +
        @"(?:(?:Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|May|Jun(?:e)?|Jul(?:y)?|Aug(?:ust)?|Sep(?:tember)?|Oct(?:ober)?|Nov(?:ember)?|Dec(?:ember)?)\s+[0-3]?\d(?:st|nd|rd|th)?,?\s+(?:19|20)?\d{2})" +
        @"|" +
        @"(?:[0-3]?\d[\s/-](?:Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|May|Jun(?:e)?|Jul(?:y)?|Aug(?:ust)?|Sep(?:tember)?|Oct(?:ober)?|Nov(?:ember)?|Dec(?:ember)?)[,\s/-]+(?:19|20)?\d{2})" +
        @"|" +
        @"(?:[0-3]?\d[/-][0-1]?\d[/-](?:19|20)?\d{2})" +
        @"|" +
        @"(?:(?:19|20)\d{2}[/-][0-1]?\d[/-][0-3]?\d)" +
        @")\b",
        RegexOptions.Compiled);

    // Regex matching standard Indian bank 3-column table amounts: [Withdrawal] [Deposits] [Balance] [CR/DR optional]
    // e.g.: 100 0 1173.96 CR | 0 20000 21005.96 CR | 76.00 0.00 64.25 | 0.00 991.00 1163.25
    private static readonly Regex TableThreeAmountsRegex = new(
        @"\b([\d,]+(?:\.\d{2}))\s+([\d,]+(?:\.\d{2}))\s+([\d,]+\.\d{2})\b(?:\s*(CR|DR))?",
        RegexOptions.Compiled | RegexOptions.IgnoreCase);

    // Regex matching currency amounts: e.g. ₹ 350.00 | ₹500 | INR 1,250.00 | 12500.00 | 450.50
    // Strictly bounds digits to at most 9 digits to prevent matching UTRs, card numbers, or transaction IDs
    private static readonly Regex AmountExtractorRegex = new(
        @"(?:(?:[₹\u20B9]|INR|Rs\.?)\s*)?\b\d{1,3}(?:,\d{2,3})*(?:\.\d{2})\b|" +
        @"(?:(?:[₹\u20B9]|INR|Rs\.?)\s*)\b\d{1,9}(?:,\d{2,3})*(?:\.\d{1,2})?\b|" +
        @"(?i)(?<=\b(?:DEBIT|CREDIT|DR|CR)\s+)\d{1,9}(?:,\d{2,3})*(?:\.\d{1,2})?\b|" +
        @"\b\d{1,9}\.\d{2}\b",
        RegexOptions.Compiled);

    // Regex matching bank references & UTR numbers
    private static readonly Regex UtrRegex = new(
        @"(?i)\b(?:UTR(?:\s*No\.?)?|Ref(?:\s*No\.?)?|Txn\s*ID|Transaction\s*ID)\s*[:\-]?\s*([A-Za-z0-9]{9,22})\b",
        RegexOptions.Compiled);

    // Regex for funding bank / wallet source (PhonePe style: "Paid by : SBI - 1234", "Transfer from HDFC Bank", etc.)
    private static readonly Regex FundingBankRegex = new(
        @"(?i)\b(?:Paid by|Transfer from|Credited to|Debited from|Bank|Account)\s*[:\-]?\s*([A-Za-z\s]+-\s*\d{3,4}|[A-Za-z\s]+Bank|[A-Za-z]+(?:\s+Wallet)?)\b",
        RegexOptions.Compiled);

    public bool CanHandle(string fileExtension)
    {
        return fileExtension.Equals(".pdf", StringComparison.OrdinalIgnoreCase);
    }

    public StatementParseResult Parse(Stream stream, string fileName)
    {
        try
        {
            stream.Position = 0;
            using var document = PdfDocument.Open(stream);
            var allLines = new List<string>();

            // Step 1: Reconstruct rows per page using visual Y-coordinate alignment
            foreach (var page in document.GetPages())
            {
                var words = page.GetWords().ToList();
                if (words.Count > 0)
                {
                    // Cluster words into rows based on vertical proximity (< 4.5 pt difference)
                    var sortedWords = words.OrderByDescending(w => w.BoundingBox.Bottom).ThenBy(w => w.BoundingBox.Left).ToList();
                    var lineBuckets = new List<(double Bottom, List<UglyToad.PdfPig.Content.Word> Words)>();
                    foreach (var w in sortedWords)
                    {
                        var idx = lineBuckets.FindIndex(b => Math.Abs(b.Bottom - w.BoundingBox.Bottom) < 4.5);
                        if (idx >= 0)
                        {
                            lineBuckets[idx].Words.Add(w);
                        }
                        else
                        {
                            lineBuckets.Add((w.BoundingBox.Bottom, new List<UglyToad.PdfPig.Content.Word> { w }));
                        }
                    }

                    var wordRows = lineBuckets
                        .OrderByDescending(b => b.Bottom)
                        .Select(b => string.Join(" ", b.Words.OrderBy(w => w.BoundingBox.Left).Select(w => w.Text.Trim())))
                        .Where(s => !string.IsNullOrWhiteSpace(s))
                        .ToList();

                    allLines.AddRange(wordRows);
                }
                else if (!string.IsNullOrWhiteSpace(page.Text))
                {
                    // Fallback to text lines if words extraction is empty
                    var rawLines = page.Text.Split(new[] { "\r\n", "\r", "\n" }, StringSplitOptions.RemoveEmptyEntries);
                    allLines.AddRange(rawLines.Select(l => l.Trim()));
                }
            }

            // Step 2: Try block-based parsing (PhonePe, Google Pay, multi-line statements)
            var records = ParseTransactionBlocks(allLines);

            // Step 3: If block parser found nothing, try line-by-line tabular parsing
            if (records.Count == 0)
            {
                records = ParseTabularLines(allLines);
            }

            // Step 4: If still nothing, try raw text lines from document.GetPages()
            if (records.Count == 0)
            {
                var rawTextLines = new List<string>();
                foreach (var page in document.GetPages())
                {
                    if (!string.IsNullOrWhiteSpace(page.Text))
                    {
                        var pageLines = page.Text.Split(new[] { "\r\n", "\r", "\n" }, StringSplitOptions.RemoveEmptyEntries);
                        rawTextLines.AddRange(pageLines.Select(l => l.Trim()));
                    }
                }
                records = ParseTransactionBlocks(rawTextLines);
                if (records.Count == 0)
                {
                    records = ParseTabularLines(rawTextLines);
                }
            }

            if (records.Count == 0)
            {
                return new StatementParseResult
                {
                    Success = false,
                    ErrorMessage = "Could not automatically extract transaction rows from this PDF statement. Please ensure it is a text-based bank statement, or convert it to CSV/Excel for seamless import."
                };
            }

            // Reconcile Debit vs Credit using statement balance movement
            decimal? openingBal = ExtractOpeningBalance(allLines);
            if (!openingBal.HasValue && records.Count > 0)
            {
                // Calculate opening balance before oldest transaction
                var oldest = records[^1];
                if (oldest.Balance.HasValue)
                {
                    openingBal = oldest.Balance.Value - oldest.Credit + oldest.Debit;
                }
            }

            ReconcileDebitCreditByBalanceMovement(records, openingBal);

            // Extract closing balance from newest record
            decimal? closingBal = records.Count > 0 && records[0].Balance.HasValue ? records[0].Balance : null;

            // Extract account number from lines
            string? accNumber = ExtractAccountNumber(allLines);

            // Detect primary bank or app from lines / records
            string detectedBank = DetectSourceBank(allLines, fileName);

            return new StatementParseResult
            {
                Success = true,
                Records = records,
                DetectedBank = detectedBank,
                OpeningBalance = openingBal,
                ClosingBalance = closingBal,
                AccountNumber = accNumber
            };
        }
        catch (Exception ex)
        {
            return new StatementParseResult
            {
                Success = false,
                ErrorMessage = $"Failed to parse PDF statement: {ex.Message}"
            };
        }
    }

    /// <summary>
    /// Parses transactions by grouping multi-line blocks that begin with a Date.
    /// Handles PhonePe, Paytm, Google Pay, and modern bank statement formats.
    /// </summary>
    private static List<RawExtractedRecord> ParseTransactionBlocks(List<string> lines)
    {
        var records = new List<RawExtractedRecord>();
        var currentBlock = new List<string>();
        DateTime? currentDate = null;
        string? currentRawDate = null;

        for (int i = 0; i < lines.Count; i++)
        {
            var line = lines[i].Trim();
            if (string.IsNullOrWhiteSpace(line)) continue;

            // Check if line contains a valid date
            bool isHeader = IsHeaderOrMetadataLine(line);
            if (isHeader)
            {
                if (currentDate.HasValue && currentBlock.Count > 0)
                {
                    var rec = TryBuildRecordFromBlock(currentDate.Value, currentRawDate ?? "", currentBlock);
                    if (rec != null) records.Add(rec);
                    currentDate = null;
                    currentRawDate = null;
                    currentBlock.Clear();
                }
                continue;
            }

            var dateMatch = DateExtractorRegex.Match(line);

            if (dateMatch.Success)
            {
                var parsedDate = CsvStatementParser.ParseDate(dateMatch.Value);
                if (parsedDate != null && parsedDate.Value.Year >= 2000 && parsedDate.Value.Year <= 2035)
                {
                    // Finalize preceding block if it contains an amount
                    if (currentDate.HasValue && currentBlock.Count > 0)
                    {
                        var rec = TryBuildRecordFromBlock(currentDate.Value, currentRawDate ?? "", currentBlock);
                        if (rec != null) records.Add(rec);
                    }

                    // Start new block
                    currentDate = parsedDate.Value;
                    currentRawDate = dateMatch.Value;
                    currentBlock = new List<string> { line };
                    continue;
                }
            }

            if (currentDate.HasValue)
            {
                currentBlock.Add(line);
            }
        }

        // Finalize the last block
        if (currentDate.HasValue && currentBlock.Count > 0)
        {
            var rec = TryBuildRecordFromBlock(currentDate.Value, currentRawDate ?? "", currentBlock);
            if (rec != null) records.Add(rec);
        }

        // Filter out non-transaction paragraphs or disclaimers
        records = records.Where(r => 
            !r.Description.Contains("RBI, vide its circular", StringComparison.OrdinalIgnoreCase) &&
            !r.Description.Contains("Deposit Insurance and Guarantee Corporation", StringComparison.OrdinalIgnoreCase) &&
            !r.Description.Contains("General Schedule of Features", StringComparison.OrdinalIgnoreCase) &&
            !r.Description.Contains("Commonly Used Narrations", StringComparison.OrdinalIgnoreCase) &&
            r.Description.Length < 350
        ).ToList();

        return records;
    }

    /// <summary>
    /// Converts an accumulated block of text lines into a structured transaction.
    /// </summary>
    private static RawExtractedRecord? TryBuildRecordFromBlock(DateTime date, string rawDate, List<string> blockLines)
    {
        var fullText = string.Join(" ", blockLines);

        decimal debit = 0;
        decimal credit = 0;
        decimal? balance = null;
        bool foundViaTablePattern = false;

        // 1. First priority: Check for standard Indian bank 3-amount table row: [Withdrawal] [Deposits] [Balance] [CR/DR]
        // Examples:
        // TFR S72141990 100 0 1173.96 CR -> Withdrawal=100, Deposits=0, Balance=1173.96
        // TFR S77794677 0 20000 21005.96 CR -> Withdrawal=0, Deposits=20000, Balance=21005.96
        // TFR S9022522 38 0 416.70 CR -> Withdrawal=38, Deposits=0, Balance=416.70
        var tableMatch = TableThreeAmountsRegex.Match(fullText);
        if (tableMatch.Success)
        {
            var wAmt = CsvStatementParser.ParseAmount(tableMatch.Groups[1].Value);
            var dAmt = CsvStatementParser.ParseAmount(tableMatch.Groups[2].Value);
            var bAmt = CsvStatementParser.ParseAmount(tableMatch.Groups[3].Value);

            if (wAmt > 0 && dAmt == 0)
            {
                debit = wAmt;
                credit = 0;
                balance = bAmt;
                foundViaTablePattern = true;
            }
            else if (dAmt > 0 && wAmt == 0)
            {
                credit = dAmt;
                debit = 0;
                balance = bAmt;
                foundViaTablePattern = true;
            }
            else if (wAmt > 0 && dAmt > 0)
            {
                debit = wAmt;
                credit = dAmt;
                balance = bAmt;
                foundViaTablePattern = true;
            }
        }

        // 2. Fallback to general block amount extraction if table pattern was not found
        if (!foundViaTablePattern)
        {
            var amountMatches = AmountExtractorRegex.Matches(fullText);
            if (amountMatches.Count == 0) return null;

            var validAmounts = new List<decimal>();
            foreach (Match m in amountMatches)
            {
                var val = CsvStatementParser.ParseAmount(m.Value);
                if (val > 0) validAmounts.Add(val);
            }

            if (validAmounts.Count == 0) return null;

            var upper = fullText.ToUpperInvariant();

            bool isCredit = upper.Contains("CREDIT") ||
                            upper.Contains("RECEIVED FROM") ||
                            upper.Contains("REFUND") ||
                            upper.Contains("CASHBACK") ||
                            upper.Contains("SALARY") ||
                            upper.Contains("INTEREST CREDITED") ||
                            upper.Contains("TRANSFER FROM");

            bool isDebit = upper.Contains("DEBIT") ||
                           upper.Contains("PAID TO") ||
                           upper.Contains("PAYMENT TO") ||
                           upper.Contains("TRANSFERRED TO") ||
                           upper.Contains("PURCHASE") ||
                           upper.Contains("BILL PAID") ||
                           upper.Contains("RECHARGE");

            if (validAmounts.Count == 1)
            {
                var amt = validAmounts[0];
                if (isCredit && !isDebit) credit = amt;
                else debit = amt;
            }
            else if (validAmounts.Count == 2)
            {
                var txnAmt = validAmounts[0];
                balance = validAmounts[1];
                if (isCredit && !isDebit) credit = txnAmt;
                else debit = txnAmt;
            }
            else if (validAmounts.Count >= 3)
            {
                debit = validAmounts[0];
                credit = validAmounts[1];
                balance = validAmounts[2];

                if (debit > 0 && credit > 0)
                {
                    if (isCredit) debit = 0;
                    else credit = 0;
                }
            }
        }

        if (debit == 0 && credit == 0) return null;

        // Extract Ref / UTR
        string? refNumber = null;
        var utrMatch = UtrRegex.Match(fullText);
        if (utrMatch.Success)
        {
            refNumber = utrMatch.Groups[1].Value.Trim();
        }
        else
        {
            var standaloneUtr = Regex.Match(fullText, @"\b([0-9]{12})\b");
            if (standaloneUtr.Success) refNumber = standaloneUtr.Groups[1].Value;
        }

        // Extract funding bank / account details
        string fundingBankTag = "";
        var bankMatch = FundingBankRegex.Match(fullText);
        if (bankMatch.Success)
        {
            fundingBankTag = $"[{bankMatch.Groups[1].Value.Trim()}] ";
        }

        // Clean description
        var allAmountMatches = AmountExtractorRegex.Matches(fullText);
        string description = CleanBlockDescription(blockLines, rawDate, allAmountMatches, fundingBankTag);

        return new RawExtractedRecord
        {
            Date = date,
            RawDateStr = rawDate,
            Description = description,
            Debit = debit,
            Credit = credit,
            Balance = balance,
            ReferenceNumber = refNumber
        };
    }

    /// <summary>
    /// Line-by-line tabular parsing for traditional bank statements (HDFC, SBI, ICICI, etc.)
    /// </summary>
    private static List<RawExtractedRecord> ParseTabularLines(List<string> lines)
    {
        var records = new List<RawExtractedRecord>();

        foreach (var line in lines)
        {
            var trimmed = line.Trim();
            if (IsHeaderOrMetadataLine(trimmed)) continue;

            var match = DateExtractorRegex.Match(trimmed);
            if (!match.Success) continue;

            var rawDate = match.Value;
            var date = CsvStatementParser.ParseDate(rawDate);
            if (date == null) continue;

            var amounts = AmountExtractorRegex.Matches(trimmed);
            if (amounts.Count == 0) continue;

            decimal debit = 0;
            decimal credit = 0;
            decimal? balance = null;

            if (amounts.Count >= 2)
            {
                var lastAmt = CsvStatementParser.ParseAmount(amounts[^1].Value);
                var secondLast = CsvStatementParser.ParseAmount(amounts[^2].Value);
                balance = lastAmt;

                var upper = trimmed.ToUpperInvariant();
                if (upper.Contains(" CR") || upper.Contains("CREDIT") || upper.Contains("SALARY") || upper.Contains("REFUND"))
                    credit = secondLast;
                else
                    debit = secondLast;

                if (amounts.Count >= 3)
                {
                    var thirdLast = CsvStatementParser.ParseAmount(amounts[^3].Value);
                    if (thirdLast > 0 && secondLast > 0)
                    {
                        debit = thirdLast;
                        credit = secondLast;
                    }
                }
            }
            else if (amounts.Count == 1)
            {
                var amt = CsvStatementParser.ParseAmount(amounts[0].Value);
                var upper = trimmed.ToUpperInvariant();
                if (upper.Contains(" CR") || upper.Contains("CREDIT") || upper.Contains("DEP"))
                    credit = amt;
                else
                    debit = amt;
            }

            if (debit == 0 && credit == 0) continue;

            // Description extraction
            string narration = trimmed;
            int dateIdx = trimmed.IndexOf(rawDate, StringComparison.Ordinal);
            if (dateIdx >= 0)
                narration = trimmed.Remove(dateIdx, rawDate.Length).Trim();

            // Strip amounts from narration
            foreach (Match amt in amounts)
            {
                int aIdx = narration.IndexOf(amt.Value, StringComparison.Ordinal);
                if (aIdx >= 0) narration = narration.Remove(aIdx, amt.Value.Length).Trim();
            }

            string? refNum = null;
            var utrMatch = Regex.Match(trimmed, @"\b([0-9]{12})\b");
            if (utrMatch.Success) refNum = utrMatch.Groups[1].Value;

            records.Add(new RawExtractedRecord
            {
                Date = date.Value,
                RawDateStr = rawDate,
                Description = string.IsNullOrWhiteSpace(narration) ? trimmed : narration,
                Debit = debit,
                Credit = credit,
                Balance = balance,
                ReferenceNumber = refNum
            });
        }

        return records;
    }

    private static string CleanBlockDescription(List<string> blockLines, string rawDate, MatchCollection amountMatches, string bankTag)
    {
        var cleanParts = new List<string>();

        foreach (var l in blockLines)
        {
            var line = l.Trim();
            if (string.IsNullOrWhiteSpace(line)) continue;
            if (IsHeaderOrMetadataLine(line)) continue;

            // Remove date string
            if (!string.IsNullOrEmpty(rawDate) && line.Contains(rawDate))
                line = line.Replace(rawDate, " ").Trim();

            // Remove timestamps like 02:30 pm, 11:15 AM
            line = Regex.Replace(line, @"\b\d{1,2}:\d{2}(?::\d{2})?(?:\s*[AaPp][Mm])?\b", " ");

            // Remove status & type words
            line = Regex.Replace(line, @"\b(?:DEBIT|CREDIT|COMPLETED|SUCCESS|FAILED)\b", " ", RegexOptions.IgnoreCase);

            // Remove transaction IDs and UTR numbers
            line = Regex.Replace(line, @"\b(?:Transaction\s*ID|Txn\s*ID|UTR(?:\s*No\.?)?)\s*[:\-]?\s*[A-Za-z0-9]+", " ", RegexOptions.IgnoreCase);

            // Remove "Paid by : Bank - 1234" or "Credited to : Bank - 1234"
            line = Regex.Replace(line, @"\b(?:Paid by|Transfer from|Credited to|Debited from)\s*[:\-]?\s*[A-Za-z\s]+(?:-\s*\d{3,4})?", " ", RegexOptions.IgnoreCase);

            // Remove currency amounts from line
            foreach (Match amt in amountMatches)
            {
                if (line.Contains(amt.Value))
                    line = line.Replace(amt.Value, " ").Trim();
            }

            // Remove bank table 3-amount pattern and tran types
            line = TableThreeAmountsRegex.Replace(line, " ").Trim();
            line = Regex.Replace(line, @"\b(?:TFR|CLG|CASH|MB|FT|NFT|RTG)\s+[A-Za-z0-9\-]+\b", " ", RegexOptions.IgnoreCase);
            line = Regex.Replace(line, @"\b(?:CR|DR)\b", " ", RegexOptions.IgnoreCase);

            // Clean up punctuation and whitespace
            line = Regex.Replace(line, @"\s+", " ").Trim(' ', '-', ':', ',', '|');
            if (!string.IsNullOrWhiteSpace(line) && line.Length > 2)
            {
                if (!cleanParts.Contains(line, StringComparer.OrdinalIgnoreCase))
                    cleanParts.Add(line);
            }
        }

        string mainDesc = cleanParts.Count > 0 ? string.Join(" - ", cleanParts) : "Transaction";
        return $"{bankTag}{mainDesc}".Trim();
    }

    private static bool IsHeaderOrMetadataLine(string line)
    {
        var upper = line.ToUpperInvariant();
        return upper.Contains("STATEMENT PERIOD") ||
               upper.Contains("PERIOD :") ||
               upper.Contains("PERIOD:") ||
               upper.Contains("GENERATED ON") ||
               upper.Contains("DATE OF BIRTH") ||
               upper.Contains("ACCOUNT OPENED") ||
               upper.Contains("PAGE ") ||
               upper.Contains("OPENING BALANCE") ||
               upper.Contains("CLOSING BALANCE") ||
               upper.Contains("TRANSACTION STATEMENT FOR") ||
               upper.Contains("SYSTEM GENERATED") ||
               upper.Contains("FOR ANY QUERIES") ||
               upper.Contains("CONTACT US") ||
               upper.Contains("SUPPORT.PHONEPE") ||
               upper.Contains("PHONEPE INTERNET") ||
               upper.Contains("REGISTERED OFFICE") ||
               upper.Contains("CIN :") ||
               upper.Contains("CIN:") ||
               upper.Contains("NOTE :") ||
               upper.Contains("DISCLAIMER") ||
               upper.Contains("DATE OF ISSUE") ||
               upper.Contains("CUSTOMER ID") ||
               upper.Contains("CUSTOMER INFORMATION") ||
               upper.Contains("BRANCH INFORMATION") ||
               upper.Contains("ACCOUNT INFORMATION") ||
               upper.Contains("ACCOUNT STATUS") ||
               upper.Contains("AVAILABLE BALANCE") ||
               upper.Contains("ACCOUNT NUMBER") ||
               upper.Contains("STATEMENT OF ACCOUNT") ||
               upper.Contains("DATE VALUE DATE") ||
               upper.Contains("GRAND TOTAL") ||
               upper.Contains("IMPORTANT MESSAGE") ||
               upper.Contains("ABBREVIATIONS USED") ||
               upper.Contains("RE-KYC DUE DATE") ||
               upper.Contains("COMMUNICATION ADDRESS") ||
               upper.Contains("NOMINATION") ||
               upper.Contains("MODE OF OPERATION") ||
               upper.Contains("ACCOUNT SCHEME") ||
               upper.Contains("CKYC:") ||
               upper.Contains("BRANCH SOL") ||
               upper.Contains("SWIFT CODE") ||
               upper.Contains("IFSC:") ||
               upper.Contains("PARTICULARS TRAN TYPE") ||
               upper.Contains("RBI, VIDE ITS CIRCULAR") ||
               upper.Contains("DEPOSIT INSURANCE") ||
               upper.Contains("COMMONLY USED NARRATIONS") ||
               upper.Contains("GENERAL SCHEDULE OF FEATURES") ||
               upper.Contains("GUIDELINES PERTAINING TO") ||
               upper.Contains("BANKING SYSTEM") ||
               upper.Contains("TAX INVOICE") ||
               upper.Contains("GOODS AND SERVICES TAX") ||
               upper.Contains("NOMINEE IS STRONGLY RECOMMENDED") ||
               upper.Contains("KEEP YOUR ACCOUNT ACTIVE") ||
               upper.Contains("INOPERATIVE ACCOUNTS") ||
               upper.Contains("DEPOSITS OF UP TO") ||
               upper.Contains("END OF STATEMENT") ||
               upper.Contains("REGISTERING A NOMINEE") ||
               upper.Contains("DEAR CUSTOMER, ANY INACCURATE") ||
               upper.Contains("THIS STATEMENT IS DOWNLOADED") ||
               upper.Contains("ACRONYMS:") ||
               upper.Contains("GRIEVANCE OFFICER") ||
               upper.Contains("THIS IS A COMPUTER GENERATED") ||
               upper.Contains("PHONES BANKING NUMBERS") ||
               upper.Contains("SERVICE TAX REGISTRATION");
    }

    private static string DetectSourceBank(List<string> lines, string fileName)
    {
        var combined = (fileName + " " + string.Join(" ", lines.Take(30))).ToUpperInvariant();

        if (combined.Contains("INDUSIND") || combined.Contains("INDIE") || combined.Contains("INDB")) return "IndusInd Bank";
        if (combined.Contains("PHONEPE") || combined.Contains("PHONE PE")) return "PhonePe Statement";
        if (combined.Contains("PAYTM")) return "Paytm Statement";
        if (combined.Contains("GOOGLE PAY") || combined.Contains("GPAY")) return "Google Pay Statement";
        if (combined.Contains("HDFC")) return "HDFC Bank";
        if (combined.Contains("STATE BANK") || combined.Contains("SBI")) return "State Bank of India";
        if (combined.Contains("ICICI")) return "ICICI Bank";
        if (combined.Contains("AXIS")) return "Axis Bank";
        if (combined.Contains("KOTAK")) return "Kotak Mahindra Bank";
        if (combined.Contains("PUNJAB") || combined.Contains("PNB")) return "Punjab National Bank";
        if (combined.Contains("CANARA")) return "Canara Bank";
        if (combined.Contains("BARODA") || combined.Contains("BOB")) return "Bank of Baroda";

        return "PDF Bank Statement";
    }

    private static string? ExtractAccountNumber(List<string> lines)
    {
        foreach (var l in lines.Take(40))
        {
            var match = Regex.Match(l, @"\b(?:Account\s*(?:No\.?|Number)|A/c\s*(?:No\.?)?)\s*[:\-]?\s*([0-9]{9,18})\b", RegexOptions.IgnoreCase);
            if (match.Success) return match.Groups[1].Value;

            var matchStandalone = Regex.Match(l, @"\b(189\d{9})\b");
            if (matchStandalone.Success) return matchStandalone.Groups[1].Value;
        }
        return null;
    }

    private static decimal? ExtractOpeningBalance(List<string> lines)
    {
        foreach (var l in lines.Take(50))
        {
            var match = Regex.Match(l, @"(?i)Opening\s*Balance[^\d]*(\d{1,9}(?:,\d{2,3})*(?:\.\d{1,2})?)");
            if (match.Success)
            {
                var amt = CsvStatementParser.ParseAmount(match.Groups[1].Value);
                if (amt > 0) return amt;
            }
        }
        return null;
    }

    /// <summary>
    /// Reconciles Debit vs Credit direction using running statement balance movements.
    /// When positive delta (Balance increased) -> Credit (Deposit/Income).
    /// When negative delta (Balance decreased) -> Debit (Withdrawal/Expense).
    /// </summary>
    private static void ReconcileDebitCreditByBalanceMovement(List<RawExtractedRecord> records, decimal? openingBalance)
    {
        if (records.Count < 2) return;

        int recordsWithBalance = records.Count(r => r.Balance.HasValue && r.Balance.Value > 0);
        if (recordsWithBalance < records.Count / 3) return;

        // Determine chronological order by majority vote of date transitions
        int increasing = 0;
        int decreasing = 0;
        for (int i = 0; i < records.Count - 1; i++)
        {
            if (records[i + 1].Date > records[i].Date) increasing++;
            else if (records[i + 1].Date < records[i].Date) decreasing++;
        }
        bool isChronological = increasing >= decreasing;

        if (isChronological)
        {
            decimal? prevBal = openingBalance;

            for (int i = 0; i < records.Count; i++)
            {
                var r = records[i];
                if (r.Balance.HasValue && prevBal.HasValue)
                {
                    decimal delta = r.Balance.Value - prevBal.Value;
                    decimal txnAmt = (r.Debit > 0) ? r.Debit : (r.Credit > 0 ? r.Credit : Math.Abs(delta));

                    if (delta > 0.005m)
                    {
                        r.Credit = (Math.Abs(delta - txnAmt) < 0.05m) ? txnAmt : delta;
                        r.Debit = 0;
                    }
                    else if (delta < -0.005m)
                    {
                        r.Debit = (Math.Abs(Math.Abs(delta) - txnAmt) < 0.05m) ? txnAmt : Math.Abs(delta);
                        r.Credit = 0;
                    }
                    prevBal = r.Balance.Value;
                }
                else if (r.Balance.HasValue)
                {
                    prevBal = r.Balance.Value;
                }
            }
        }
        else
        {
            // Reverse chronological: records[0] is newest, records[^1] is oldest
            for (int i = 0; i < records.Count - 1; i++)
            {
                var curr = records[i];
                var next = records[i + 1];
                if (curr.Balance.HasValue && next.Balance.HasValue)
                {
                    decimal delta = curr.Balance.Value - next.Balance.Value;
                    decimal txnAmt = (curr.Debit > 0) ? curr.Debit : (curr.Credit > 0 ? curr.Credit : Math.Abs(delta));

                    if (delta > 0.005m)
                    {
                        curr.Credit = (Math.Abs(delta - txnAmt) < 0.05m) ? txnAmt : delta;
                        curr.Debit = 0;
                    }
                    else if (delta < -0.005m)
                    {
                        curr.Debit = (Math.Abs(Math.Abs(delta) - txnAmt) < 0.05m) ? txnAmt : Math.Abs(delta);
                        curr.Credit = 0;
                    }
                }
            }
        }
    }

    public StatementParseResult ParseWithMapping(Stream stream, string fileName, ColumnMappingRequest mapping)
    {
        return Parse(stream, fileName);
    }
}
