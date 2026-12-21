using System.Globalization;
using System.Text.RegularExpressions;
using FinanceApi.DTOs;

namespace FinanceApi.Services;

public class CsvStatementParser : IStatementParser
{
    private static readonly string[] DateKeywords = { "DATE", "TXN DATE", "TRAN DATE", "VALUE DATE", "POSTED DATE", "TRANSACTION DATE" };
    private static readonly string[] DescKeywords = { "NARRATION", "DESCRIPTION", "PARTICULARS", "TRANSACTION DETAILS", "REMARKS", "DETAILS", "NOTE" };
    private static readonly string[] DebitKeywords = { "DEBIT", "WITHDRAWAL", "DR", "WITHDRAWAL AMT", "DR AMOUNT", "DEBIT AMOUNT" };
    private static readonly string[] CreditKeywords = { "CREDIT", "DEPOSIT", "CR", "DEPOSIT AMT", "CR AMOUNT", "CREDIT AMOUNT" };
    private static readonly string[] BalanceKeywords = { "BALANCE", "CLOSING BALANCE", "BAL", "RUNNING BALANCE", "NET BALANCE" };
    private static readonly string[] RefKeywords = { "CHQ", "REF", "REFERENCE", "UTR", "TRANSACTION ID", "TXN ID", "CHEQUE NO" };

    public bool CanHandle(string fileExtension)
    {
        return fileExtension.Equals(".csv", StringComparison.OrdinalIgnoreCase) ||
               fileExtension.Equals(".txt", StringComparison.OrdinalIgnoreCase);
    }

    public StatementParseResult Parse(Stream stream, string fileName)
    {
        var rawLines = ReadLinesFromStream(stream);
        if (rawLines.Count == 0)
        {
            return new StatementParseResult { Success = false, ErrorMessage = "The uploaded CSV file is empty." };
        }

        char delimiter = DetectDelimiter(rawLines);
        int headerRowIndex = FindHeaderRowIndex(rawLines, delimiter);

        if (headerRowIndex == -1)
        {
            // Cannot find a clear header row automatically -> trigger column mapping
            var firstRowCells = SplitRow(rawLines[0], delimiter);
            var samples = rawLines.Take(5).Select(l => SplitRow(l, delimiter)).ToList();
            return new StatementParseResult
            {
                Success = true,
                NeedsColumnMapping = true,
                DetectedHeaders = firstRowCells,
                SampleRows = samples
            };
        }

        var headerCells = SplitRow(rawLines[headerRowIndex], delimiter);
        int dateCol = FindColumnIndex(headerCells, DateKeywords);
        int descCol = FindColumnIndex(headerCells, DescKeywords);
        int debitCol = FindColumnIndex(headerCells, DebitKeywords);
        int creditCol = FindColumnIndex(headerCells, CreditKeywords);
        int balanceCol = FindColumnIndex(headerCells, BalanceKeywords);
        int refCol = FindColumnIndex(headerCells, RefKeywords);

        // Single amount column with Type (Dr/Cr) check
        int amountCol = -1;
        int typeCol = -1;
        if (debitCol == -1 && creditCol == -1)
        {
            amountCol = FindColumnIndex(headerCells, new[] { "AMOUNT", "AMT", "TRANSACTION AMOUNT", "NET AMOUNT" });
            typeCol = FindColumnIndex(headerCells, new[] { "TYPE", "DR/CR", "TRANSACTION TYPE", "CR/DR" });
        }

        if (dateCol == -1 || descCol == -1 || (debitCol == -1 && creditCol == -1 && amountCol == -1))
        {
            // Unclear mapping -> ask user to map columns
            var samples = rawLines.Skip(headerRowIndex + 1).Take(5).Select(l => SplitRow(l, delimiter)).ToList();
            return new StatementParseResult
            {
                Success = true,
                NeedsColumnMapping = true,
                DetectedHeaders = headerCells,
                SampleRows = samples
            };
        }

        var records = new List<RawExtractedRecord>();
        for (int i = headerRowIndex + 1; i < rawLines.Count; i++)
        {
            var row = SplitRow(rawLines[i], delimiter);
            if (row.Count <= Math.Max(dateCol, descCol)) continue;

            var rawDate = row[dateCol].Trim();
            var rawDesc = row[descCol].Trim();

            if (string.IsNullOrWhiteSpace(rawDate) && string.IsNullOrWhiteSpace(rawDesc)) continue;

            var date = ParseDate(rawDate);
            if (date == null) continue; // Skip totals or footer lines

            decimal debit = 0;
            decimal credit = 0;

            if (debitCol >= 0 && debitCol < row.Count)
                debit = ParseAmount(row[debitCol]);
            if (creditCol >= 0 && creditCol < row.Count)
                credit = ParseAmount(row[creditCol]);

            if (amountCol >= 0 && amountCol < row.Count)
            {
                var val = ParseAmount(row[amountCol]);
                string typeVal = (typeCol >= 0 && typeCol < row.Count) ? row[typeCol].Trim().ToUpperInvariant() : "";
                if (typeVal.StartsWith("CR") || typeVal.Contains("CREDIT") || val > 0 && debitCol == -1)
                {
                    credit = Math.Abs(val);
                }
                else
                {
                    debit = Math.Abs(val);
                }
            }

            if (debit == 0 && credit == 0) continue; // Skip zero/informational rows

            decimal? balance = null;
            if (balanceCol >= 0 && balanceCol < row.Count)
            {
                var balVal = ParseAmount(row[balanceCol]);
                if (balVal != 0) balance = balVal;
            }

            string? refNum = null;
            if (refCol >= 0 && refCol < row.Count)
            {
                refNum = row[refCol].Trim();
            }

            records.Add(new RawExtractedRecord
            {
                Date = date.Value,
                RawDateStr = rawDate,
                Description = rawDesc,
                Debit = debit,
                Credit = credit,
                Balance = balance,
                ReferenceNumber = refNum
            });
        }

        return new StatementParseResult
        {
            Success = true,
            Records = records,
            DetectedHeaders = headerCells
        };
    }

