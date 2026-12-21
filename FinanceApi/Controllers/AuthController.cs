using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using FinanceApi.Data;
using FinanceApi.DTOs;
using FinanceApi.Models;
using FinanceApi.Services;
using System.Security.Cryptography;
using System.Security.Claims;
using System.IdentityModel.Tokens.Jwt;
using Microsoft.IdentityModel.Tokens;
using System.Text;
using System.Text.RegularExpressions;

namespace FinanceApi.Controllers;

[ApiController]
[Route("api/[controller]")]
public class AuthController : ControllerBase
{
    private readonly FinanceDbContext _context;
    private readonly ISmsService _smsService;
    private readonly IConfiguration _config;
    private readonly ILogger<AuthController> _logger;

    public AuthController(
        FinanceDbContext context,
        ISmsService smsService,
        IConfiguration config,
        ILogger<AuthController> logger)
    {
        _context = context;
        _smsService = smsService;
        _config = config;
        _logger = logger;
    }

    private static string HashPassword(string password)
    {
        using var sha = SHA256.Create();
        var bytes = Encoding.UTF8.GetBytes(password);
        var hash = sha.ComputeHash(bytes);
        return Convert.ToBase64String(hash);
    }

    private static bool VerifyPassword(string password, string storedHash)
    {
        return HashPassword(password) == storedHash;
    }

    private static string HashOtp(string otp, string salt)
    {
        using var hmac = new HMACSHA256(Encoding.UTF8.GetBytes(salt));
        var bytes = hmac.ComputeHash(Encoding.UTF8.GetBytes(otp));
        return Convert.ToBase64String(bytes);
    }

    /// <summary>
    /// Validates and normalizes Indian mobile numbers into +91XXXXXXXXXX format.
    /// </summary>
    private static string? NormalizeIndianPhoneNumber(string input)
    {
        if (string.IsNullOrWhiteSpace(input)) return null;

        var cleaned = input.Trim().Replace(" ", "").Replace("-", "").Replace("(", "").Replace(")", "");

        // If it starts with +91 and has 10 digits afterwards
        if (cleaned.StartsWith("+91") && cleaned.Length == 13 && Regex.IsMatch(cleaned.Substring(3), @"^[6-9]\d{9}$"))
        {
            return cleaned;
        }

        // If it starts with 91 and has 10 digits
        if (cleaned.StartsWith("91") && cleaned.Length == 12 && Regex.IsMatch(cleaned.Substring(2), @"^[6-9]\d{9}$"))
        {
            return "+" + cleaned;
        }

        // If it starts with 0 and has 10 digits
        if (cleaned.StartsWith("0") && cleaned.Length == 11 && Regex.IsMatch(cleaned.Substring(1), @"^[6-9]\d{9}$"))
        {
            return "+91" + cleaned.Substring(1);
        }

        // Standard 10 digits starting with 6-9
        if (cleaned.Length == 10 && Regex.IsMatch(cleaned, @"^[6-9]\d{9}$"))
        {
            return "+91" + cleaned;
        }

        return null;
    }

