using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using FinanceApi.Data;
using FinanceApi.Models;

namespace FinanceApi.Controllers;

[ApiController]
[Route("api/app")]
public class AppReleasesController : ControllerBase
{
    private readonly FinanceDbContext _context;
    private readonly IConfiguration _config;

    public AppReleasesController(FinanceDbContext context, IConfiguration config)
    {
        _context = context;
        _config = config;
    }

    public class PublishReleaseRequest
    {
        public int VersionCode { get; set; }
        public string VersionName { get; set; } = string.Empty;
        public string ApkUrl { get; set; } = string.Empty;
        public string? ReleaseNotes { get; set; }
        public bool IsMandatory { get; set; } = false;
    }

    /// <summary>
    /// Returns the latest available APK release for in-app update checks.
    /// </summary>
    [HttpGet("latest-release")]
    public async Task<IActionResult> GetLatestRelease()
    {
        var latest = await _context.AppReleases
            .OrderByDescending(r => r.VersionCode)
            .ThenByDescending(r => r.Id)
            .FirstOrDefaultAsync();

        if (latest == null)
        {
            return Ok(new
            {
                hasRelease = false,
                versionCode = 1,
                versionName = "1.0.0",
                apkUrl = "",
                releaseNotes = "",
                isMandatory = false
            });
        }

        return Ok(new
        {
            hasRelease = true,
            id = latest.Id,
            versionCode = latest.VersionCode,
            versionName = latest.VersionName,
            apkUrl = latest.ApkUrl,
            releaseNotes = latest.ReleaseNotes ?? "",
            isMandatory = latest.IsMandatory,
            createdAt = latest.CreatedAt
        });
    }

    /// <summary>
    /// Publishes a new APK release entry (e.g. pointing to Supabase Storage public APK URL).
    /// Requires X-Admin-Key header matching ADMIN_RELEASE_KEY env var (or authenticated user).
    /// </summary>
    [HttpPost("releases")]
    public async Task<IActionResult> PublishRelease(
        [FromBody] PublishReleaseRequest request,
        [FromHeader(Name = "X-Admin-Key")] string? adminKey)
    {
        var expectedKey = Environment.GetEnvironmentVariable("ADMIN_RELEASE_KEY")
            ?? _config["AdminReleaseKey"]
            ?? "MoneyWise_Release_2026";

        if (string.IsNullOrWhiteSpace(adminKey) || adminKey != expectedKey)
        {
            return Unauthorized(new { success = false, message = "Invalid admin release key." });
        }

        if (request.VersionCode <= 0 || string.IsNullOrWhiteSpace(request.VersionName) || string.IsNullOrWhiteSpace(request.ApkUrl))
        {
            return BadRequest(new { success = false, message = "VersionCode, VersionName, and ApkUrl are required." });
        }

        var release = new AppRelease
        {
            VersionCode = request.VersionCode,
            VersionName = request.VersionName.Trim(),
            ApkUrl = request.ApkUrl.Trim(),
            ReleaseNotes = request.ReleaseNotes?.Trim(),
            IsMandatory = request.IsMandatory,
            CreatedAt = DateTime.UtcNow
        };

        _context.AppReleases.Add(release);
        await _context.SaveChangesAsync();

        return Ok(new { success = true, release });
    }
}
