using AlzheimerApp.Domain.Enums;

namespace AlzheimerApp.Domain.Entities;

public class AlertHistory
{
    public Guid Id { get; set; }

    public Guid PatientId { get; set; }
    public User? Patient { get; set; }

    public AlertType AlertType { get; set; }
    public string Message { get; set; } = string.Empty;

    /// <summary>LEGACY, not used anymore. Read state is per user: see <see cref="Reads"/>.</summary>
    public bool IsRead { get; set; }

    public DateTime SentAt { get; set; } = DateTime.UtcNow;

    /// <summary>Who has read this alert (one row per user).</summary>
    public List<AlertRead> Reads { get; set; } = new();
}