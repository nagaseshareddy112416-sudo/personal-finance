using System.Data;
using ExcelDataReader;
using FinanceApi.DTOs;

namespace FinanceApi.Services;

public class ExcelStatementParser : IStatementParser
{
    private static readonly string[] DateKeywords = { "DATE", "TXN DATE", "TRAN DATE", "VALUE DATE", "POSTED DATE", "TRANSACTION DATE" };
    private static readonly string[] DescKeywords = { "NARRATION", "DESCRIPTION", "PARTICULARS", "TRANSACTION DETAILS", "REMARKS", "DETAILS" };
    private static readonly string[] DebitKeywords = { "DEBIT", "WITHDRAWAL", "DR", "WITHDRAWAL AMT", "DR AMOUNT", "DEBIT AMOUNT" };
    private static readonly string[] CreditKeywords = { "CREDIT", "DEPOSIT", "CR", "DEPOSIT AMT", "CR AMOUNT", "CREDIT AMOUNT" };
    private static readonly string[] BalanceKeywords = { "BALANCE", "CLOSING BALANCE", "BAL", "RUNNING BALANCE" };
    private static readonly string[] RefKeywords = { "CHQ", "REF", "REFERENCE", "UTR", "TRANSACTION ID", "TXN ID", "CHEQUE NO" };

    static ExcelStatementParser()
    {
        // Required for ExcelDataReader in .NET Core
        System.Text.Encoding.RegisterProvider(System.Text.CodePagesEncodingProvider.Instance);
    }

    public bool CanHandle(string fileExtension)
    {
        return fileExtension.Equals(".xlsx", StringComparison.OrdinalIgnoreCase) ||
               fileExtension.Equals(".xls", StringComparison.OrdinalIgnoreCase);
    }

