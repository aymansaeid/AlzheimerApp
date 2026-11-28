using AlzheimerApp.Application.DTOs.Alerts;

namespace AlzheimerApp.Application.Interfaces.Services;

public interface IAlertService
{
    /// <summary>The patient's alerts, newest first, with <c>IsRead</c> for <paramref name="userId"/>.</summary>
    Task<List<AlertResponse>> GetPatientAlertsAsync(Guid patientId, Guid userId);

    /// <summary>Marks one alert read for <paramref name="userId"/> only.</summary>
    /// <exception cref="KeyNotFoundException">No alert with this id.</exception>
    Task MarkAlertAsReadAsync(Guid alertId, Guid userId);

    /// <summary>Marks all of the patient's alerts read for <paramref name="userId"/> only. Returns how many changed.</summary>
    Task<int> MarkAllAsReadAsync(Guid patientId, Guid userId);

    /// <summary>
    /// The patient pressed "Acil Durum": records an Emergency alert and push-notifies the care team
    /// (<c>type = EMERGENCY_SOS</c>). Presses within <c>EmergencyCooldown</c> of the last one return that alert
    /// without a second push.
    /// </summary>
    Task<AlertResponse> SendEmergencyAsync(Guid patientId, EmergencyRequest request);
}