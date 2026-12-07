using AlzheimerApp.Domain.Enums;

namespace AlzheimerApp.Domain.Entities;

public class LocationLog
{
    public Guid Id { get; set; }

    public Guid PatientId { get; set; }
    public User? Patient { get; set; }

    public double Latitude { get; set; }
    public double Longitude { get; set; }
    public float AccuracyMeters { get; set; }
    public DateTime RecordedAt { get; set; } = DateTime.UtcNow;

    /// <summary>Safe zone status when this location was recorded: 0 = no safe zone, 1 = inside, 2 = outside.</summary>
    public SafeZoneStatus ZoneStatus { get; set; }

    /// <summary>A safe zone push (exit, still outside, back inside) was sent for this location.</summary>
    public bool AlertSent { get; set; }

    /// <summary>Phone battery level (0–100) when the location was recorded. Null for old clients.</summary>
    public int? BatteryLevel { get; set; }

    /// <summary>Whether the phone was charging when the location was recorded. Null if unknown.</summary>
    public bool? IsCharging { get; set; }

}