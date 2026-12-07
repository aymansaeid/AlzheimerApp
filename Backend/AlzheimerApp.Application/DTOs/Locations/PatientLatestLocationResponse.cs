namespace AlzheimerApp.Application.DTOs.Locations;

using AlzheimerApp.Domain.Enums;
using AlzheimerApp.Application.DTOs.SafeZones;

/// <summary>
/// One entry of <c>GET /api/Location/patients/latest</c>: a patient and their most recent known position.
/// </summary>
public class PatientLatestLocationResponse
{
    public Guid PatientId { get; set; }
    public string FullName { get; set; } = string.Empty;

    /// <summary>The patient's profile photo URL, or null.</summary>
    public string? ProfilePhotoUrl { get; set; }

    /// <summary>The patient's phone number (for the "Ara" / call button), or null if not set.</summary>
    public string? Phone { get; set; }

    /// <summary>The most recent location record, or <c>null</c> if the patient has never sent a location.</summary>
    public LatestLocationResponse? LatestLocation { get; set; }

    /// <summary>The patient's ACTIVE safe zones (circles to draw on the map). Empty list if none.</summary>
    public List<SafeZoneResponse> SafeZones { get; set; } = new();
}

/// <summary>
/// A single location record, as used by <see cref="PatientLatestLocationResponse"/>.
/// </summary>
public class LatestLocationResponse
{
    public double Latitude { get; set; }
    public double Longitude { get; set; }

    /// <summary>When the location was recorded (UTC, ISO 8601).</summary>
    public DateTime Timestamp { get; set; }

    /// <summary>GPS accuracy of this location in meters (radius of the uncertainty circle).</summary>
    public double AccuracyMeters { get; set; }

    /// <summary>
    /// 0 = the patient has no active safe zone, 1 = inside a safe zone, 2 = outside every safe zone.
    /// Checked against the CURRENT safe zones, so adding/removing a zone is reflected right away.
    /// </summary>
    public SafeZoneStatus ZoneStatus { get; set; }

    /// <summary>Phone battery level (0–100) at that moment, or null if the app did not send it.</summary>
    public int? BatteryLevel { get; set; }

    /// <summary>Whether the phone was charging at that moment, or null if unknown.</summary>
    public bool? IsCharging { get; set; }
}