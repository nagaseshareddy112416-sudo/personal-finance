using Microsoft.EntityFrameworkCore;
using FinanceApi.Models;

namespace FinanceApi.Data;

public class FinanceDbContext : DbContext
{
    public FinanceDbContext(DbContextOptions<FinanceDbContext> options) : base(options)
    {
    }

    public DbSet<Income> Incomes => Set<Income>();
    public DbSet<Expense> Expenses => Set<Expense>();
    public DbSet<Budget> Budgets => Set<Budget>();
    public DbSet<SavingsGoal> SavingsGoals => Set<SavingsGoal>();
    public DbSet<SavingsTransaction> SavingsTransactions => Set<SavingsTransaction>();
    public DbSet<Loan> Loans => Set<Loan>();
    public DbSet<PurchasePlan> PurchasePlans => Set<PurchasePlan>();
    public DbSet<User> Users => Set<User>();
    public DbSet<OtpVerification> OtpVerifications => Set<OtpVerification>();
    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();
    public DbSet<BillReminder> BillReminders => Set<BillReminder>();
    public DbSet<NotificationItem> Notifications => Set<NotificationItem>();
    public DbSet<NotificationPreferences> NotificationPreferences => Set<NotificationPreferences>();
    public DbSet<BankAccount> BankAccounts => Set<BankAccount>();
    public DbSet<StatementImportBatch> StatementImportBatches => Set<StatementImportBatch>();
    public DbSet<ImportedTransaction> ImportedTransactions => Set<ImportedTransaction>();
    public DbSet<UserMerchantRule> UserMerchantRules => Set<UserMerchantRule>();
    public DbSet<AppRelease> AppReleases => Set<AppRelease>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        // Configure Income entity
        modelBuilder.Entity<Income>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Source).IsRequired().HasMaxLength(100);
            entity.Property(e => e.Amount).HasColumnType("decimal(18,2)");
            entity.Property(e => e.PaymentMethod).HasMaxLength(50);
            entity.Property(e => e.Description).HasMaxLength(250);
            entity.Property(e => e.Notes).HasMaxLength(250);
        });

        // Configure Budget entity
        modelBuilder.Entity<Budget>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Category).IsRequired().HasMaxLength(50);
            entity.Property(e => e.MonthlyLimit).HasColumnType("decimal(18,2)");
        });

        // Configure SavingsGoal entity
        modelBuilder.Entity<SavingsGoal>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Title).IsRequired().HasMaxLength(100);
            entity.Property(e => e.TargetAmount).HasColumnType("decimal(18,2)");
            entity.Property(e => e.CurrentAmount).HasColumnType("decimal(18,2)");
            entity.Property(e => e.Category).HasMaxLength(50);
            entity.Property(e => e.Notes).HasMaxLength(250);
        });

        // Configure SavingsTransaction entity
        modelBuilder.Entity<SavingsTransaction>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Type).IsRequired().HasMaxLength(20);
            entity.Property(e => e.Amount).HasColumnType("decimal(18,2)");
            entity.Property(e => e.Description).HasMaxLength(250);
            entity.Property(e => e.AccountOrGoalName).HasMaxLength(100);
            entity.Property(e => e.Notes).HasMaxLength(250);
        });

        // Configure Expense entity
        modelBuilder.Entity<Expense>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Name).IsRequired().HasMaxLength(150);
            entity.Property(e => e.Category).IsRequired().HasMaxLength(50);
            entity.Property(e => e.Amount).HasColumnType("decimal(18,2)");
            entity.Property(e => e.PaymentMethod).IsRequired().HasMaxLength(50);
            entity.Property(e => e.Notes).HasMaxLength(250);
        });

        // Configure Loan entity
        modelBuilder.Entity<Loan>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Title).IsRequired().HasMaxLength(100);
            entity.Property(e => e.PrincipalAmount).HasColumnType("decimal(18,2)");
            entity.Property(e => e.AnnualInterestRate).HasColumnType("decimal(5,2)");
            entity.Property(e => e.MonthlyEmi).HasColumnType("decimal(18,2)");
            entity.Property(e => e.TotalInterest).HasColumnType("decimal(18,2)");
            entity.Property(e => e.TotalRepayment).HasColumnType("decimal(18,2)");
        });

        // Configure PurchasePlan entity
        modelBuilder.Entity<PurchasePlan>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.Property(e => e.ItemType).IsRequired().HasMaxLength(50);
            entity.Property(e => e.ItemName).IsRequired().HasMaxLength(100);
            entity.Property(e => e.TargetAmount).HasColumnType("decimal(18,2)");
            entity.Property(e => e.DownPaymentPercentage).HasColumnType("decimal(5,2)");
            entity.Property(e => e.DownPaymentAmount).HasColumnType("decimal(18,2)");
            entity.Property(e => e.MonthlySavingsRequired).HasColumnType("decimal(18,2)");
            entity.Property(e => e.EstimatedLoanAmount).HasColumnType("decimal(18,2)");
            entity.Property(e => e.AnnualInterestRate).HasColumnType("decimal(5,2)");
            entity.Property(e => e.EstimatedEmi).HasColumnType("decimal(18,2)");
        });

        // Configure BillReminder entity
        modelBuilder.Entity<BillReminder>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Title).IsRequired().HasMaxLength(100);
            entity.Property(e => e.Amount).HasColumnType("decimal(18,2)");
            entity.Property(e => e.Category).HasMaxLength(50);
            entity.Property(e => e.ReminderTime).HasMaxLength(20);
        });

        // Configure User entity
        modelBuilder.Entity<User>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.Property(e => e.FullName).IsRequired().HasMaxLength(100);
            entity.Property(e => e.Username).HasMaxLength(50).IsRequired(false);
            entity.Property(e => e.PhoneNumber).HasMaxLength(20).IsRequired(false);
            entity.Property(e => e.Email).HasMaxLength(150).IsRequired(false);
            entity.Property(e => e.PasswordHash).HasMaxLength(250).IsRequired(false);

            if (Database.ProviderName?.Contains("SqlServer") == true)
            {
                entity.HasIndex(e => e.Username).IsUnique().HasFilter("[Username] IS NOT NULL");
                entity.HasIndex(e => e.Email).IsUnique().HasFilter("[Email] IS NOT NULL");
            }
            else
            {
                entity.HasIndex(e => e.Username).IsUnique();
                entity.HasIndex(e => e.Email).IsUnique();
            }
        });

        // Configure RefreshToken entity
        modelBuilder.Entity<RefreshToken>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Token).IsRequired().HasMaxLength(256);
            entity.Property(e => e.CreatedByIp).HasMaxLength(64).IsRequired(false);
            entity.Property(e => e.ReplacedByToken).HasMaxLength(256).IsRequired(false);
            entity.HasOne(e => e.User)
                  .WithMany(u => u.RefreshTokens)
                  .HasForeignKey(e => e.UserId)
                  .OnDelete(DeleteBehavior.Cascade);
        });

        // Configure OtpVerification entity
        modelBuilder.Entity<OtpVerification>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.Property(e => e.PhoneNumber).IsRequired().HasMaxLength(20);
            entity.Property(e => e.OtpHash).IsRequired().HasMaxLength(256);
            entity.Property(e => e.Salt).IsRequired().HasMaxLength(64);
        });
    }
}

