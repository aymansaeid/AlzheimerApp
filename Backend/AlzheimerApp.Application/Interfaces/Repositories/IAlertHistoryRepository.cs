using AlzheimerApp.Domain.Entities;
using AlzheimerApp.Domain.Enums;

namespace AlzheimerApp.Application.Interfaces.Repositories;

public interface IAlertHistoryRepository
{
    Task AddAsync(AlertHistory alert);
    Task<AlertHistory?> GetByIdAsync(Guid id);

    /// <summary>The patient's alerts, newest first. With <paramref name="visibleToUserId"/>, alerts that user deleted are left out.</summary>
    Task<List<AlertHistory>> GetPatientAlertsAsync(Guid patientId, Guid? visibleToUserId = null);
    Task UpdateAsync(AlertHistory alert);

    /// <summary>The patient's most recent alert of one type, or null.</summary>
    Task<AlertHistory?> GetLatestByTypeAsync(Guid patientId, AlertType alertType);

    /// <summary>Ids of this patient's alerts that <paramref name="userId"/> has read.</summary>
    Task<HashSet<Guid>> GetReadAlertIdsAsync(Guid patientId, Guid userId);

    /// <summary>How many of this patient's alerts <paramref name="userId"/> has NOT read.</summary>
    Task<int> CountUnreadAsync(Guid patientId, Guid userId);

    /// <summary>Marks one alert read for one user (idempotent).</summary>
    Task MarkAsReadAsync(Guid alertId, Guid userId);

    /// <summary>Deletes (hides) one alert for one user only; it also counts as read. Idempotent.</summary>
    Task DeleteForUserAsync(Guid alertId, Guid userId);

    /// <summary>Deletes (hides) all of the patient's current alerts for one user only. Returns how many were newly deleted.</summary>
    Task<int> DeleteAllForUserAsync(Guid patientId, Guid userId);

    /// <summary>Marks every alert of the patient read for one user (idempotent). Returns how many were newly marked.</summary>
    Task<int> MarkAllAsReadAsync(Guid patientId, Guid userId);
}