using AlzheimerApp.Application.Common;
using AlzheimerApp.Application.DTOs.Locations;
using AlzheimerApp.Application.DTOs.SafeZones;
using AlzheimerApp.Application.Interfaces.Repositories;
using AlzheimerApp.Application.Interfaces.Services;
using AlzheimerApp.Domain.Entities;
using AlzheimerApp.Domain.Enums;
using System.Globalization;

namespace AlzheimerApp.Application.Services;

public class LocationService : ILocationService
{
    // FCM data "type" values of safe zone pushes (care team).
    public const string PushTypeSafeZoneExit = "SAFEZONE_EXIT";     // left the safe zone (+ "still outside" reminders)
    public const string PushTypeSafeZoneReturn = "SAFEZONE_RETURN"; // back inside after an exit

    /// <summary>While the patient stays outside, the care team is reminded this often...</summary>
    private static readonly TimeSpan StillOutsideReminderInterval = TimeSpan.FromMinutes(15);

    /// <summary>...at most this many times (first hour). After that the map/dashboard still shows "outside".</summary>
    private const int MaxStillOutsideReminders = 4;

    private readonly ILocationLogRepository _locationRepository;
    private readonly ISafeZoneRepository _safeZoneRepository;
    private readonly IPatientFollowerRepository _followerRepository;
    private readonly INotificationService _notificationService;
    private readonly IAlertHistoryRepository _alertRepository;
    private readonly IUserRepository _userRepository;

    public LocationService(
        ILocationLogRepository locationRepository,
        ISafeZoneRepository safeZoneRepository,
        IPatientFollowerRepository followerRepository,
        INotificationService notificationService,
        IAlertHistoryRepository alertRepository,
        IUserRepository userRepository)
    {
        _locationRepository = locationRepository;
        _safeZoneRepository = safeZoneRepository;
        _followerRepository = followerRepository;
        _notificationService = notificationService;
        _alertRepository = alertRepository;
        _userRepository = userRepository;
    }

    public async Task<LocationLogResponse> LogLocationAsync(Guid patientId, LocationRequest request)
    {
        // 0. Girdi doğrulama (hatalı GPS/pil verisi güvenli bölge hesabını bozmasın)
        if (request.Latitude is < -90 or > 90 || request.Longitude is < -180 or > 180)
            throw new ArgumentException("Latitude must be between -90 and 90, longitude between -180 and 180.");

        if (request.BatteryLevel is < 0 or > 100)
            throw new ArgumentException("Battery level must be between 0 and 100.");

        var now = DateTime.UtcNow;

        // 1. Where is the patient now? (Every location is checked: a few zones + Haversine is microseconds.)
        var activeSafeZones = await _safeZoneRepository.GetActiveSafeZonesByPatientIdAsync(patientId);
        var status = SafeZoneGeometry.StatusOf(request.Latitude, request.Longitude, activeSafeZones, request.AccuracyMeters);

        // 2. Notifications only when something CHANGES, never on every location:
        //    inside -> outside        : "left the safe zone" (+ notification center record)
        //    still outside            : reminder every 15 min, max 4 times
        //    outside -> inside        : "back inside"
        var lastLocation = await _locationRepository.GetLastLocationByPatientIdAsync(patientId);
        var previous = lastLocation?.ZoneStatus ?? SafeZoneStatus.NoSafeZone;

        bool alertSent = status switch
        {
            SafeZoneStatus.Outside when previous != SafeZoneStatus.Outside =>
                await NotifyExitAsync(patientId, request, activeSafeZones, now),
            SafeZoneStatus.Outside when lastLocation != null =>
                await NotifyStillOutsideIfDueAsync(patientId, request, lastLocation.RecordedAt, now),
            SafeZoneStatus.Inside when previous == SafeZoneStatus.Outside =>
                await NotifyReturnAsync(patientId, request, activeSafeZones),
            _ => false
        };

        // 3. Konumu her halükarda logla (Harita çizimi için bu şart)
        var locationLog = new LocationLog
        {
            PatientId = patientId,
            Latitude = request.Latitude,
            Longitude = request.Longitude,
            AccuracyMeters = request.AccuracyMeters,
            RecordedAt = now,
            ZoneStatus = status,
            AlertSent = alertSent,
            BatteryLevel = request.BatteryLevel,
            IsCharging = request.IsCharging
        };

        var saved = await _locationRepository.AddAsync(locationLog);
        return MapToResponse(saved, profilePhotoUrl: null, saved.ZoneStatus);
    }