    public StatementParseResult ParseWithMapping(Stream stream, string fileName, ColumnMappingRequest mapping)
    {
        var rawLines = ReadLinesFromStream(stream);
        if (rawLines.Count == 0)
            return new StatementParseResult { Success = false, ErrorMessage = "File is empty." };

        char delimiter = DetectDelimiter(rawLines);
        int headerRowIndex = FindHeaderRowIndex(rawLines, delimiter);
        int startRow = headerRowIndex >= 0 ? headerRowIndex + 1 : 1;

        var records = new List<RawExtractedRecord>();
        for (int i = startRow; i < rawLines.Count; i++)
        {
            var row = SplitRow(rawLines[i], delimiter);
            if (row.Count <= Math.Max(mapping.DateColIndex, mapping.DescColIndex)) continue;

            var rawDate = row[mapping.DateColIndex].Trim();
            var rawDesc = row[mapping.DescColIndex].Trim();
            if (string.IsNullOrWhiteSpace(rawDate)) continue;

            var date = ParseDate(rawDate, mapping.DateFormat);
            if (date == null) continue;

            decimal debit = 0;
            decimal credit = 0;

            if (mapping.DebitColIndex.HasValue && mapping.DebitColIndex.Value < row.Count)
                debit = ParseAmount(row[mapping.DebitColIndex.Value]);

            if (mapping.CreditColIndex.HasValue && mapping.CreditColIndex.Value < row.Count)
                credit = ParseAmount(row[mapping.CreditColIndex.Value]);

            if (mapping.AmountColIndex.HasValue && mapping.AmountColIndex.Value < row.Count)
            {
                var val = ParseAmount(row[mapping.AmountColIndex.Value]);
                string typeVal = (mapping.TypeColIndex.HasValue && mapping.TypeColIndex.Value < row.Count)
                    ? row[mapping.TypeColIndex.Value].Trim().ToUpperInvariant() : "";

                if (typeVal.StartsWith("CR") || typeVal.Contains("CREDIT"))
                    credit = Math.Abs(val);
                else
                    debit = Math.Abs(val);
            }

            if (debit == 0 && credit == 0) continue;

            decimal? balance = null;
            if (mapping.BalanceColIndex.HasValue && mapping.BalanceColIndex.Value < row.Count)
            {
                var balVal = ParseAmount(row[mapping.BalanceColIndex.Value]);
                if (balVal != 0) balance = balVal;
            }

            string? refNum = null;
            if (mapping.RefColIndex.HasValue && mapping.RefColIndex.Value < row.Count)
                refNum = row[mapping.RefColIndex.Value].Trim();

            records.Add(new RawExtractedRecord
            {
                Date = date.Value,
                RawDateStr = rawDate,
                Description = rawDesc,
                Debit = debit,
                Credit = credit,
                Balance = balance,
                ReferenceNumber = refNum
            });
        }

        return new StatementParseResult
        {
            Success = true,
            Records = records
        };
    }

