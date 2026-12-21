using FinanceApi.Data;
using FinanceApi.Models;
using FinanceApi.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace FinanceApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class MerchantRulesController : ControllerBase
{
    private readonly FinanceDbContext _db;

    public MerchantRulesController(FinanceDbContext db)
    {
        _db = db;
    }

    [HttpGet]
    public async Task<IActionResult> GetRules()
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        var rules = await _db.UserMerchantRules
            .Where(r => r.UserId == uid && r.IsActive)
            .OrderByDescending(r => r.CreatedAt)
            .ToListAsync();

        return Ok(new { success = true, data = rules });
    }

    [HttpPost]
    public async Task<IActionResult> CreateRule([FromBody] UserMerchantRule rule)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        if (string.IsNullOrWhiteSpace(rule.MerchantPattern))
            return BadRequest(new { success = false, message = "Merchant pattern cannot be empty." });

        rule.UserId = uid;
        rule.MerchantPattern = rule.MerchantPattern.Trim().ToUpperInvariant();
        rule.CreatedAt = DateTime.UtcNow;

        _db.UserMerchantRules.Add(rule);
        await _db.SaveChangesAsync();

        return Ok(new { success = true, data = rule, message = "Categorization rule saved successfully." });
    }

    [HttpPut("{id}")]
    public async Task<IActionResult> UpdateRule(int id, [FromBody] UserMerchantRule updated)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        var existing = await _db.UserMerchantRules.FirstOrDefaultAsync(r => r.Id == id && r.UserId == uid);
        if (existing == null)
            return NotFound(new { success = false, message = "Rule not found." });

        existing.MerchantPattern = updated.MerchantPattern.Trim().ToUpperInvariant();
        existing.MatchType = updated.MatchType;
        existing.AssignedCategory = updated.AssignedCategory;
        existing.AssignedType = updated.AssignedType;
        existing.IsActive = updated.IsActive;

        await _db.SaveChangesAsync();
        return Ok(new { success = true, data = existing, message = "Rule updated successfully." });
    }

    [HttpDelete("{id}")]
    public async Task<IActionResult> DeleteRule(int id)
    {
        var userId = this.GetAuthenticatedUserId();
        if (userId == null) return Unauthorized(new { message = "User is not authenticated." });
        int uid = userId.Value;

        var existing = await _db.UserMerchantRules.FirstOrDefaultAsync(r => r.Id == id && r.UserId == uid);
        if (existing == null)
            return NotFound(new { success = false, message = "Rule not found." });

        _db.UserMerchantRules.Remove(existing);
        await _db.SaveChangesAsync();
        return Ok(new { success = true, message = "Rule deleted successfully." });
    }
}