    public async Task<bool> CanTrackPatientAsync(Guid userId, bool isSystemAdmin, Guid patientId)
    {
        if (isSystemAdmin || userId == patientId) return true;
        return await _followerRepository.RelationshipExistsAsync(patientId, userId);
    }

    public async Task<LocationLogResponse?> GetLatestLocationAsync(Guid patientId)
    {
        var lastLocation = await _locationRepository.GetLastLocationByPatientIdAsync(patientId);

        if (lastLocation == null) return null;

        // Checked against the CURRENT zones, so a zone added/removed since the last GPS update shows right away.
        var zones = await _safeZoneRepository.GetActiveSafeZonesByPatientIdAsync(patientId);
        var status = SafeZoneGeometry.StatusOf(lastLocation.Latitude, lastLocation.Longitude, zones, lastLocation.AccuracyMeters);

        var profilePhotoUrl = await _userRepository.GetProfilePhotoUrlAsync(patientId);
        return MapToResponse(lastLocation, profilePhotoUrl, status);
    }

    public async Task<List<LocationLogResponse>> GetLocationHistoryAsync(Guid patientId, DateTime startTime, DateTime endTime)
    {
        var history = await _locationRepository.GetLocationHistoryAsync(patientId, startTime, endTime);
        if (history.Count == 0) return new List<LocationLogResponse>();

        // One lookup for the whole history instead of one per point.
        var profilePhotoUrl = await _userRepository.GetProfilePhotoUrlAsync(patientId);

        // History shows the status AT THAT TIME.
        return history.Select(l => MapToResponse(l, profilePhotoUrl, l.ZoneStatus)).ToList();
    }

    public async Task<List<PatientLatestLocationResponse>> GetLatestLocationsForCareTeamAsync(Guid requesterId, bool isSystemAdmin, CancellationToken cancellationToken = default)
    {
        // System admins see every patient; caregivers only see patients they are linked to.
        Guid? followerFilter = isSystemAdmin ? null : requesterId;
        var patients = await _locationRepository.GetLatestLocationsForPatientsAsync(followerFilter, cancellationToken);

        // Attach every patient's active safe zones with ONE extra query, so the map needs no request per patient.
        var zones = await _safeZoneRepository.GetActiveByPatientIdsAsync(
            patients.Select(p => p.PatientId).ToList(), cancellationToken);
        var zonesByPatient = zones.ToLookup(z => z.PatientId);

        foreach (var patient in patients)
        {
            var patientZones = zonesByPatient[patient.PatientId].ToList();
            patient.SafeZones = patientZones.Select(SafeZoneResponse.FromEntity).ToList();

            if (patient.LatestLocation is { } loc)
            {
                loc.ZoneStatus = SafeZoneGeometry.StatusOf(loc.Latitude, loc.Longitude, patientZones, loc.AccuracyMeters);
            }
        }

        return patients;
    }

    // ------------------------------------------------------------------ safe zone notifications

    private async Task<bool> NotifyExitAsync(Guid patientId, LocationRequest request, List<SafeZone> zones, DateTime now)
    {
        var patientName = await PatientNameAsync(patientId);
        string zoneName = zones.Count == 1 ? zones[0].Name : "Güvenli Alan";
        string message = $"{patientName} güvenli bölgenin ({zoneName}) dışına çıktı!";

        // The exit is recorded in the notification center; its time is also the start of the reminder clock.
        await _alertRepository.AddAsync(new AlertHistory
        {
            PatientId = patientId,
            AlertType = AlertType.SafeZoneBreach,
            Message = message,
            SentAt = now
        });

        return await SendToCareTeamAsync(patientId, "⚠️ Güvenli bölge ihlali!", message, new Dictionary<string, string>
        {
            ["type"] = PushTypeSafeZoneExit,
            ["alertType"] = AlertType.SafeZoneBreach.ToString(),
            ["patientId"] = patientId.ToString(),
            ["patientName"] = patientName,
            ["zoneName"] = zoneName,
            ["isReminder"] = "false",
            ["latitude"] = Coordinate(request.Latitude),
            ["longitude"] = Coordinate(request.Longitude)
        });
    }