    private static List<string> ReadLinesFromStream(Stream stream)
    {
        stream.Position = 0;
        using var reader = new StreamReader(stream, leaveOpen: true);
        var lines = new List<string>();
        string? line;
        while ((line = reader.ReadLine()) != null)
        {
            if (!string.IsNullOrWhiteSpace(line))
                lines.Add(line);
        }
        return lines;
    }

    private static char DetectDelimiter(List<string> lines)
    {
        var sample = string.Join("\n", lines.Take(10));
        int commas = sample.Count(c => c == ',');
        int tabs = sample.Count(c => c == '\t');
        int semis = sample.Count(c => c == ';');

        if (tabs > commas && tabs > semis) return '\t';
        if (semis > commas && semis > tabs) return ';';
        return ',';
    }

    private static List<string> SplitRow(string line, char delimiter)
    {
        var result = new List<string>();
        bool inQuotes = false;
        var current = new System.Text.StringBuilder();

        for (int i = 0; i < line.Length; i++)
        {
            char c = line[i];
            if (c == '"')
            {
                inQuotes = !inQuotes;
            }
            else if (c == delimiter && !inQuotes)
            {
                result.Add(current.ToString().Trim(' ', '"', '\r', '\n'));
                current.Clear();
            }
            else
            {
                current.Append(c);
            }
        }
        result.Add(current.ToString().Trim(' ', '"', '\r', '\n'));
        return result;
    }

    private static int FindHeaderRowIndex(List<string> lines, char delimiter)
    {
        for (int i = 0; i < Math.Min(lines.Count, 25); i++)
        {
            var cells = SplitRow(lines[i], delimiter);
            bool hasDate = cells.Any(c => DateKeywords.Any(k => c.Trim().Equals(k, StringComparison.OrdinalIgnoreCase) || c.Trim().Contains(k, StringComparison.OrdinalIgnoreCase)));
            bool hasDesc = cells.Any(c => DescKeywords.Any(k => c.Trim().Equals(k, StringComparison.OrdinalIgnoreCase) || c.Trim().Contains(k, StringComparison.OrdinalIgnoreCase)));

            if (hasDate && hasDesc) return i;
        }
        return -1;
    }

    private static int FindColumnIndex(List<string> headers, string[] keywords)
    {
        for (int i = 0; i < headers.Count; i++)
        {
            var h = headers[i].Trim().ToUpperInvariant();
            if (keywords.Any(k => h.Equals(k, StringComparison.OrdinalIgnoreCase) || h.Contains(k, StringComparison.OrdinalIgnoreCase)))
                return i;
        }
        return -1;
    }

