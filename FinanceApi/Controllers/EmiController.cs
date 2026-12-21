using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using FinanceApi.Data;
using FinanceApi.DTOs;
using FinanceApi.Models;
using FinanceApi.Services;

namespace FinanceApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class EmiController : ControllerBase
{
    private readonly FinanceDbContext _context;

    public EmiController(FinanceDbContext context)
    {
        _context = context;
    }

    // POST: api/emi/calculate
    [HttpPost("calculate")]
    public ActionResult<EmiCalculationResponse> CalculateEmi([FromBody] EmiCalculationRequest request)
    {
        if (request.LoanAmount <= 0)
        {
            return BadRequest(new { message = "Loan amount must be greater than zero." });
        }

        int months = request.TenureMonths;
        if (months <= 0 && request.TenureYears.HasValue)
        {
            months = request.TenureYears.Value * 12;
        }

        if (months <= 0)
        {
            return BadRequest(new { message = "Tenure must be at least 1 month." });
        }

        decimal principal = request.LoanAmount;
        decimal annualRate = request.AnnualInterestRate;
        double monthlyRate = (double)(annualRate / 12m / 100m);

        decimal monthlyEmi;
        if (monthlyRate > 0)
        {
            double factor = Math.Pow(1 + monthlyRate, months);
            double emi = ((double)principal * monthlyRate * factor) / (factor - 1);
            monthlyEmi = Math.Round((decimal)emi, 2);
        }
        else
        {
            monthlyEmi = Math.Round(principal / months, 2);
        }

        decimal totalPayment = monthlyEmi * months;
        decimal totalInterest = totalPayment - principal;

        // Generate schedule
        var schedule = new List<AmortizationScheduleItemDto>();
        decimal openingBal = principal;

        for (int i = 1; i <= months; i++)
        {
            decimal interestPayment = Math.Round((decimal)((double)openingBal * monthlyRate), 2);
            decimal principalPayment = monthlyEmi - interestPayment;
            if (principalPayment > openingBal || i == months)
            {
                principalPayment = openingBal;
                interestPayment = Math.Max(0, monthlyEmi - principalPayment);
            }
            decimal closingBal = Math.Max(0, openingBal - principalPayment);

            schedule.Add(new AmortizationScheduleItemDto
            {
                MonthNumber = i,
                Emi = monthlyEmi,
                PrincipalPaid = principalPayment,
                InterestPaid = interestPayment,
                RemainingBalance = closingBal
            });

            openingBal = closingBal;
            if (openingBal <= 0) break;
        }

        var response = new EmiCalculationResponse
        {
            LoanAmount = principal,
            AnnualInterestRate = annualRate,
            TenureMonths = months,
            MonthlyEmi = monthlyEmi,
            TotalInterest = totalInterest,
            TotalRepayment = totalPayment,
            AmortizationSchedule = schedule
        };

        return Ok(response);
    }

    // GET: api/emi/loans (List existing active loans/EMIs)
    [HttpGet("loans")]
    public async Task<ActionResult<IEnumerable<Loan>>> GetLoans([FromQuery] bool? activeOnly)
    {
        var uid = this.GetAuthenticatedUserId();
        if (uid == null) return Unauthorized(new { message = "User is not authenticated." });
        int userId = uid.Value;

        var query = _context.Loans.Where(l => l.UserId == userId).AsQueryable();
        if (activeOnly == true)
        {
            query = query.Where(l => l.IsActive);
        }

        return await query.OrderByDescending(l => l.StartDate).ToListAsync();
    }

    // POST: api/emi/loans (Save loan as active EMI)
    [HttpPost("loans")]
    public async Task<ActionResult<Loan>> SaveLoan([FromBody] Loan loan)
    {
        var uid = this.GetAuthenticatedUserId();
        if (uid == null) return Unauthorized(new { message = "User is not authenticated." });
        int userId = uid.Value;

        if (loan.MonthlyEmi <= 0 && loan.PrincipalAmount > 0 && loan.TenureMonths > 0)
        {
            double monthlyRate = (double)(loan.AnnualInterestRate / 12m / 100m);
            if (monthlyRate > 0)
            {
                double factor = Math.Pow(1 + monthlyRate, loan.TenureMonths);
                loan.MonthlyEmi = Math.Round((decimal)(((double)loan.PrincipalAmount * monthlyRate * factor) / (factor - 1)), 2);
            }
            else
            {
                loan.MonthlyEmi = Math.Round(loan.PrincipalAmount / loan.TenureMonths, 2);
            }

            loan.TotalRepayment = loan.MonthlyEmi * loan.TenureMonths;
            loan.TotalInterest = loan.TotalRepayment - loan.PrincipalAmount;
        }

        if (loan.StartDate == default)
        {
            loan.StartDate = DateTime.Now;
        }

        loan.UserId = userId;
        loan.CreatedAt = DateTime.UtcNow;

        _context.Loans.Add(loan);
        await _context.SaveChangesAsync();

        return CreatedAtAction(nameof(GetLoans), new { id = loan.Id }, loan);
    }

    // DELETE: api/emi/loans/5
    [HttpDelete("loans/{id}")]
    public async Task<IActionResult> DeleteLoan(int id)
    {
        var uid = this.GetAuthenticatedUserId();
        if (uid == null) return Unauthorized(new { message = "User is not authenticated." });
        int userId = uid.Value;

        var loan = await _context.Loans.FirstOrDefaultAsync(l => l.Id == id && l.UserId == userId);
        if (loan == null)
        {
            return NotFound(new { message = $"Loan {id} not found." });
        }

        _context.Loans.Remove(loan);
        await _context.SaveChangesAsync();

        return Ok(new { message = $"Loan {id} removed." });
    }
}