    public StatementParseResult Parse(Stream stream, string fileName)
    {
        stream.Position = 0;
        using var reader = ExcelReaderFactory.CreateReader(stream);
        var dataset = reader.AsDataSet(new ExcelDataSetConfiguration
        {
            ConfigureDataTable = _ => new ExcelDataTableConfiguration { UseHeaderRow = false }
        });

        if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
        {
            return new StatementParseResult { Success = false, ErrorMessage = "Excel workbook contains no data sheets." };
        }

        var table = dataset.Tables[0];
        int headerRowIndex = FindHeaderRowIndex(table);

        if (headerRowIndex == -1)
        {
            // First 5 rows as samples
            var sampleHeaders = GetRowStrings(table.Rows[0]);
            var samples = new List<List<string>>();
            for (int r = 0; r < Math.Min(table.Rows.Count, 5); r++)
                samples.Add(GetRowStrings(table.Rows[r]));

            return new StatementParseResult
            {
                Success = true,
                NeedsColumnMapping = true,
                DetectedHeaders = sampleHeaders,
                SampleRows = samples
            };
        }

        var headerCells = GetRowStrings(table.Rows[headerRowIndex]);
        int dateCol = FindColumnIndex(headerCells, DateKeywords);
        int descCol = FindColumnIndex(headerCells, DescKeywords);
        int debitCol = FindColumnIndex(headerCells, DebitKeywords);
        int creditCol = FindColumnIndex(headerCells, CreditKeywords);
        int balanceCol = FindColumnIndex(headerCells, BalanceKeywords);
        int refCol = FindColumnIndex(headerCells, RefKeywords);

        int amountCol = -1;
        int typeCol = -1;
        if (debitCol == -1 && creditCol == -1)
        {
            amountCol = FindColumnIndex(headerCells, new[] { "AMOUNT", "AMT", "TRANSACTION AMOUNT" });
            typeCol = FindColumnIndex(headerCells, new[] { "TYPE", "DR/CR", "TRANSACTION TYPE" });
        }

        if (dateCol == -1 || descCol == -1 || (debitCol == -1 && creditCol == -1 && amountCol == -1))
        {
            var samples = new List<List<string>>();
            for (int r = headerRowIndex + 1; r < Math.Min(table.Rows.Count, headerRowIndex + 6); r++)
                samples.Add(GetRowStrings(table.Rows[r]));

            return new StatementParseResult
            {
                Success = true,
                NeedsColumnMapping = true,
                DetectedHeaders = headerCells,
                SampleRows = samples
            };
        }

        var records = new List<RawExtractedRecord>();
        for (int r = headerRowIndex + 1; r < table.Rows.Count; r++)
        {
            var row = table.Rows[r];
            var dateObj = row[dateCol];
            var descObj = row[descCol];

            if (dateObj == null && descObj == null) continue;

            DateTime? date = null;
            string rawDateStr = dateObj?.ToString() ?? "";
            if (dateObj is DateTime dt)
                date = dt;
            else
                date = CsvStatementParser.ParseDate(rawDateStr);

            if (date == null) continue;

            string rawDesc = descObj?.ToString()?.Trim() ?? "";
            if (string.IsNullOrWhiteSpace(rawDesc)) continue;

            decimal debit = 0;
            decimal credit = 0;

            if (debitCol >= 0 && debitCol < table.Columns.Count)
                debit = CsvStatementParser.ParseAmount(row[debitCol]?.ToString() ?? "");
            if (creditCol >= 0 && creditCol < table.Columns.Count)
                credit = CsvStatementParser.ParseAmount(row[creditCol]?.ToString() ?? "");

            if (amountCol >= 0 && amountCol < table.Columns.Count)
            {
                var val = CsvStatementParser.ParseAmount(row[amountCol]?.ToString() ?? "");
                string typeVal = typeCol >= 0 ? row[typeCol]?.ToString()?.ToUpperInvariant() ?? "" : "";
                if (typeVal.StartsWith("CR") || typeVal.Contains("CREDIT"))
                    credit = Math.Abs(val);
                else
                    debit = Math.Abs(val);
            }

            if (debit == 0 && credit == 0) continue;

            decimal? balance = null;
            if (balanceCol >= 0 && balanceCol < table.Columns.Count)
            {
                var balVal = CsvStatementParser.ParseAmount(row[balanceCol]?.ToString() ?? "");
                if (balVal != 0) balance = balVal;
            }

            string? refNum = null;
            if (refCol >= 0 && refCol < table.Columns.Count)
            {
                refNum = row[refCol]?.ToString()?.Trim();
            }

            records.Add(new RawExtractedRecord
            {
                Date = date.Value,
                RawDateStr = rawDateStr,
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
        stream.Position = 0;
        using var reader = ExcelReaderFactory.CreateReader(stream);
        var dataset = reader.AsDataSet(new ExcelDataSetConfiguration
        {
            ConfigureDataTable = _ => new ExcelDataTableConfiguration { UseHeaderRow = false }
        });

        if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            return new StatementParseResult { Success = false, ErrorMessage = "Excel file is empty." };

        var table = dataset.Tables[0];
        int headerRowIndex = FindHeaderRowIndex(table);
        int startRow = headerRowIndex >= 0 ? headerRowIndex + 1 : 1;

        var records = new List<RawExtractedRecord>();
        for (int r = startRow; r < table.Rows.Count; r++)
        {
            var row = table.Rows[r];
            if (mapping.DateColIndex >= table.Columns.Count || mapping.DescColIndex >= table.Columns.Count) continue;

            var dateObj = row[mapping.DateColIndex];
            var descObj = row[mapping.DescColIndex];
            if (dateObj == null) continue;

            DateTime? date = null;
            string rawDateStr = dateObj.ToString() ?? "";
            if (dateObj is DateTime dt)
                date = dt;
            else
                date = CsvStatementParser.ParseDate(rawDateStr, mapping.DateFormat);

            if (date == null) continue;

            string rawDesc = descObj?.ToString()?.Trim() ?? "";

            decimal debit = 0;
            decimal credit = 0;

            if (mapping.DebitColIndex.HasValue && mapping.DebitColIndex.Value < table.Columns.Count)
                debit = CsvStatementParser.ParseAmount(row[mapping.DebitColIndex.Value]?.ToString() ?? "");

            if (mapping.CreditColIndex.HasValue && mapping.CreditColIndex.Value < table.Columns.Count)
                credit = CsvStatementParser.ParseAmount(row[mapping.CreditColIndex.Value]?.ToString() ?? "");

            if (mapping.AmountColIndex.HasValue && mapping.AmountColIndex.Value < table.Columns.Count)
            {
                var val = CsvStatementParser.ParseAmount(row[mapping.AmountColIndex.Value]?.ToString() ?? "");
                string typeVal = mapping.TypeColIndex.HasValue ? row[mapping.TypeColIndex.Value]?.ToString()?.ToUpperInvariant() ?? "" : "";
                if (typeVal.StartsWith("CR") || typeVal.Contains("CREDIT"))
                    credit = Math.Abs(val);
                else
                    debit = Math.Abs(val);
            }

            if (debit == 0 && credit == 0) continue;

            decimal? balance = null;
            if (mapping.BalanceColIndex.HasValue && mapping.BalanceColIndex.Value < table.Columns.Count)
            {
                var balVal = CsvStatementParser.ParseAmount(row[mapping.BalanceColIndex.Value]?.ToString() ?? "");
                if (balVal != 0) balance = balVal;
            }

            string? refNum = null;
            if (mapping.RefColIndex.HasValue && mapping.RefColIndex.Value < table.Columns.Count)
                refNum = row[mapping.RefColIndex.Value]?.ToString()?.Trim();

            records.Add(new RawExtractedRecord
            {
                Date = date.Value,
                RawDateStr = rawDateStr,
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

    private static List<string> GetRowStrings(DataRow row)
    {
        var list = new List<string>();
        foreach (var item in row.ItemArray)
            list.Add(item?.ToString()?.Trim() ?? "");
        return list;
    }

    private static int FindHeaderRowIndex(DataTable table)
    {
        for (int r = 0; r < Math.Min(table.Rows.Count, 30); r++)
        {
            var cells = GetRowStrings(table.Rows[r]);
            bool hasDate = cells.Any(c => DateKeywords.Any(k => c.Equals(k, StringComparison.OrdinalIgnoreCase) || c.Contains(k, StringComparison.OrdinalIgnoreCase)));
            bool hasDesc = cells.Any(c => DescKeywords.Any(k => c.Equals(k, StringComparison.OrdinalIgnoreCase) || c.Contains(k, StringComparison.OrdinalIgnoreCase)));

            if (hasDate && hasDesc) return r;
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
}
