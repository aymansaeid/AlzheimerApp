namespace AlzheimerApp.Application.DTOs.Locations;

/// <summary>A patient's most recent location record (used by the "no location for a long time" check).</summary>
public class PatientLastSeen
{
    public Guid PatientId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public DateTime LastSeenAt { get; set; }
    public double Latitude { get; set; }
    public double Longitude { get; set; }
    public int? BatteryLevel { get; set; }
}