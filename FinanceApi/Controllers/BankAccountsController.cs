using FinanceApi.Data;
using FinanceApi.Models;
using FinanceApi.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace FinanceApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class BankAccountsController : ControllerBase
{
    private readonly FinanceDbContext _db;

    public BankAccountsController(FinanceDbContext db)
    {
        _db = db;
    }

    [HttpGet]
    public async Task<IActionResult> GetAccounts()
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        var accounts = await _db.BankAccounts
            .Where(b => b.UserId == uid && b.IsActive)
            .OrderByDescending(b => b.CreatedAt)
            .ToListAsync();

        return Ok(new { success = true, data = accounts });
    }

    [HttpPost]
    public async Task<IActionResult> CreateAccount([FromBody] BankAccount account)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        account.UserId = uid;
        account.CreatedAt = DateTime.UtcNow;

        _db.BankAccounts.Add(account);
        await _db.SaveChangesAsync();

        return Ok(new { success = true, data = account, message = "Bank account added successfully." });
    }

    [HttpPut("{id}")]
    public async Task<IActionResult> UpdateAccount(int id, [FromBody] BankAccount updated)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        var existing = await _db.BankAccounts.FirstOrDefaultAsync(b => b.Id == id && b.UserId == uid);
        if (existing == null)
            return NotFound(new { success = false, message = "Account not found." });

        existing.BankName = updated.BankName;
        existing.AccountNickname = updated.AccountNickname;
        existing.AccountType = updated.AccountType;
        existing.MaskedAccountNumber = updated.MaskedAccountNumber;
        existing.CurrentBalance = updated.CurrentBalance;

        await _db.SaveChangesAsync();
        return Ok(new { success = true, data = existing, message = "Bank account updated successfully." });
    }

    [HttpDelete("{id}")]
    public async Task<IActionResult> DeleteAccount(int id)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        var existing = await _db.BankAccounts.FirstOrDefaultAsync(b => b.Id == id && b.UserId == uid);
        if (existing == null)
            return NotFound(new { success = false, message = "Account not found." });

        existing.IsActive = false; // Soft delete
        await _db.SaveChangesAsync();
        return Ok(new { success = true, message = "Bank account removed successfully." });
    }
}