    public static DateTime? ParseDate(string raw, string? specificFormat = null)
    {
        if (string.IsNullOrWhiteSpace(raw)) return null;

        var trimmed = raw.Trim();
        // Remove trailing or inline time components if present: e.g. "Nov 15, 2024, 02:30 PM" or "15-11-2024 14:30:00"
        var dateOnly = Regex.Replace(trimmed, @"(?:,\s*)?\d{1,2}:\d{2}(?::\d{2})?(?:\s*[AaPp][Mm])?", "").Trim();
        // Remove ordinal suffixes like 1st, 2nd, 3rd, 15th
        dateOnly = Regex.Replace(dateOnly, @"(?<=\d)(st|nd|rd|th)\b", "", RegexOptions.IgnoreCase).Trim();
        // Normalize multiple spaces
        dateOnly = Regex.Replace(dateOnly, @"\s+", " ").Trim();

        var formats = new[]
        {
            "dd/MM/yyyy", "dd-MM-yyyy", "dd.MM.yyyy",
            "dd/MM/yy", "dd-MM-yy", "dd.MM.yy",
            "yyyy-MM-dd", "yyyy/MM/dd",
            "dd-MMM-yyyy", "dd/MMM/yyyy", "dd MMM yyyy", "dd MMM, yyyy",
            "d-MMM-yyyy", "d/MMM/yyyy", "d MMM yyyy", "d MMM, yyyy",
            "MMM dd, yyyy", "MMM dd yyyy", "MMM d, yyyy", "MMM d yyyy",
            "dd-MMM-yy", "dd/MMM/yy", "dd MMM yy", "dd MMM, yy",
            "MMMM dd, yyyy", "dd MMMM yyyy",
            "d/M/yyyy", "d-M-yyyy",
            "MM/dd/yyyy", "MM-dd-yyyy"
        };

        if (!string.IsNullOrEmpty(specificFormat))
        {
            if (DateTime.TryParseExact(dateOnly, specificFormat, CultureInfo.InvariantCulture, DateTimeStyles.None, out var d1))
                return d1;
            if (DateTime.TryParseExact(trimmed, specificFormat, CultureInfo.InvariantCulture, DateTimeStyles.None, out var d2))
                return d2;
        }

        foreach (var fmt in formats)
        {
            if (DateTime.TryParseExact(dateOnly, fmt, CultureInfo.InvariantCulture, DateTimeStyles.None, out var d))
                return d;
            if (DateTime.TryParseExact(trimmed, fmt, CultureInfo.InvariantCulture, DateTimeStyles.None, out var dt))
                return dt;
        }

        // Also try normalized (without commas)
        var normalized = dateOnly.Replace(",", "");
        foreach (var fmt in formats)
        {
            if (DateTime.TryParseExact(normalized, fmt.Replace(",", ""), CultureInfo.InvariantCulture, DateTimeStyles.None, out var d))
                return d;
        }

        if (DateTime.TryParse(dateOnly, CultureInfo.InvariantCulture, DateTimeStyles.None, out var parsed))
            return parsed;
        if (DateTime.TryParse(trimmed, CultureInfo.InvariantCulture, DateTimeStyles.None, out var parsedFull))
            return parsedFull;

        return null;
    }

    public static decimal ParseAmount(string raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return 0;
        // First strip known currency words & symbols like Rs., INR, ₹, etc. so trailing periods don't corrupt decimals
        var cleaned = Regex.Replace(raw, @"(?i)\b(?:Rs\.?|INR|USD|EUR)\b|[₹\u20B9]", "");
        cleaned = Regex.Replace(cleaned, @"[^\d.-]", "");
        var firstDot = cleaned.IndexOf('.');
        var lastDot = cleaned.LastIndexOf('.');
        if (firstDot != -1 && firstDot != lastDot)
        {
            // Multiple dots (e.g. from .350.00 or thousands periods): keep only the last decimal separator
            cleaned = cleaned.Substring(0, lastDot).Replace(".", "") + cleaned.Substring(lastDot);
        }
        if (decimal.TryParse(cleaned, NumberStyles.Any, CultureInfo.InvariantCulture, out var val))
        {
            val = Math.Abs(val);
            // Sanity check: SQL Server decimal(18,2) max value is ~9.99 * 10^15.
            // Any amount >= 10^12 (1 Trillion) is an account number, UTR, or transaction ID, not a valid transaction amount.
            if (val > 999_999_999_999m)
                return 0;
            return val;
        }
        return 0;
    }
}
