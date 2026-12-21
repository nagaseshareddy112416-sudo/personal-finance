using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Storage;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;
using System.Text;
using FinanceApi.Data;
using FinanceApi.Models;
using FinanceApi.Services;

// Enable legacy timestamp behavior for Npgsql so DateTime.Now/UtcNow work seamlessly with PostgreSQL
AppContext.SetSwitch("Npgsql.EnableLegacyTimestampBehavior", true);

// Optional one-shot CLI mode: dotnet run -- --migrate-to-supabase "<postgres_url>"
if (args.Length >= 2 && args[0] == "--migrate-to-supabase")
{
    var localSql = "Server=.\\SQLEXPRESS;Database=FinanceDb;Trusted_Connection=True;TrustServerCertificate=True;MultipleActiveResultSets=true;";
    var exitCode = await SupabaseMigrationService.MigrateFromSqlServerToPostgresAsync(localSql, args[1]);
    Environment.Exit(exitCode);
    return;
}

var builder = WebApplication.CreateBuilder(args);

// 1. Add Services to the container
builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(c =>
{
    c.SwaggerDoc("v1", new OpenApiInfo { Title = "MoneyWise API", Version = "v1" });
    c.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme
    {
        Description = "JWT Authorization header using the Bearer scheme. Example: \"Authorization: Bearer {token}\"",
        Name = "Authorization",
        In = ParameterLocation.Header,
        Type = SecuritySchemeType.ApiKey,
        Scheme = "Bearer"
    });
    c.AddSecurityRequirement(new OpenApiSecurityRequirement
    {
        {
            new OpenApiSecurityScheme
            {
                Reference = new OpenApiReference
                {
                    Type = ReferenceType.SecurityScheme,
                    Id = "Bearer"
                }
            },
            Array.Empty<string>()
        }
    });
});
builder.Services.AddHttpClient();
builder.Services.AddScoped<FinanceApi.Services.ISmsService, FinanceApi.Services.SmsService>();

// JWT Authentication Configuration
var jwtKey = builder.Configuration["Jwt:Key"] ?? "MoneyWise_Super_Secret_Key_For_JWT_Authentication_2026_Secure_Token!";
var jwtIssuer = builder.Configuration["Jwt:Issuer"] ?? "MoneyWiseApi";
var jwtAudience = builder.Configuration["Jwt:Audience"] ?? "MoneyWiseApp";

builder.Services.AddAuthentication(options =>
{
    options.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
    options.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
})
.AddJwtBearer(options =>
{
    options.RequireHttpsMetadata = false;
    options.SaveToken = true;
    options.TokenValidationParameters = new TokenValidationParameters
    {
        ValidateIssuer = true,
        ValidateAudience = true,
        ValidateLifetime = true,
        ValidateIssuerSigningKey = true,
        ValidIssuer = jwtIssuer,
        ValidAudience = jwtAudience,
        IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtKey)),
        ClockSkew = TimeSpan.FromMinutes(5)
    };
});

// Smart Statement Import Services
builder.Services.AddScoped<ITransactionClassificationEngine, TransactionClassificationEngine>();
builder.Services.AddScoped<IDuplicateDetector, DuplicateDetector>();
builder.Services.AddScoped<IStatementParser, CsvStatementParser>();
builder.Services.AddScoped<IStatementParser, ExcelStatementParser>();
builder.Services.AddScoped<IStatementParser, PdfStatementParser>();
builder.Services.AddScoped<IStatementImportService, StatementImportService>();

// 2. Add Database Context (Supports Supabase PostgreSQL via DATABASE_URL / ConnectionStrings, or local SQL Server)
var rawConn = Environment.GetEnvironmentVariable("DATABASE_URL")
    ?? builder.Configuration.GetConnectionString("DefaultConnection")
    ?? "Server=.\\SQLEXPRESS;Database=FinanceDb;Trusted_Connection=True;TrustServerCertificate=True;MultipleActiveResultSets=true;";

static string ConvertPostgresUriToConnectionString(string uriString)
{
    var uri = new Uri(uriString);
    var userInfo = uri.UserInfo.Split(':', 2);
    var username = Uri.UnescapeDataString(userInfo[0]);
    var password = userInfo.Length > 1 ? Uri.UnescapeDataString(userInfo[1]) : "";
    var database = uri.AbsolutePath.TrimStart('/');
    var port = uri.Port > 0 ? uri.Port : 5432;
    return $"Host={uri.Host};Port={port};Database={database};Username={username};Password={password};SSL Mode=Require;Trust Server Certificate=true;Pooling=true;Maximum Pool Size=10;Keepalive=30;Connection Idle Lifetime=60;Connection Pruning Interval=10;";
}

bool isPostgres = rawConn.StartsWith("postgres://", StringComparison.OrdinalIgnoreCase)
    || rawConn.StartsWith("postgresql://", StringComparison.OrdinalIgnoreCase)
    || rawConn.Contains("Host=", StringComparison.OrdinalIgnoreCase);