    /// <summary>
    /// Reminder at 15, 30, 45 and 60 minutes after the exit, whatever the GPS interval is:
    /// sent when this location is the first one past the next 15-minute mark.
    /// </summary>
    private async Task<bool> NotifyStillOutsideIfDueAsync(Guid patientId, LocationRequest request, DateTime previousRecordedAt, DateTime now)
    {
        var exit = await _alertRepository.GetLatestByTypeAsync(patientId, AlertType.SafeZoneBreach);
        if (exit == null || exit.SentAt > previousRecordedAt) return false;

        int previousMark = (int)((previousRecordedAt - exit.SentAt) / StillOutsideReminderInterval);
        int currentMark = (int)((now - exit.SentAt) / StillOutsideReminderInterval);
        if (currentMark <= previousMark || currentMark < 1 || currentMark > MaxStillOutsideReminders) return false;

        var patientName = await PatientNameAsync(patientId);
        int minutesOutside = (int)(now - exit.SentAt).TotalMinutes;
        string message = $"{patientName} {minutesOutside} dakikadır güvenli bölgenin dışında.";

        return await SendToCareTeamAsync(patientId, "⚠️ Hâlâ güvenli bölge dışında", message, new Dictionary<string, string>
        {
            ["type"] = PushTypeSafeZoneExit,
            ["alertType"] = AlertType.SafeZoneBreach.ToString(),
            ["patientId"] = patientId.ToString(),
            ["patientName"] = patientName,
            ["isReminder"] = "true",
            ["minutesOutside"] = minutesOutside.ToString(CultureInfo.InvariantCulture),
            ["latitude"] = Coordinate(request.Latitude),
            ["longitude"] = Coordinate(request.Longitude)
        });
    }

    private async Task<bool> NotifyReturnAsync(Guid patientId, LocationRequest request, List<SafeZone> zones)
    {
        var patientName = await PatientNameAsync(patientId);
        var zone = SafeZoneGeometry.ContainingZone(request.Latitude, request.Longitude, zones, request.AccuracyMeters);
        string zoneName = zone?.Name ?? "Güvenli Alan";
        string message = $"{patientName} güvenli bölgeye ({zoneName}) geri döndü.";

        return await SendToCareTeamAsync(patientId, "✅ Güvenli bölgeye döndü", message, new Dictionary<string, string>
        {
            ["type"] = PushTypeSafeZoneReturn,
            ["patientId"] = patientId.ToString(),
            ["patientName"] = patientName,
            ["zoneName"] = zoneName,
            ["latitude"] = Coordinate(request.Latitude),
            ["longitude"] = Coordinate(request.Longitude)
        });
    }

    private async Task<bool> SendToCareTeamAsync(Guid patientId, string title, string body, Dictionary<string, string> data)
    {
        var followers = await _followerRepository.GetFollowersByPatientIdAsync(patientId);
        var tokens = followers
            .Where(f => f.Follower != null && !string.IsNullOrEmpty(f.Follower.FcmToken))
            .Select(f => f.Follower!.FcmToken!)
            .ToList();

        return tokens.Count > 0 && await _notificationService.SendMulticastAsync(tokens, title, body, data);
    }

    private async Task<string> PatientNameAsync(Guid patientId) =>
        (await _userRepository.GetByIdAsync(patientId))?.FullName ?? "Hasta";

    private static string Coordinate(double value) => value.ToString(CultureInfo.InvariantCulture);

    private static LocationLogResponse MapToResponse(LocationLog log, string? profilePhotoUrl, SafeZoneStatus zoneStatus) => new()
    {
        PatientId = log.PatientId,
        ProfilePhotoUrl = profilePhotoUrl,
        Latitude = log.Latitude,
        Longitude = log.Longitude,
        AccuracyMeters = log.AccuracyMeters,
        RecordedAt = log.RecordedAt,
        ZoneStatus = zoneStatus,
        BatteryLevel = log.BatteryLevel,
        IsCharging = log.IsCharging
    };
}