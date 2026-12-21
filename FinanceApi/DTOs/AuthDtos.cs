using System.ComponentModel.DataAnnotations;

namespace FinanceApi.DTOs;

public class LoginRequest
{
    // Can be username or email
    [Required]
    public string Username { get; set; } = string.Empty;

    // Backward compatibility property
    public string? Email { get; set; }

    [Required]
    public string Password { get; set; } = string.Empty;

    public bool RememberMe { get; set; } = true;
}

public class RegisterRequest
{
    [Required]
    [MaxLength(100)]
    public string FullName { get; set; } = string.Empty;

    [Required]
    [MaxLength(50)]
    [MinLength(3)]
    [RegularExpression(@"^[a-zA-Z0-9._-]+$", ErrorMessage = "Username can only contain letters, numbers, dots, hyphens, and underscores.")]
    public string Username { get; set; } = string.Empty;

    [EmailAddress]
    public string? Email { get; set; }

    [Required]
    [MinLength(6, ErrorMessage = "Password must be at least 6 characters long.")]
    public string Password { get; set; } = string.Empty;

    public string? ConfirmPassword { get; set; }
}

public class ForgotPasswordRequest
{
    [Required]
    public string Username { get; set; } = string.Empty;

    public string? Email { get; set; }
}

public class ResetPasswordRequest
{
    [Required]
    public string Username { get; set; } = string.Empty;

    [Required]
    [MinLength(6, ErrorMessage = "Password must be at least 6 characters long.")]
    public string NewPassword { get; set; } = string.Empty;

    public string? ResetToken { get; set; }
}

public class SendOtpRequest
{
    [Required]
    public string PhoneNumber { get; set; } = string.Empty;
}

public class SendOtpResponse
{
    public bool Success { get; set; }
    public string Message { get; set; } = string.Empty;
    public int ResendCooldownSeconds { get; set; } = 60;
    public int ExpiresInSeconds { get; set; } = 300;
    public string? DebugHint { get; set; }
}

public class VerifyOtpRequest
{
    [Required]
    public string PhoneNumber { get; set; } = string.Empty;

    [Required]
    [MinLength(4)]
    [MaxLength(8)]
    public string Otp { get; set; } = string.Empty;

    public string? FullName { get; set; }
}

public class RefreshTokenRequest
{
    [Required]
    public string Token { get; set; } = string.Empty;

    [Required]
    public string RefreshToken { get; set; } = string.Empty;
}

public class AuthResponse
{
    public bool Success { get; set; }
    public string Token { get; set; } = string.Empty;
    public string RefreshToken { get; set; } = string.Empty;
    public int UserId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string? Username { get; set; }
    public string? PhoneNumber { get; set; }
    public string? Email { get; set; }
    public decimal? MonthlySalary { get; set; }
    public int? SalaryCreditDay { get; set; }
    public string Message { get; set; } = string.Empty;
}

public class UserProfileResponse
{
    public int UserId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string? Username { get; set; }
    public string? PhoneNumber { get; set; }
    public string? Email { get; set; }
    public decimal? MonthlySalary { get; set; }
    public int? SalaryCreditDay { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? LastLoginAt { get; set; }
}

public class UpdateProfileRequest
{
    [Required]
    [MaxLength(100)]
    public string FullName { get; set; } = string.Empty;

    [MaxLength(50)]
    public string? Username { get; set; }

    [EmailAddress]
    public string? Email { get; set; }

    public decimal? MonthlySalary { get; set; }
    public int? SalaryCreditDay { get; set; }
}

public class UpdateSalaryRequest
{
    [Required]
    [Range(0, 100000000, ErrorMessage = "Salary must be a positive value.")]
    public decimal MonthlySalary { get; set; }

    [Range(1, 31, ErrorMessage = "Salary credit day must be between 1 and 31.")]
    public int SalaryCreditDay { get; set; } = 1;
}

public class SalaryResponse
{
    public bool Success { get; set; } = true;
    public decimal MonthlySalary { get; set; }
    public int SalaryCreditDay { get; set; }
    public bool HasSalary { get; set; }
    public string Message { get; set; } = string.Empty;
}