if (isPostgres)
{
    var pgConn = (rawConn.StartsWith("postgres://", StringComparison.OrdinalIgnoreCase) ||
                  rawConn.StartsWith("postgresql://", StringComparison.OrdinalIgnoreCase))
        ? ConvertPostgresUriToConnectionString(rawConn)
        : rawConn;

    builder.Services.AddDbContext<FinanceDbContext>(options =>
        options.UseNpgsql(pgConn, npgsql =>
            npgsql.EnableRetryOnFailure(maxRetryCount: 5, maxRetryDelay: TimeSpan.FromSeconds(5), errorCodesToAdd: null)));
}
else
{
    builder.Services.AddDbContext<FinanceDbContext>(options =>
        options.UseSqlServer(rawConn));
}

// 3. Add CORS policy to allow Flutter App connections
builder.Services.AddCors(options =>
{
    options.AddPolicy("AllowAll", policy =>
    {
        policy.AllowAnyOrigin()
              .AllowAnyHeader()
              .AllowAnyMethod();
    });
});

// Configure Kestrel to listen on PORT env var (for Render/Railway/Cloud) or 5000 locally
var portEnv = Environment.GetEnvironmentVariable("PORT");
var listenPort = int.TryParse(portEnv, out var parsedPort) ? parsedPort : 5000;
builder.WebHost.ConfigureKestrel(serverOptions =>
{
    serverOptions.ListenAnyIP(listenPort);
});

var app = builder.Build();

// 4. Ensure Database and Tables are created automatically on startup
using (var scope = app.Services.CreateScope())
{
    var dbContext = scope.ServiceProvider.GetRequiredService<FinanceDbContext>();
    try
    {
        dbContext.Database.EnsureCreated();
        // If another table (e.g. app_releases) existed before EF Core initialized, ensure EF Core tables are created
        try
        {
            _ = dbContext.Users.Any();
        }
        catch
        {
            var creator = dbContext.GetService<IRelationalDatabaseCreator>();
            creator.CreateTables();
        }

        // Seed default Bank Account if none exists
        if (!dbContext.BankAccounts.Any())
        {
            dbContext.BankAccounts.Add(new BankAccount
            {
                UserId = 1,
                BankName = "Primary Bank",
                AccountNickname = "Main Account",
                AccountType = "Savings",
                MaskedAccountNumber = "•••• 4321",
                OpeningBalance = 25000,
                CurrentBalance = 25000,
                IsActive = true,
                CreatedAt = DateTime.UtcNow
            });
            dbContext.SaveChanges();
        }

        // Seed default User Merchant Rules if none exists
        if (!dbContext.UserMerchantRules.Any())
        {
            dbContext.UserMerchantRules.AddRange(
                new UserMerchantRule { UserId = 1, MerchantPattern = "SWIGGY", MatchType = "Contains", AssignedCategory = "Food & Dining", AssignedType = "Expense" },
                new UserMerchantRule { UserId = 1, MerchantPattern = "ZOMATO", MatchType = "Contains", AssignedCategory = "Food & Dining", AssignedType = "Expense" },
                new UserMerchantRule { UserId = 1, MerchantPattern = "UBER", MatchType = "Contains", AssignedCategory = "Transportation", AssignedType = "Expense" },
                new UserMerchantRule { UserId = 1, MerchantPattern = "OLA", MatchType = "Contains", AssignedCategory = "Transportation", AssignedType = "Expense" },
                new UserMerchantRule { UserId = 1, MerchantPattern = "DMART", MatchType = "Contains", AssignedCategory = "Groceries", AssignedType = "Expense" },
                new UserMerchantRule { UserId = 1, MerchantPattern = "BLINKIT", MatchType = "Contains", AssignedCategory = "Groceries", AssignedType = "Expense" },
                new UserMerchantRule { UserId = 1, MerchantPattern = "ZEPTO", MatchType = "Contains", AssignedCategory = "Groceries", AssignedType = "Expense" },
                new UserMerchantRule { UserId = 1, MerchantPattern = "AMAZON", MatchType = "Contains", AssignedCategory = "Shopping", AssignedType = "Expense" },
                new UserMerchantRule { UserId = 1, MerchantPattern = "FLIPKART", MatchType = "Contains", AssignedCategory = "Shopping", AssignedType = "Expense" },
                new UserMerchantRule { UserId = 1, MerchantPattern = "NETFLIX", MatchType = "Contains", AssignedCategory = "Entertainment", AssignedType = "Expense" },
                new UserMerchantRule { UserId = 1, MerchantPattern = "SPOTIFY", MatchType = "Contains", AssignedCategory = "Entertainment", AssignedType = "Expense" }
            );
            dbContext.SaveChanges();
        }
    }
    catch (Exception ex)
    {
        Console.WriteLine($"[Database Init Note]: {ex.Message}");
    }
}

// 5. Middleware pipeline
if (app.Environment.IsDevelopment() || true)
{
    app.UseDeveloperExceptionPage();
    app.UseSwagger();
    app.UseSwaggerUI(c =>
    {
        c.SwaggerEndpoint("/swagger/v1/swagger.json", "MoneyWise API v1");
        c.RoutePrefix = "swagger"; // Serves Swagger UI at /swagger
    });
}

app.UseCors("AllowAll");

app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();

// Health check endpoint for 24/7 cloud uptime monitoring
app.MapGet("/health", () => Results.Ok(new { status = "healthy", timestamp = DateTime.UtcNow }));

// Redirect root to /swagger so both http://localhost:5000/ and http://localhost:5000/swagger open Swagger
app.MapGet("/", () => Results.Redirect("/swagger"));

app.Run();
