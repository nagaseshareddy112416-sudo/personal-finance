using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using FinanceApi.Data;
using FinanceApi.DTOs;
using FinanceApi.Models;
using FinanceApi.Services;

namespace FinanceApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class PurchasePlannerController : ControllerBase
{
    private readonly FinanceDbContext _context;

    public PurchasePlannerController(FinanceDbContext context)
    {
        _context = context;
    }

    // POST: api/purchaseplanner/calculate
    [HttpPost("calculate")]
    public ActionResult<PurchasePlannerResponse> CalculatePlan([FromBody] PurchasePlannerRequest request)
    {
        if (request.TargetAmount <= 0)
        {
            return BadRequest(new { message = "Target purchase amount must be greater than zero." });
        }

        int targetMonths = request.TargetMonths <= 0 ? 12 : request.TargetMonths;

        decimal downPaymentPct = request.DownPaymentPercentage;
        decimal downPaymentAmount = request.DownPaymentAmount;

        // Smart resolution: if explicit downPaymentAmount provided
        if (downPaymentAmount > 0)
        {
            if (downPaymentAmount > request.TargetAmount)
                downPaymentAmount = request.TargetAmount;
            downPaymentPct = Math.Round((downPaymentAmount / request.TargetAmount) * 100m, 2);
        }
        else if (downPaymentPct > 100m && request.TargetAmount > 0)
        {
            downPaymentAmount = Math.Min(downPaymentPct, request.TargetAmount);
            downPaymentPct = Math.Round((downPaymentAmount / request.TargetAmount) * 100m, 2);
        }
        else
        {
            if (downPaymentPct <= 0) downPaymentPct = 20m;
            if (downPaymentPct > 100m) downPaymentPct = 100m;
            downPaymentAmount = Math.Round((request.TargetAmount * downPaymentPct) / 100m, 2);
        }

        decimal loanAmount = Math.Max(0, request.TargetAmount - downPaymentAmount);
        decimal monthlySavingsReq = Math.Round(downPaymentAmount / targetMonths, 2);

        // EMI on remaining loan
        decimal estimatedEmi = 0;
        decimal totalLoanRepayment = 0;
        decimal totalInterest = 0;
        int loanMonths = request.LoanTenureYears * 12;

        if (loanAmount > 0 && loanMonths > 0)
        {
            double monthlyRate = (double)(request.AnnualInterestRate / 12m / 100m);
            if (monthlyRate > 0)
            {
                double factor = Math.Pow(1 + monthlyRate, loanMonths);
                double emi = ((double)loanAmount * monthlyRate * factor) / (factor - 1);
                estimatedEmi = Math.Round((decimal)emi, 2);
            }
            else
            {
                estimatedEmi = Math.Round(loanAmount / loanMonths, 2);
            }

            totalLoanRepayment = estimatedEmi * loanMonths;
            totalInterest = totalLoanRepayment - loanAmount;
        }

        var response = new PurchasePlannerResponse
        {
            ItemType = request.ItemType,
            ItemName = string.IsNullOrWhiteSpace(request.ItemName) ? "Target Purchase" : request.ItemName,
            TargetAmount = request.TargetAmount,
            DownPaymentAmount = downPaymentAmount,
            DownPaymentPercentage = downPaymentPct,
            TargetMonths = targetMonths,
            MonthlySavingsRequired = monthlySavingsReq,
            EstimatedLoanAmount = loanAmount,
            LoanTenureYears = request.LoanTenureYears,
            AnnualInterestRate = request.AnnualInterestRate,
            EstimatedEmi = estimatedEmi,
            TotalInterest = totalInterest,
            TotalRepayment = totalLoanRepayment
        };

        return Ok(response);
    }

    // GET: api/purchaseplanner/plans
    [HttpGet("plans")]
    public async Task<ActionResult<IEnumerable<PurchasePlan>>> GetPlans()
    {
        var uid = this.GetAuthenticatedUserId();
        if (uid == null) return Unauthorized(new { message = "User is not authenticated." });
        int userId = uid.Value;

        return await _context.PurchasePlans
            .Where(p => p.UserId == userId)
            .OrderByDescending(p => p.CreatedAt)
            .ToListAsync();
    }

    // POST: api/purchaseplanner/plans
    [HttpPost("plans")]
    public async Task<ActionResult<PurchasePlan>> SavePlan([FromBody] PurchasePlan plan)
    {
        var uid = this.GetAuthenticatedUserId();
        if (uid == null) return Unauthorized(new { message = "User is not authenticated." });
        int userId = uid.Value;

        if (plan.TargetAmount <= 0)
        {
            return BadRequest(new { message = "Target amount must be positive." });
        }

        // Auto-fix down payment calculations
        if (plan.DownPaymentPercentage > 100m && plan.TargetAmount > 0)
        {
            if (plan.DownPaymentAmount <= 0)
            {
                plan.DownPaymentAmount = Math.Min(plan.DownPaymentPercentage, plan.TargetAmount);
            }
            plan.DownPaymentPercentage = Math.Round((plan.DownPaymentAmount / plan.TargetAmount) * 100m, 2);
        }
        else if (plan.DownPaymentAmount <= 0 && plan.DownPaymentPercentage > 0)
        {
            plan.DownPaymentAmount = Math.Round((plan.TargetAmount * plan.DownPaymentPercentage) / 100m, 2);
        }

        if (plan.DownPaymentAmount > plan.TargetAmount)
        {
            plan.DownPaymentAmount = plan.TargetAmount;
            plan.DownPaymentPercentage = 100m;
        }

        if (plan.TargetMonths > 0 && plan.MonthlySavingsRequired <= 0)
        {
            plan.MonthlySavingsRequired = Math.Round(plan.DownPaymentAmount / plan.TargetMonths, 2);
        }

        plan.EstimatedLoanAmount = Math.Max(0, plan.TargetAmount - plan.DownPaymentAmount);

        if (plan.EstimatedEmi <= 0 && plan.EstimatedLoanAmount > 0 && plan.LoanTenureYears > 0)
        {
            int months = plan.LoanTenureYears * 12;
            double monthlyRate = (double)(plan.AnnualInterestRate / 12m / 100m);
            if (monthlyRate > 0)
            {
                double factor = Math.Pow(1 + monthlyRate, months);
                plan.EstimatedEmi = Math.Round((decimal)(((double)plan.EstimatedLoanAmount * monthlyRate * factor) / (factor - 1)), 2);
            }
            else
            {
                plan.EstimatedEmi = Math.Round(plan.EstimatedLoanAmount / months, 2);
            }
        }

        plan.UserId = userId;
        plan.CreatedAt = DateTime.UtcNow;
        _context.PurchasePlans.Add(plan);
        await _context.SaveChangesAsync();

        return CreatedAtAction(nameof(GetPlans), new { id = plan.Id }, plan);
    }

    // DELETE: api/purchaseplanner/plans/5
    [HttpDelete("plans/{id}")]
    public async Task<IActionResult> DeletePlan(int id)
    {
        var uid = this.GetAuthenticatedUserId();
        if (uid == null) return Unauthorized(new { message = "User is not authenticated." });
        int userId = uid.Value;

        var plan = await _context.PurchasePlans.FirstOrDefaultAsync(p => p.Id == id && p.UserId == userId);
        if (plan == null)
        {
            return NotFound(new { message = $"Plan {id} not found." });
        }

        _context.PurchasePlans.Remove(plan);
        await _context.SaveChangesAsync();

        return Ok(new { message = $"Purchase plan {id} deleted." });
    }
}
