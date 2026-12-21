using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Storage;
using FinanceApi.Data;

namespace FinanceApi.Services;

public static class SupabaseMigrationService
{
    public static async Task<int> MigrateFromSqlServerToPostgresAsync(string sqlServerConn, string rawPostgresConn)
    {
        var pgConn = (rawPostgresConn.StartsWith("postgres://", StringComparison.OrdinalIgnoreCase) ||
                      rawPostgresConn.StartsWith("postgresql://", StringComparison.OrdinalIgnoreCase))
            ? ConvertUri(rawPostgresConn)
            : rawPostgresConn;

        var srcOptions = new DbContextOptionsBuilder<FinanceDbContext>()
            .UseSqlServer(sqlServerConn)
            .Options;

        var dstOptions = new DbContextOptionsBuilder<FinanceDbContext>()
            .UseNpgsql(pgConn)
            .Options;

        await using var src = new FinanceDbContext(srcOptions);
        await using var dst = new FinanceDbContext(dstOptions);

        Console.WriteLine("[Migration] Ensuring PostgreSQL schema exists in Supabase...");
        var creator = dst.GetService<IRelationalDatabaseCreator>();
        try
        {
            await creator.CreateTablesAsync();
            Console.WriteLine("[Migration] Created all tables in Supabase PostgreSQL.");
        }
        catch (Exception ex)
        {
            Console.WriteLine($"[Migration Note] CreateTablesAsync: {ex.Message}");
        }

        if (await dst.Users.AnyAsync())
        {
            Console.WriteLine("[Migration] Target Supabase database already has Users. Skipping duplicate migration.");
            return 0;
        }

        // 1. Users & Auth
        var users = await src.Users.AsNoTracking().ToListAsync();
        if (users.Count > 0) { dst.Users.AddRange(users); await dst.SaveChangesAsync(); }
        Console.WriteLine($"[Migration] Copied {users.Count} Users.");

        var tokens = await src.RefreshTokens.AsNoTracking().ToListAsync();
        if (tokens.Count > 0) { dst.RefreshTokens.AddRange(tokens); await dst.SaveChangesAsync(); }
        Console.WriteLine($"[Migration] Copied {tokens.Count} RefreshTokens.");

        // 2. Bank Accounts & Statement Batches
        var accounts = await src.BankAccounts.AsNoTracking().ToListAsync();
        if (accounts.Count > 0) { dst.BankAccounts.AddRange(accounts); await dst.SaveChangesAsync(); }
        Console.WriteLine($"[Migration] Copied {accounts.Count} BankAccounts.");

        var batches = await src.StatementImportBatches.AsNoTracking().ToListAsync();
        if (batches.Count > 0) { dst.StatementImportBatches.AddRange(batches); await dst.SaveChangesAsync(); }
        Console.WriteLine($"[Migration] Copied {batches.Count} StatementImportBatches.");

        var importedTx = await src.ImportedTransactions.AsNoTracking().ToListAsync();
        if (importedTx.Count > 0) { dst.ImportedTransactions.AddRange(importedTx); await dst.SaveChangesAsync(); }
        Console.WriteLine($"[Migration] Copied {importedTx.Count} ImportedTransactions.");

        // 3. Core Financial Data
        var incomes = await src.Incomes.AsNoTracking().ToListAsync();
        if (incomes.Count > 0) { dst.Incomes.AddRange(incomes); await dst.SaveChangesAsync(); }
        Console.WriteLine($"[Migration] Copied {incomes.Count} Incomes.");

        var expenses = await src.Expenses.AsNoTracking().ToListAsync();
        if (expenses.Count > 0) { dst.Expenses.AddRange(expenses); await dst.SaveChangesAsync(); }
        Console.WriteLine($"[Migration] Copied {expenses.Count} Expenses.");

        var budgets = await src.Budgets.AsNoTracking().ToListAsync();
        if (budgets.Count > 0) { dst.Budgets.AddRange(budgets); await dst.SaveChangesAsync(); }
        Console.WriteLine($"[Migration] Copied {budgets.Count} Budgets.");

        var goals = await src.SavingsGoals.AsNoTracking().ToListAsync();
        if (goals.Count > 0) { dst.SavingsGoals.AddRange(goals); await dst.SaveChangesAsync(); }
        Console.WriteLine($"[Migration] Copied {goals.Count} SavingsGoals.");

        var savTx = await src.SavingsTransactions.AsNoTracking().ToListAsync();
        if (savTx.Count > 0) { dst.SavingsTransactions.AddRange(savTx); await dst.SaveChangesAsync(); }
        Console.WriteLine($"[Migration] Copied {savTx.Count} SavingsTransactions.");

        var loans = await src.Loans.AsNoTracking().ToListAsync();
        if (loans.Count > 0) { dst.Loans.AddRange(loans); await dst.SaveChangesAsync(); }
        Console.WriteLine($"[Migration] Copied {loans.Count} Loans.");

        var plans = await src.PurchasePlans.AsNoTracking().ToListAsync();
        if (plans.Count > 0) { dst.PurchasePlans.AddRange(plans); await dst.SaveChangesAsync(); }
        Console.WriteLine($"[Migration] Copied {plans.Count} PurchasePlans.");

        var reminders = await src.BillReminders.AsNoTracking().ToListAsync();
        if (reminders.Count > 0) { dst.BillReminders.AddRange(reminders); await dst.SaveChangesAsync(); }
        Console.WriteLine($"[Migration] Copied {reminders.Count} BillReminders.");

        var notifPrefs = await src.NotificationPreferences.AsNoTracking().ToListAsync();
        if (notifPrefs.Count > 0) { dst.NotificationPreferences.AddRange(notifPrefs); await dst.SaveChangesAsync(); }
        Console.WriteLine($"[Migration] Copied {notifPrefs.Count} NotificationPreferences.");

        var notifs = await src.Notifications.AsNoTracking().ToListAsync();
        if (notifs.Count > 0) { dst.Notifications.AddRange(notifs); await dst.SaveChangesAsync(); }
        Console.WriteLine($"[Migration] Copied {notifs.Count} Notifications.");

        var rules = await src.UserMerchantRules.AsNoTracking().ToListAsync();
        if (rules.Count > 0) { dst.UserMerchantRules.AddRange(rules); await dst.SaveChangesAsync(); }
        Console.WriteLine($"[Migration] Copied {rules.Count} UserMerchantRules.");

        var releases = await src.AppReleases.AsNoTracking().ToListAsync();
        if (releases.Count > 0) { dst.AppReleases.AddRange(releases); await dst.SaveChangesAsync(); }
        Console.WriteLine($"[Migration] Copied {releases.Count} AppReleases.");

        // 4. Reset PostgreSQL identity sequences so future inserts don't collide with migrated IDs
        var tables = new[]
        {
            "Users", "RefreshTokens", "BankAccounts", "StatementImportBatches", "ImportedTransactions",
            "Incomes", "Expenses", "Budgets", "SavingsGoals", "SavingsTransactions",
            "Loans", "PurchasePlans", "BillReminders", "NotificationPreferences",
            "Notifications", "UserMerchantRules", "AppReleases"
        };

        foreach (var table in tables)
        {
            var sql = $"SELECT setval(pg_get_serial_sequence('\"{table}\"', 'Id'), COALESCE((SELECT MAX(\"Id\") FROM \"{table}\"), 1), true);";
            try
            {
                await dst.Database.ExecuteSqlRawAsync(sql);
            }
            catch (Exception ex)
            {
                Console.WriteLine($"[Migration Note] Sequence reset for {table}: {ex.Message}");
            }
        }

        Console.WriteLine("[Migration] Successfully migrated all data to Supabase PostgreSQL!");
        return 0;
    }

    private static string ConvertUri(string uriString)
    {
        var uri = new Uri(uriString);
        var userInfo = uri.UserInfo.Split(':', 2);
        var username = Uri.UnescapeDataString(userInfo[0]);
        var password = userInfo.Length > 1 ? Uri.UnescapeDataString(userInfo[1]) : "";
        var database = uri.AbsolutePath.TrimStart('/');
        var port = uri.Port > 0 ? uri.Port : 5432;
        return $"Host={uri.Host};Port={port};Database={database};Username={username};Password={password};SSL Mode=Require;Trust Server Certificate=true;Pooling=true;";
    }
}
