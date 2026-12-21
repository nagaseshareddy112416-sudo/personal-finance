using System.Security.Claims;
using System.Text;
using Microsoft.AspNetCore.Mvc;

namespace FinanceApi.Services;

public static class AuthExtensions
{
    /// <summary>
    /// Retrieves the current authenticated User ID from JWT claims or bearer token.
    /// Returns null if unauthenticated.
    /// </summary>
    public static int? GetAuthenticatedUserId(this ControllerBase controller)
    {
        // 1. Try standard ASP.NET Core ClaimsPrincipal (populated by JwtBearer)
        var claimValue = controller.User.FindFirst(ClaimTypes.NameIdentifier)?.Value
                         ?? controller.User.FindFirst("sub")?.Value
                         ?? controller.User.FindFirst("userId")?.Value;

        if (!string.IsNullOrEmpty(claimValue) && int.TryParse(claimValue, out int userId))
        {
            return userId;
        }

        // 2. Fallback: Parse Bearer token from Authorization header directly
        var authHeader = controller.Request.Headers["Authorization"].FirstOrDefault();
        if (!string.IsNullOrWhiteSpace(authHeader))
        {
            var token = authHeader.Replace("Bearer ", "", StringComparison.OrdinalIgnoreCase).Trim();

            // Try JWT token decoding
            try
            {
                var handler = new System.IdentityModel.Tokens.Jwt.JwtSecurityTokenHandler();
                if (handler.CanReadToken(token))
                {
                    var jwt = handler.ReadJwtToken(token);
                    var sub = jwt.Claims.FirstOrDefault(c => c.Type == ClaimTypes.NameIdentifier || c.Type == "sub" || c.Type == "userId")?.Value;
                    if (!string.IsNullOrEmpty(sub) && int.TryParse(sub, out int jwtId))
                    {
                        return jwtId;
                    }
                }
            }
            catch { }

            // Try base64 custom session token format: userId:phone_or_email:ticks:guid
            try
            {
                var raw = Encoding.UTF8.GetString(Convert.FromBase64String(token));
                var parts = raw.Split(':');
                if (parts.Length >= 2 && int.TryParse(parts[0], out int b64Id))
                {
                    return b64Id;
                }
            }
            catch { }
        }

        return null;
    }
}
