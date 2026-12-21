using System.ComponentModel.DataAnnotations;

namespace FinanceApi.Models;

public class OtpVerification
{
    [Key]
    public int Id { get; set; }

    [Required]
    [MaxLength(20)]
    public string PhoneNumber { get; set; } = string.Empty;

    [Required]
    [MaxLength(256)]
    public string OtpHash { get; set; } = string.Empty;

    [Required]
    [MaxLength(64)]
    public string Salt { get; set; } = string.Empty;

    public DateTime ExpiresAt { get; set; }

    public int Attempts { get; set; } = 0;

    public bool IsConsumed { get; set; } = false;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
