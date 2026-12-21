using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using FinanceApi.Data;

namespace FinanceApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class HealthController : ControllerBase
{
    private readonly FinanceDbContext _context;

    public HealthController(FinanceDbContext context)
    {
        _context = context;
    }

    [HttpGet]
    public async Task<IActionResult> CheckHealth()
    {
        try
        {
            var canConnect = await _context.Database.CanConnectAsync();
            var incomeCount = await _context.Incomes.CountAsync();
            var expenseCount = await _context.Expenses.CountAsync();
            var loanCount = await _context.Loans.CountAsync();
            var planCount = await _context.PurchasePlans.CountAsync();

            return Ok(new
            {
                Status = "Healthy",
                Database = "Connected to SQL Server (FinanceDb)",
                CanConnect = canConnect,
                Counts = new
                {
                    Incomes = incomeCount,
                    Expenses = expenseCount,
                    Loans = loanCount,
                    PurchasePlans = planCount
                },
                Timestamp = DateTime.UtcNow
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                Status = "Unhealthy",
                Error = ex.Message,
                Timestamp = DateTime.UtcNow
            });
        }
    }
}

