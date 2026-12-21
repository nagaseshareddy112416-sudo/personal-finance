using System.ComponentModel.DataAnnotations;

namespace FinanceApi.Models;

public class User
{
    [Key]
    public int Id { get; set; }

    [Required]
    [MaxLength(100)]
    public string FullName { get; set; } = string.Empty;

    [MaxLength(50)]
    public string? Username { get; set; }

    [MaxLength(20)]
    public string? PhoneNumber { get; set; }

    [MaxLength(150)]
    public string? Email { get; set; }

    [MaxLength(250)]
    public string? PasswordHash { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public DateTime? LastLoginAt { get; set; }

    public decimal? MonthlySalary { get; set; }

    public int? SalaryCreditDay { get; set; } = 1;

    public ICollection<RefreshToken> RefreshTokens { get; set; } = new List<RefreshToken>();
}
