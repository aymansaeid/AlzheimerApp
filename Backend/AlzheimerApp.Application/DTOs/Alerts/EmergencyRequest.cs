namespace AlzheimerApp.Application.DTOs.Alerts;

/// <summary>
/// Body of <c>POST /api/Alerts/emergency</c> (the patient's "Acil Durum" button). Everything is optional:
/// send the phone's current position if you have it, otherwise the last logged location is used.
/// </summary>
public class EmergencyRequest
{
    public double? Latitude { get; set; }
    public double? Longitude { get; set; }

    /// <summary>Optional short note, e.g. "Düştüm".</summary>
    public string? Message { get; set; }
}