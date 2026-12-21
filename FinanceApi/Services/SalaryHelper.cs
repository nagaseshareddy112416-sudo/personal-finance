using System;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using Microsoft.EntityFrameworkCore;
using FinanceApi.Data;
using FinanceApi.Models;

namespace FinanceApi.Services
{
    public static class SalaryHelper
    {
        private static readonly SemaphoreSlim _salaryLock = new SemaphoreSlim(1, 1);

        public static async Task EnsureMonthlySalaryAsync(FinanceDbContext context, int userId, int year, int month)
        {
            var user = await context.Users.FindAsync(userId);
            if (user == null || !user.MonthlySalary.HasValue || user.MonthlySalary.Value <= 0)
                return;

            await _salaryLock.WaitAsync();
            try
            {
                var existingSalaries = await context.Incomes
                    .Where(i => i.UserId == userId &&
                                i.Date.Year == year &&
                                i.Date.Month == month &&
                                (i.Source == "Monthly Salary" || i.SubCategory == "Salary" || i.Source.Contains("Salary")))
                    .OrderBy(i => i.Id)
                    .ToListAsync();

                // If duplicate salaries exist for this month, deduplicate and keep only the first
                if (existingSalaries.Count > 1)
                {
                    context.Incomes.RemoveRange(existingSalaries.Skip(1));
                    await context.SaveChangesAsync();
                }

                bool hasImportedStatement = await context.Incomes.AnyAsync(i =>
                    i.UserId == userId &&
                    i.Date.Year == year &&
                    i.Date.Month == month &&
                    i.ImportBatchId != null);

                var currentMonthDate = new DateTime(DateTime.UtcNow.Year, DateTime.UtcNow.Month, 1);
                var targetMonthDate = new DateTime(year, month, 1);

                // Auto-inject only if no bank statement was imported, no salary exists, and month is active/future
                if (!hasImportedStatement && existingSalaries.Count == 0 && targetMonthDate >= currentMonthDate)
                {
                    int day = Math.Min(user.SalaryCreditDay ?? 1, DateTime.DaysInMonth(year, month));
                    context.Incomes.Add(new Income
                    {
                        UserId = userId,
                        Source = "Monthly Salary",
                        SubCategory = "Salary",
                        Amount = user.MonthlySalary.Value,
                        Date = new DateTime(year, month, day),
                        Description = "Default recurring monthly salary",
                        PaymentMethod = "Bank Transfer",
                        CreatedAt = DateTime.UtcNow
                    });
                    await context.SaveChangesAsync();
                }
            }
            finally
            {
                _salaryLock.Release();
            }
        }
    }
}
