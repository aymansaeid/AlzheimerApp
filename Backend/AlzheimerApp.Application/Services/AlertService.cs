using AlzheimerApp.Application.DTOs.Alerts;
using AlzheimerApp.Application.Interfaces.Repositories;
using AlzheimerApp.Application.Interfaces.Services;
using AlzheimerApp.Domain.Entities;
using AlzheimerApp.Domain.Enums;
using System.Globalization;

namespace AlzheimerApp.Application.Services;

public class AlertService : IAlertService
{
    /// <summary>FCM data "type" of the SOS push (care team).</summary>
    public const string PushTypeEmergency = "EMERGENCY_SOS";

    /// <summary>Repeated SOS presses within this window do not send another push (double taps, panic presses).</summary>
    private static readonly TimeSpan EmergencyCooldown = TimeSpan.FromSeconds(60);

    private readonly IAlertHistoryRepository _alertRepository;
    private readonly IPatientFollowerRepository _followerRepository;
    private readonly IUserRepository _userRepository;
    private readonly ILocationLogRepository _locationRepository;
    private readonly INotificationService _notificationService;

    public AlertService(
        IAlertHistoryRepository alertRepository,
        IPatientFollowerRepository followerRepository,
        IUserRepository userRepository,
        ILocationLogRepository locationRepository,
        INotificationService notificationService)
    {
        _alertRepository = alertRepository;
        _followerRepository = followerRepository;
        _userRepository = userRepository;
        _locationRepository = locationRepository;
        _notificationService = notificationService;
    }

    public async Task<List<AlertResponse>> GetPatientAlertsAsync(Guid patientId, Guid userId)
    {
        var alerts = await _alertRepository.GetPatientAlertsAsync(patientId, visibleToUserId: userId);
        var readIds = await _alertRepository.GetReadAlertIdsAsync(patientId, userId);

        return alerts.Select(a => MapToResponse(a, readIds.Contains(a.Id))).ToList();
    }

    public async Task MarkAlertAsReadAsync(Guid alertId, Guid userId)
    {
        var alert = await _alertRepository.GetByIdAsync(alertId);
        if (alert == null) throw new KeyNotFoundException("Alert not found.");

        await _alertRepository.MarkAsReadAsync(alertId, userId);
    }

    public Task<int> MarkAllAsReadAsync(Guid patientId, Guid userId) =>
        _alertRepository.MarkAllAsReadAsync(patientId, userId);


    public async Task DeleteAlertAsync(Guid alertId, Guid userId)
    {
        var alert = await _alertRepository.GetByIdAsync(alertId);
        if (alert == null) throw new KeyNotFoundException("Alert not found.");

        await _alertRepository.DeleteForUserAsync(alertId, userId);
    }

    public Task<int> DeleteAllAlertsAsync(Guid patientId, Guid userId) =>
        _alertRepository.DeleteAllForUserAsync(patientId, userId);

    public async Task<AlertResponse> SendEmergencyAsync(Guid patientId, EmergencyRequest request)
    {
        var now = DateTime.UtcNow;

        // 1. Double tap / repeated presses: return the alert just sent, no second push.
        var previous = await _alertRepository.GetLatestByTypeAsync(patientId, AlertType.Emergency);
        if (previous != null && now - previous.SentAt < EmergencyCooldown)
            return MapToResponse(previous, isRead: true);

        // 2. Where is the patient? The phone's position if sent, otherwise the last logged one.
        double? latitude = request.Latitude;
        double? longitude = request.Longitude;
        if (latitude == null || longitude == null)
        {
            var last = await _locationRepository.GetLatestLocationAsync(patientId);
            latitude = last?.Latitude;
            longitude = last?.Longitude;
        }

        var patientName = (await _userRepository.GetByIdAsync(patientId))?.FullName ?? "Hasta";
        var note = string.IsNullOrWhiteSpace(request.Message) ? null : request.Message.Trim();
        var message = note == null
            ? $"{patientName} acil yardım istiyor!"
            : $"{patientName} acil yardım istiyor: {note}";

        // 3. Record it (notification center) and mark it read for the patient who sent it.
        var alert = new AlertHistory
        {
            PatientId = patientId,
            AlertType = AlertType.Emergency,
            Message = message,
            SentAt = now
        };
        await _alertRepository.AddAsync(alert);
        await _alertRepository.MarkAsReadAsync(alert.Id, patientId);

        // 4. Push to every care team member.
        var followers = await _followerRepository.GetFollowersByPatientIdAsync(patientId);
        var tokens = followers
            .Where(f => !string.IsNullOrWhiteSpace(f.Follower?.FcmToken))
            .Select(f => f.Follower!.FcmToken!)
            .ToList();

        if (tokens.Count > 0)
        {
            var data = new Dictionary<string, string>
            {
                ["type"] = PushTypeEmergency,
                ["alertType"] = AlertType.Emergency.ToString(),
                ["alertId"] = alert.Id.ToString(),
                ["patientId"] = patientId.ToString(),
                ["patientName"] = patientName,
                ["message"] = message
            };
            if (latitude != null && longitude != null)
            {
                data["latitude"] = latitude.Value.ToString(CultureInfo.InvariantCulture);
                data["longitude"] = longitude.Value.ToString(CultureInfo.InvariantCulture);
            }

            await _notificationService.SendMulticastAsync(tokens, "🆘 ACİL DURUM", message, data);
        }

        return MapToResponse(alert, isRead: true);
    }

    private static AlertResponse MapToResponse(AlertHistory a, bool isRead) => new()
    {
        Id = a.Id,
        PatientId = a.PatientId,
        AlertType = a.AlertType,
        Message = a.Message,
        IsRead = isRead,
        SentAt = a.SentAt
    };
}