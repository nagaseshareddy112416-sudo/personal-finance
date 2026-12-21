using System.ComponentModel.DataAnnotations;

namespace FinanceApi.Models;

public class AppRelease
{
    [Key]
    public int Id { get; set; }

    public int VersionCode { get; set; }

    [Required]
    [MaxLength(32)]
    public string VersionName { get; set; } = string.Empty;

    [Required]
    [MaxLength(1000)]
    public string ApkUrl { get; set; } = string.Empty;

    [MaxLength(2000)]
    public string? ReleaseNotes { get; set; }

    public bool IsMandatory { get; set; } = false;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
