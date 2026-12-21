using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;
using UglyToad.PdfPig;

var pdfPath = @"C:\Users\ssai6\.gemini\antigravity\brain\1b1e0194-4420-4a13-a9d0-e8f9f2ddba0f\.user_uploaded\media_1795417551759_35e9b2e8.pdf";
using var document = PdfDocument.Open(pdfPath);

var allLines = new List<string>();

foreach (var page in document.GetPages())
{
    var words = page.GetWords().ToList();
    var sortedWords = words.OrderByDescending(w => w.BoundingBox.Bottom).ThenBy(w => w.BoundingBox.Left).ToList();
    var lineBuckets = new List<(double Bottom, List<UglyToad.PdfPig.Content.Word> Words)>();
    foreach (var w in sortedWords)
    {
        var idx = lineBuckets.FindIndex(b => Math.Abs(b.Bottom - w.BoundingBox.Bottom) < 4.5);
        if (idx >= 0) lineBuckets[idx].Words.Add(w);
        else lineBuckets.Add((w.BoundingBox.Bottom, new List<UglyToad.PdfPig.Content.Word> { w }));
    }

    var wordRows = lineBuckets
        .OrderByDescending(b => b.Bottom)
        .Select(b => string.Join(" ", b.Words.OrderBy(w => w.BoundingBox.Left).Select(w => w.Text.Trim())))
        .Where(s => !string.IsNullOrWhiteSpace(s))
        .ToList();

    allLines.AddRange(wordRows);
}

var tableThreeAmountsRegex = new Regex(@"\b([\d,]+(?:\.\d{2}))\s+([\d,]+(?:\.\d{2}))\s+([\d,]+\.\d{2})\b(?:\s*(CR|DR))?", RegexOptions.IgnoreCase);
var dateExtractorRegex = new Regex(@"(?i)\b((?:[0-3]?\d[\s/-](?:Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|May|Jun(?:e)?|Jul(?:y)?|Aug(?:ust)?|Sep(?:tember)?|Oct(?:ober)?|Nov(?:ember)?|Dec(?:ember)?)[,\s/-]+(?:19|20)?\d{2})|(?:[0-3]?\d[/-][0-1]?\d[/-](?:19|20)?\d{2})|(?:(?:19|20)\d{2}[/-][0-1]?\d[/-][0-3]?\d))\b");

static bool IsHeader(string line)
{
    var u = line.ToUpperInvariant();
    return u.Contains("STATEMENT PERIOD") ||
           u.Contains("PERIOD :") ||
           u.Contains("WITHDRAWAL DEPOSIT BALANCE") ||
           u.Contains("LIEN AMOUNT BALANCE") ||
           u.Contains("THIS STATEMENT IS DOWNLOADED") ||
           u.Contains("ACRONYMS:") ||
           u.Contains("GRIEVANCE OFFICER") ||
           u.Contains("THIS IS A COMPUTER GENERATED") ||
           u.Contains("PHONES BANKING NUMBERS") ||
           u.Contains("SERVICE TAX REGISTRATION");
}

var records = new List<(DateTime Date, decimal Debit, decimal Credit, decimal? Balance, string Desc)>();
var currentBlock = new List<string>();
DateTime? currentDate = null;

for (int i = 0; i < allLines.Count; i++)
{
    var line = allLines[i].Trim();
    if (string.IsNullOrWhiteSpace(line)) continue;

    if (IsHeader(line))
    {
        if (currentDate.HasValue && currentBlock.Count > 0)
        {
            AddRecord(currentBlock, currentDate.Value, records, tableThreeAmountsRegex);
            currentDate = null;
            currentBlock.Clear();
        }
        continue;
    }

    var dateMatch = dateExtractorRegex.Match(line);
    if (dateMatch.Success && DateTime.TryParse(dateMatch.Value, out var dt))
    {
        if (currentDate.HasValue && currentBlock.Count > 0)
        {
            AddRecord(currentBlock, currentDate.Value, records, tableThreeAmountsRegex);
        }
        currentDate = dt;
        currentBlock = new List<string> { line };
        continue;
    }

    if (currentDate.HasValue) currentBlock.Add(line);
}

if (currentDate.HasValue && currentBlock.Count > 0)
{
    AddRecord(currentBlock, currentDate.Value, records, tableThreeAmountsRegex);
}

Console.WriteLine($"Total Records Extracted: {records.Count}");
Console.WriteLine($"Total Debits (Withdrawals): {records.Sum(r => r.Debit):N2}");
Console.WriteLine($"Total Credits (Deposits): {records.Sum(r => r.Credit):N2}");
Console.WriteLine($"Net: {records.Sum(r => r.Credit) - records.Sum(r => r.Debit):N2}");
Console.WriteLine($"Balance with 8.00 opening: {8.00m + records.Sum(r => r.Credit) - records.Sum(r => r.Debit):N2}");

static void AddRecord(List<string> block, DateTime dt, List<(DateTime, decimal, decimal, decimal?, string)> recs, Regex regex)
{
    var full = string.Join(" ", block);
    var m = regex.Match(full);
    if (m.Success)
    {
        decimal w = decimal.Parse(m.Groups[1].Value.Replace(",", ""));
        decimal d = decimal.Parse(m.Groups[2].Value.Replace(",", ""));
        decimal b = decimal.Parse(m.Groups[3].Value.Replace(",", ""));
        recs.Add((dt, w, d, b, full));
    }
}