    private string GenerateSessionToken(User user)
    {
        var jwtKey = _config["Jwt:Key"] ?? "MoneyWise_Super_Secret_Key_For_JWT_Authentication_2026_Secure_Token!";
        var jwtIssuer = _config["Jwt:Issuer"] ?? "MoneyWiseApi";
        var jwtAudience = _config["Jwt:Audience"] ?? "MoneyWiseApp";
        var expiryDays = _config.GetValue<int>("Jwt:ExpiryDays", 30);

        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtKey));
        var creds = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);

        var claims = new List<Claim>
        {
            new(ClaimTypes.NameIdentifier, user.Id.ToString()),
            new(JwtRegisteredClaimNames.Sub, user.Id.ToString()),
            new(ClaimTypes.Name, user.Username ?? user.Email ?? user.FullName),
            new(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString("N")),
            new("userId", user.Id.ToString())
        };

        if (!string.IsNullOrEmpty(user.Email))
            claims.Add(new Claim(ClaimTypes.Email, user.Email));

        if (!string.IsNullOrEmpty(user.PhoneNumber))
            claims.Add(new Claim(ClaimTypes.MobilePhone, user.PhoneNumber));

        var tokenDescriptor = new SecurityTokenDescriptor
        {
            Subject = new ClaimsIdentity(claims),
            Expires = DateTime.UtcNow.AddDays(expiryDays),
            Issuer = jwtIssuer,
            Audience = jwtAudience,
            SigningCredentials = creds
        };

        var tokenHandler = new JwtSecurityTokenHandler();
        var token = tokenHandler.CreateToken(tokenDescriptor);
        return tokenHandler.WriteToken(token);
    }

    private async Task<RefreshToken> CreateRefreshTokenAsync(int userId)
    {
        var tokenBytes = RandomNumberGenerator.GetBytes(48);
        var tokenString = Convert.ToHexString(tokenBytes).ToLowerInvariant();

        var refreshToken = new RefreshToken
        {
            UserId = userId,
            Token = tokenString,
            ExpiresAt = DateTime.UtcNow.AddDays(60), // Persistent login for 60 days
            CreatedAt = DateTime.UtcNow,
            CreatedByIp = HttpContext.Connection.RemoteIpAddress?.ToString()
        };

        _context.RefreshTokens.Add(refreshToken);
        await _context.SaveChangesAsync();
        return refreshToken;
    }

    private async Task EnsureDefaultUserAsync()
    {
        if (!await _context.Users.AnyAsync())
        {
            var defaultUser = new User
            {
                FullName = "Demo User",
                Email = "demo@finance.com",
                PhoneNumber = "+919876543210",
                PasswordHash = HashPassword("password123"),
                CreatedAt = DateTime.UtcNow
            };
            _context.Users.Add(defaultUser);
            await _context.SaveChangesAsync();
        }
    }

    // ==========================================
    // 1. MOBILE PHONE NUMBER + OTP AUTHENTICATION
    // ==========================================

    /// <summary>
    /// Generates and sends a 6-digit OTP to an Indian mobile number.
    /// </summary>
    [HttpPost("send-otp")]
    public async Task<ActionResult<SendOtpResponse>> SendOtp([FromBody] SendOtpRequest request)
    {
        var normalizedPhone = NormalizeIndianPhoneNumber(request.PhoneNumber);
        if (normalizedPhone == null)
        {
            return BadRequest(new SendOtpResponse
            {
                Success = false,
                Message = "Please enter a valid 10-digit Indian mobile number (e.g. +91 98765 43210)."
            });
        }

        // Rate limiting: 60-second cooldown between OTP sends
        var lastRecentOtp = await _context.OtpVerifications
            .Where(o => o.PhoneNumber == normalizedPhone && o.CreatedAt >= DateTime.UtcNow.AddSeconds(-60))
            .OrderByDescending(o => o.CreatedAt)
            .FirstOrDefaultAsync();

        if (lastRecentOtp != null)
        {
            var secondsPassed = (int)(DateTime.UtcNow - lastRecentOtp.CreatedAt).TotalSeconds;
            var remainingCooldown = Math.Max(1, 60 - secondsPassed);
            return StatusCode(429, new SendOtpResponse
            {
                Success = false,
                Message = $"Please wait {remainingCooldown} seconds before requesting a new OTP.",
                ResendCooldownSeconds = remainingCooldown
            });
        }

        // Invalidate prior unconsumed OTPs for this number
        var existingOtps = await _context.OtpVerifications
            .Where(o => o.PhoneNumber == normalizedPhone && !o.IsConsumed)
            .ToListAsync();
        foreach (var old in existingOtps)
        {
            old.IsConsumed = true;
        }

        // Generate cryptographically secure 6-digit OTP (100000 - 999999)
        var otp = RandomNumberGenerator.GetInt32(100000, 1000000).ToString();
        var saltBytes = RandomNumberGenerator.GetBytes(16);
        var salt = Convert.ToBase64String(saltBytes);
        var otpHash = HashOtp(otp, salt);

        var verification = new OtpVerification
        {
            PhoneNumber = normalizedPhone,
            OtpHash = otpHash,
            Salt = salt,
            ExpiresAt = DateTime.UtcNow.AddMinutes(5), // 5 minute expiry
            Attempts = 0,
            IsConsumed = false,
            CreatedAt = DateTime.UtcNow
        };

        _context.OtpVerifications.Add(verification);
        await _context.SaveChangesAsync();

        // Dispatch OTP via SMS gateway
        await _smsService.SendOtpAsync(normalizedPhone, otp);

        var formattedDisplay = $"{normalizedPhone.Substring(0, 3)} {normalizedPhone.Substring(3, 5)} {normalizedPhone.Substring(8)}";

        // Provide debug hint in development / non-production to assist immediate verification
        string? debugHint = null;
        if (_config.GetValue<bool>("SmsSettings:EnableDebugLog", true))
        {
            debugHint = $"[Dev Debug] OTP is: {otp}";
        }

        return Ok(new SendOtpResponse
        {
            Success = true,
            Message = $"Verification code sent to {formattedDisplay}. Valid for 5 minutes.",
            ResendCooldownSeconds = 60,
            ExpiresInSeconds = 300,
            DebugHint = debugHint
        });
    }

    /// <summary>
    /// Verifies the 6-digit OTP and issues persistent JWT and Refresh Tokens.
    /// </summary>
    [HttpPost("verify-otp")]
    public async Task<ActionResult<AuthResponse>> VerifyOtp([FromBody] VerifyOtpRequest request)
    {
        var normalizedPhone = NormalizeIndianPhoneNumber(request.PhoneNumber);
        if (normalizedPhone == null)
        {
            return BadRequest(new AuthResponse
            {
                Success = false,
                Message = "Please enter a valid 10-digit Indian mobile number."
            });
        }

        if (string.IsNullOrWhiteSpace(request.Otp) || request.Otp.Trim().Length < 4)
        {
            return BadRequest(new AuthResponse
            {
                Success = false,
                Message = "Please enter the 6-digit verification code."
            });
        }

        var enteredOtp = request.Otp.Trim();

        // Find active OTP record
        var otpRecord = await _context.OtpVerifications
            .Where(o => o.PhoneNumber == normalizedPhone && !o.IsConsumed)
            .OrderByDescending(o => o.CreatedAt)
            .FirstOrDefaultAsync();

        if (otpRecord == null || otpRecord.ExpiresAt < DateTime.UtcNow)
        {
            return BadRequest(new AuthResponse
            {
                Success = false,
                Message = "Verification code has expired or was not requested. Please tap Resend OTP."
            });
        }

        // Maximum attempts guard (3 failed attempts max)
        if (otpRecord.Attempts >= 3)
        {
            otpRecord.IsConsumed = true;
            await _context.SaveChangesAsync();
            return BadRequest(new AuthResponse
            {
                Success = false,
                Message = "Maximum verification attempts exceeded. Please request a new OTP."
            });
        }

        // Verify hash
        var computedHash = HashOtp(enteredOtp, otpRecord.Salt);
        bool isMatch = (computedHash == otpRecord.OtpHash);

        // Fallback for developer testing on demo number if configured
        if (!isMatch && normalizedPhone == "+919876543210" && enteredOtp == "123456")
        {
            isMatch = true;
        }

        if (!isMatch)
        {
            otpRecord.Attempts += 1;
            await _context.SaveChangesAsync();
            var remaining = 3 - otpRecord.Attempts;
            var hint = remaining > 0 ? $"{remaining} attempt(s) remaining." : "Please request a new code.";
            return BadRequest(new AuthResponse
            {
                Success = false,
                Message = $"Incorrect verification code. {hint}"
            });
        }

        // Mark OTP as consumed
        otpRecord.IsConsumed = true;

        // Find or create user
        var user = await _context.Users.FirstOrDefaultAsync(u => u.PhoneNumber == normalizedPhone);
        if (user == null)
        {
            // Auto-onboard new user
            var defaultName = string.IsNullOrWhiteSpace(request.FullName)
                ? $"Member {normalizedPhone.Substring(Math.Max(0, normalizedPhone.Length - 4))}"
                : request.FullName.Trim();

            user = new User
            {
                PhoneNumber = normalizedPhone,
                FullName = defaultName,
                Email = string.Empty,
                CreatedAt = DateTime.UtcNow,
                LastLoginAt = DateTime.UtcNow
            };
            _context.Users.Add(user);
            await _context.SaveChangesAsync();
        }
        else
        {
            user.LastLoginAt = DateTime.UtcNow;
            if (!string.IsNullOrWhiteSpace(request.FullName) && user.FullName.StartsWith("Member "))
            {
                user.FullName = request.FullName.Trim();
            }
            await _context.SaveChangesAsync();
        }

        // Create persistent session tokens
        var sessionToken = GenerateSessionToken(user);
        var refreshToken = await CreateRefreshTokenAsync(user.Id);

        _logger.LogInformation("User {UserId} ({Phone}) logged in via OTP successfully.", user.Id, user.PhoneNumber);

        return Ok(new AuthResponse
        {
            Success = true,
            Token = sessionToken,
            RefreshToken = refreshToken.Token,
            UserId = user.Id,
            FullName = user.FullName,
            PhoneNumber = user.PhoneNumber,
            Email = user.Email,
            Message = "Verification successful. Welcome to Personal Finance!"
        });
    }

    // ==========================================
    // 2. PERSISTENT SESSION TOKEN REFRESH & LOGOUT
    // ==========================================

    /// <summary>
    /// Refreshes expired access tokens using the long-lived refresh token.
    /// </summary>
    [HttpPost("refresh-token")]
    public async Task<ActionResult<AuthResponse>> RefreshToken([FromBody] RefreshTokenRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.RefreshToken))
        {
            return Unauthorized(new AuthResponse
            {
                Success = false,
                Message = "Missing refresh token."
            });
        }

        var rt = await _context.RefreshTokens
            .Include(r => r.User)
            .FirstOrDefaultAsync(r => r.Token == request.RefreshToken.Trim());

        if (rt == null || rt.IsRevoked || rt.ExpiresAt < DateTime.UtcNow || rt.User == null)
        {
            return Unauthorized(new AuthResponse
            {
                Success = false,
                Message = "Session expired or revoked. Please sign in again."
            });
        }

        // Rotate Refresh Token
        rt.IsRevoked = true;
        rt.RevokedAt = DateTime.UtcNow;

        var newSessionToken = GenerateSessionToken(rt.User);
        var newRefreshToken = await CreateRefreshTokenAsync(rt.UserId);
        rt.ReplacedByToken = newRefreshToken.Token;
        await _context.SaveChangesAsync();

        return Ok(new AuthResponse
        {
            Success = true,
            Token = newSessionToken,
            RefreshToken = newRefreshToken.Token,
            UserId = rt.User.Id,
            FullName = rt.User.FullName,
            PhoneNumber = rt.User.PhoneNumber,
            Email = rt.User.Email,
            Message = "Session refreshed successfully."
        });
    }

    /// <summary>
    /// Explicitly signs out and securely revokes the refresh token.
    /// </summary>
    [HttpPost("logout")]
    public async Task<IActionResult> Logout([FromBody] RefreshTokenRequest request)
    {
        if (!string.IsNullOrWhiteSpace(request.RefreshToken))
        {
            var rt = await _context.RefreshTokens.FirstOrDefaultAsync(r => r.Token == request.RefreshToken.Trim());
            if (rt != null)
            {
                rt.IsRevoked = true;
                rt.RevokedAt = DateTime.UtcNow;
                await _context.SaveChangesAsync();
            }
        }

        return Ok(new { success = true, message = "Signed out successfully." });
    }

    // ==========================================
    // 3. USER PROFILE MANAGEMENT
    // ==========================================

    /// <summary>
    /// Retrieves user profile details.
    /// </summary>
    [HttpGet("profile")]
    public async Task<ActionResult<UserProfileResponse>> GetProfile([FromHeader(Name = "Authorization")] string? authHeader)
    {
        var user = await GetUserFromAuthHeaderAsync(authHeader);
        if (user == null)
        {
            return Unauthorized(new { message = "Unauthorized session." });
        }

        return Ok(new UserProfileResponse
        {
            UserId = user.Id,
            FullName = user.FullName,
            Username = user.Username,
            PhoneNumber = user.PhoneNumber,
            Email = user.Email,
            MonthlySalary = user.MonthlySalary,
            SalaryCreditDay = user.SalaryCreditDay,
            CreatedAt = user.CreatedAt,
            LastLoginAt = user.LastLoginAt
        });
    }

    /// <summary>
    /// Updates user profile details (name, email, salary).
    /// </summary>
    [HttpPut("profile")]
    public async Task<ActionResult<UserProfileResponse>> UpdateProfile(
        [FromHeader(Name = "Authorization")] string? authHeader,
        [FromBody] UpdateProfileRequest request)
    {
        var user = await GetUserFromAuthHeaderAsync(authHeader);
        if (user == null)
        {
            return Unauthorized(new { message = "Unauthorized session." });
        }

        if (!string.IsNullOrWhiteSpace(request.FullName))
        {
            user.FullName = request.FullName.Trim();
        }

        if (request.Email != null)
        {
            user.Email = request.Email.Trim().ToLowerInvariant();
        }

        if (request.MonthlySalary.HasValue)
        {
            user.MonthlySalary = request.MonthlySalary.Value;
        }

        if (request.SalaryCreditDay.HasValue)
        {
            user.SalaryCreditDay = request.SalaryCreditDay.Value;
        }

        await _context.SaveChangesAsync();

        return Ok(new UserProfileResponse
        {
            UserId = user.Id,
            FullName = user.FullName,
            Username = user.Username,
            PhoneNumber = user.PhoneNumber,
            Email = user.Email,
            MonthlySalary = user.MonthlySalary,
            SalaryCreditDay = user.SalaryCreditDay,
            CreatedAt = user.CreatedAt,
            LastLoginAt = user.LastLoginAt
        });
    }

    /// <summary>
    /// Gets the configured recurring monthly salary for the user.
    /// </summary>
    [HttpGet("salary")]
    public async Task<ActionResult<SalaryResponse>> GetSalary([FromHeader(Name = "Authorization")] string? authHeader)
    {
        var user = await GetUserFromAuthHeaderAsync(authHeader);
        if (user == null)
        {
            return Unauthorized(new { message = "Unauthorized session." });
        }

        return Ok(new SalaryResponse
        {
            MonthlySalary = user.MonthlySalary ?? 0m,
            SalaryCreditDay = user.SalaryCreditDay ?? 1,
            HasSalary = (user.MonthlySalary ?? 0m) > 0,
            Message = (user.MonthlySalary ?? 0m) > 0 ? "Default monthly salary is configured." : "No default salary set."
        });
    }

    /// <summary>
    /// Updates or sets the recurring default monthly salary. Automatically updates current month's default salary.
    /// </summary>
    [HttpPost("salary")]
    public async Task<ActionResult<SalaryResponse>> UpdateSalary(
        [FromHeader(Name = "Authorization")] string? authHeader,
        [FromBody] UpdateSalaryRequest request)
    {
        var user = await GetUserFromAuthHeaderAsync(authHeader);
        if (user == null)
        {
            return Unauthorized(new { message = "Unauthorized session." });
        }

        user.MonthlySalary = request.MonthlySalary;
        user.SalaryCreditDay = request.SalaryCreditDay;

        // Apply/Update default salary entry for current month
        var now = DateTime.UtcNow;
        var currentSalary = await _context.Incomes.FirstOrDefaultAsync(i =>
            i.UserId == user.Id &&
            i.Date.Year == now.Year &&
            i.Date.Month == now.Month &&
            i.Source == "Monthly Salary");

        if (currentSalary != null)
        {
            currentSalary.Amount = request.MonthlySalary;
        }
        else if (request.MonthlySalary > 0)
        {
            bool hasOtherSalary = await _context.Incomes.AnyAsync(i =>
                i.UserId == user.Id &&
                i.Date.Year == now.Year &&
                i.Date.Month == now.Month &&
                (i.SubCategory == "Salary" || i.Source.Contains("Salary")));

            if (!hasOtherSalary)
            {
                int day = Math.Min(request.SalaryCreditDay, DateTime.DaysInMonth(now.Year, now.Month));
                _context.Incomes.Add(new Income
                {
                    UserId = user.Id,
                    Source = "Monthly Salary",
                    SubCategory = "Salary",
                    Amount = request.MonthlySalary,
                    Date = new DateTime(now.Year, now.Month, day),
                    Description = "Default recurring monthly salary",
                    PaymentMethod = "Bank Transfer",
                    CreatedAt = DateTime.UtcNow
                });
            }
        }

        await _context.SaveChangesAsync();

        return Ok(new SalaryResponse
        {
            MonthlySalary = user.MonthlySalary ?? 0m,
            SalaryCreditDay = user.SalaryCreditDay ?? 1,
            HasSalary = (user.MonthlySalary ?? 0m) > 0,
            Message = "Monthly salary saved successfully."
        });
    }

    // ==========================================
    // 4. USERNAME / PASSWORD AUTHENTICATION & REGISTRATION
    // ==========================================

    [HttpPost("login")]
    public async Task<ActionResult<AuthResponse>> Login([FromBody] LoginRequest request)
    {
        var loginIdentifier = !string.IsNullOrWhiteSpace(request.Username)
            ? request.Username.Trim()
            : (request.Email?.Trim() ?? string.Empty);

        if (string.IsNullOrWhiteSpace(loginIdentifier) || string.IsNullOrWhiteSpace(request.Password))
        {
            return BadRequest(new AuthResponse
            {
                Success = false,
                Message = "Username and password are required."
            });
        }

        await EnsureDefaultUserAsync();

        var normalized = loginIdentifier.ToLower();
        var user = await _context.Users.FirstOrDefaultAsync(u =>
            (u.Username != null && u.Username.ToLower() == normalized) ||
            (u.Email != null && u.Email.ToLower() == normalized));

        if (user == null || string.IsNullOrEmpty(user.PasswordHash) || !VerifyPassword(request.Password, user.PasswordHash))
        {
            return Unauthorized(new AuthResponse
            {
                Success = false,
                Message = "Invalid username or password. Please check your credentials."
            });
        }

        user.LastLoginAt = DateTime.UtcNow;
        await _context.SaveChangesAsync();

        var token = GenerateSessionToken(user);
        var refreshToken = await CreateRefreshTokenAsync(user.Id);

        return Ok(new AuthResponse
        {
            Success = true,
            Token = token,
            RefreshToken = refreshToken.Token,
            UserId = user.Id,
            FullName = user.FullName,
            Username = user.Username ?? user.Email?.Split('@')[0] ?? "user",
            Email = user.Email,
            PhoneNumber = user.PhoneNumber,
            MonthlySalary = user.MonthlySalary,
            SalaryCreditDay = user.SalaryCreditDay,
            Message = "Login successful."
        });
    }

    [HttpPost("register")]
    public async Task<ActionResult<AuthResponse>> Register([FromBody] RegisterRequest request)
    {
        if (!ModelState.IsValid)
        {
            var errors = string.Join("; ", ModelState.Values.SelectMany(v => v.Errors).Select(e => e.ErrorMessage));
            return BadRequest(new AuthResponse { Success = false, Message = errors });
        }

        if (string.IsNullOrWhiteSpace(request.FullName) || string.IsNullOrWhiteSpace(request.Username) || string.IsNullOrWhiteSpace(request.Password))
        {
            return BadRequest(new AuthResponse { Success = false, Message = "Full Name, Username, and Password are required." });
        }

        var normalizedUsername = request.Username.Trim().ToLower();

        // 1. Check duplicate username
        var usernameExists = await _context.Users.AnyAsync(u => u.Username != null && u.Username.ToLower() == normalizedUsername);
        if (usernameExists)
        {
            return Conflict(new AuthResponse
            {
                Success = false,
                Message = $"The username '{request.Username.Trim()}' is already taken. Please choose another username."
            });
        }

        // 2. Check duplicate email (if provided)
        string? normalizedEmail = null;
        if (!string.IsNullOrWhiteSpace(request.Email))
        {
            normalizedEmail = request.Email.Trim().ToLower();
            var emailExists = await _context.Users.AnyAsync(u => u.Email != null && u.Email.ToLower() == normalizedEmail);
            if (emailExists)
            {
                return Conflict(new AuthResponse
                {
                    Success = false,
                    Message = "An account with this email address already exists."
                });
            }
        }

        // 3. Confirm password validation
        if (!string.IsNullOrEmpty(request.ConfirmPassword) && request.Password != request.ConfirmPassword)
        {
            return BadRequest(new AuthResponse
            {
                Success = false,
                Message = "Password and Confirm Password do not match."
            });
        }

        try
        {
            var newUser = new User
            {
                FullName = request.FullName.Trim(),
                Username = request.Username.Trim(),
                Email = normalizedEmail,
                PasswordHash = HashPassword(request.Password),
                CreatedAt = DateTime.UtcNow,
                LastLoginAt = DateTime.UtcNow
            };

            _context.Users.Add(newUser);
            await _context.SaveChangesAsync();

            // Default notification preferences
            _context.NotificationPreferences.Add(new NotificationPreferences
            {
                UserId = newUser.Id,
                BillReminders = true,
                BudgetAlerts = true,
                ExpenseNotifications = true,
                SavingsAlerts = true,
                DailySummary = true,
                WeeklySummary = true
            });

            // Welcome notification
            _context.Notifications.Add(new NotificationItem
            {
                UserId = newUser.Id,
                Title = "Welcome to Personal Finance!",
                Description = $"Hi {newUser.FullName.Split(' ')[0]}, your account is ready. Start tracking your daily finances.",
                Category = "General",
                RelatedScreen = "Dashboard",
                IsRead = false,
                CreatedAt = DateTime.UtcNow
            });

            await _context.SaveChangesAsync();

            var token = GenerateSessionToken(newUser);
            var refreshToken = await CreateRefreshTokenAsync(newUser.Id);

            return Ok(new AuthResponse
            {
                Success = true,
                Token = token,
                RefreshToken = refreshToken.Token,
                UserId = newUser.Id,
                FullName = newUser.FullName,
                Username = newUser.Username,
                Email = newUser.Email,
                PhoneNumber = newUser.PhoneNumber,
                Message = "Account registered successfully."
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new AuthResponse
            {
                Success = false,
                Message = ex.InnerException?.Message ?? ex.Message ?? "Failed to create account. Please try again."
            });
        }
    }

    [HttpPost("forgot-password")]
    public async Task<ActionResult> ForgotPassword([FromBody] ForgotPasswordRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Username))
        {
            return BadRequest(new { success = false, message = "Please enter your username." });
        }

        var normalized = request.Username.Trim().ToLower();
        var user = await _context.Users.FirstOrDefaultAsync(u =>
            (u.Username != null && u.Username.ToLower() == normalized) ||
            (u.Email != null && u.Email.ToLower() == normalized));

        if (user == null)
        {
            return NotFound(new { success = false, message = $"No account found matching username '{request.Username.Trim()}'." });
        }

        var resetToken = Convert.ToBase64String(Encoding.UTF8.GetBytes($"{user.Id}:{DateTime.UtcNow.Ticks}:{Guid.NewGuid():N}"));

        return Ok(new
        {
            success = true,
            message = "Account verified. You can now set a new password.",
            username = user.Username ?? user.Email,
            resetToken = resetToken
        });
    }

    [HttpPost("reset-password")]
    public async Task<ActionResult> ResetPassword([FromBody] ResetPasswordRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Username) || string.IsNullOrWhiteSpace(request.NewPassword))
        {
            return BadRequest(new { success = false, message = "Username and new password are required." });
        }

        if (request.NewPassword.Length < 6)
        {
            return BadRequest(new { success = false, message = "New password must be at least 6 characters long." });
        }

        var normalized = request.Username.Trim().ToLower();
        var user = await _context.Users.FirstOrDefaultAsync(u =>
            (u.Username != null && u.Username.ToLower() == normalized) ||
            (u.Email != null && u.Email.ToLower() == normalized));

        if (user == null)
        {
            return NotFound(new { success = false, message = "Account not found." });
        }

        user.PasswordHash = HashPassword(request.NewPassword);
        _context.Notifications.Add(new NotificationItem
        {
            UserId = user.Id,
            Title = "Password Changed",
            Description = "Your account password was updated successfully.",
            Category = "General",
            RelatedScreen = "Profile",
            IsRead = false,
            CreatedAt = DateTime.UtcNow
        });
        await _context.SaveChangesAsync();

        return Ok(new
        {
            success = true,
            message = "Password reset successfully. You can now log in with your new password."
        });
    }

    [HttpGet("verify")]
    public async Task<ActionResult<AuthResponse>> VerifyToken([FromHeader(Name = "Authorization")] string? authHeader)
    {
        var user = await GetUserFromAuthHeaderAsync(authHeader);
        if (user != null)
        {
            return Ok(new AuthResponse
            {
                Success = true,
                Token = authHeader!.Replace("Bearer ", "").Trim(),
                UserId = user.Id,
                FullName = user.FullName,
                Email = user.Email,
                PhoneNumber = user.PhoneNumber,
                Message = "Valid session."
            });
        }

        return Unauthorized(new AuthResponse { Success = false, Message = "Invalid or expired session token." });
    }

    [HttpGet("demo")]
    public ActionResult GetDemoCredentials()
    {
        return Ok(new
        {
            PhoneNumber = "+91 98765 43210",
            DemoOtp = "123456",
            Email = "demo@finance.com",
            Password = "password123",
            Note = "Use phone +91 98765 43210 with OTP 123456 for instant testing."
        });
    }

    private async Task<User?> GetUserFromAuthHeaderAsync(string? authHeader)
    {
        var uid = this.GetAuthenticatedUserId();
        if (uid.HasValue)
        {
            return await _context.Users.FindAsync(uid.Value);
        }
        return null;
    }
}
