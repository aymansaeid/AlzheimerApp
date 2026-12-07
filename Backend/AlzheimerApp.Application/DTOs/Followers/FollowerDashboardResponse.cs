using AlzheimerApp.Application.DTOs.Alerts;
using AlzheimerApp.Application.DTOs.MedicineLogs;
using AlzheimerApp.Domain.Enums;

namespace AlzheimerApp.Application.DTOs.Followers;

public class FollowerDashboardResponse
{
    // Patient Identity
    public Guid PatientId { get; set; }
    public string PatientName { get; set; } = string.Empty;

    public string? ProfilePhotoUrl { get; set; }


    // Real-time Status
    public double? LastLatitude { get; set; }
    public double? LastLongitude { get; set; }
    /// <summary>
    /// 0 = no active safe zone ("Güvenli bölge tanımlı değil"), 1 = inside, 2 = outside.
    /// Null only when the patient has safe zones but has never sent a location.
    /// </summary>
    public SafeZoneStatus? ZoneStatus { get; set; }
    public DateTime? LastSeenAt { get; set; }
    public int? BatteryLevel { get; set; }
    public bool? IsCharging { get; set; }

    // Alert Summary
    public int UnreadAlertCount { get; set; }
    public AlertResponse? LatestAlert { get; set; }

    // Medicine Summary for Today
    public int MedsTakenToday { get; set; }
    public int TotalMedsToday { get; set; }
    public List<MedicineLogResponse> UpcomingMeds { get; set; } = new();
    public bool CurrentUserIsAdmin { get; set; }
    public PatientPermissions Permissions { get; set; } = PatientPermissions.None;
}