using System;
using System.IO;
using System.Linq;
using UglyToad.PdfPig;

class TestKotak
{
    static void Main()
    {
        var path = @"C:\Users\ssai6\Downloads\AccountStatement_01-May-2026_19-Nov-2026.pdf";
        using var doc = PdfDocument.Open(path);
        Console.WriteLine("Pages: " + doc.NumberOfPages);
        var page1 = doc.GetPage(1);
        var words = page1.GetWords().ToList();

        var wWord = words.FirstOrDefault(w => w.Text.Contains("Withdrawal"));
        var dWord = words.FirstOrDefault(w => w.Text.Contains("Deposit"));
        var bWord = words.FirstOrDefault(w => w.Text.Contains("Balance"));

        if (wWord != null) Console.WriteLine($"Withdrawal X: {wWord.BoundingBox.Left:F1} - {wWord.BoundingBox.Right:F1}");
        if (dWord != null) Console.WriteLine($"Deposit X: {dWord.BoundingBox.Left:F1} - {dWord.BoundingBox.Right:F1}");
        if (bWord != null) Console.WriteLine($"Balance X: {bWord.BoundingBox.Left:F1} - {bWord.BoundingBox.Right:F1}");
    }
}
