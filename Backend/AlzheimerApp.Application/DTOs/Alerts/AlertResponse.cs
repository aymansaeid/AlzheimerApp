using AlzheimerApp.Domain.Enums;

namespace AlzheimerApp.Application.DTOs.Alerts;

public class AlertResponse
{
    public Guid Id { get; set; }
    public Guid PatientId { get; set; }

    /// <summary>0 = SafeZoneBreach, 1 = AnomalyDetected (unused), 2 = MedicineMissed, 3 = Emergency (SOS).</summary>
    public AlertType AlertType { get; set; }

    public string Message { get; set; } = string.Empty;

    /// <summary>Whether the CALLER has read this alert (read state is per user).</summary>
    public bool IsRead { get; set; }

    public DateTime SentAt { get; set; }
}