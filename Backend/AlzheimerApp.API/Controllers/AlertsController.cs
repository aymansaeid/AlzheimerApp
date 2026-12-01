using AlzheimerApp.API.Extensions;
using AlzheimerApp.Application.DTOs.Alerts;
using AlzheimerApp.Application.Interfaces.Services;
using AlzheimerApp.Domain.Enums;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace AlzheimerApp.API.Controllers;

/// <summary>
/// Alerts / notification center of a patient (safe zone exits, missed medicines, SOS).
/// </summary>
/// <remarks>
/// **alertType:** `0` = SafeZoneBreach, `1` = AnomalyDetected (not used yet), `2` = MedicineMissed, `3` = Emergency (SOS).
///
/// **Read state is per user:** when one caregiver reads an alert, it stays unread for the others.
/// `isRead` and `unreadAlertCount` always describe the logged-in user.
/// </remarks>
[Authorize]
[ApiController]
[Route("api/[controller]")]
public class AlertsController : ControllerBase
{
    private readonly IAlertService _alertService;
    private readonly ICareTeamAccessService _access;
    private readonly ILogger<AlertsController> _logger;

    public AlertsController(IAlertService alertService, ICareTeamAccessService access, ILogger<AlertsController> logger)
    {
        _alertService = alertService;
        _access = access;
        _logger = logger;
    }

    /// <summary>
    /// Retrieves the entire alert history for a specific patient.
    /// </summary>
    /// <remarks>
    /// The Flutter app should call this to populate the "Notification Center" screen.
    /// Alerts are returned newest first. `isRead` is the CALLER's read state.
    /// </remarks>
    /// <param name="patientId">The unique Guid of the Patient.</param>
    /// <response code="200">Returns a list of all past alerts.</response>
    /// <response code="403">If the caller may not see this patient.</response>
    [HttpGet("patient/{patientId}")]
    [ProducesResponseType(typeof(List<AlertResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> GetPatientAlerts(Guid patientId)
    {
        if (!(await _access.GetPermissionsAsync(User, patientId)).CanView) return this.NoPermission();

        return Ok(await _alertService.GetPatientAlertsAsync(patientId, User.GetUserId()));
    }

    /// <summary>
    /// Marks a specific alert as read FOR THE LOGGED-IN USER ONLY.
    /// </summary>
    /// <remarks>
    /// Call this when the user taps an unread notification. Other care team members still see it as unread.
    /// Calling it twice is harmless.
    /// </remarks>
    /// <param name="id">The unique Guid of the specific Alert.</param>
    /// <response code="204">Marked as read. No content is returned.</response>
    /// <response code="403">If the caller may not see this patient.</response>
    /// <response code="404">If the alert does not exist.</response>
    [HttpPut("{id}/read")]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> MarkAsRead(Guid id)
    {
        var patientId = await _access.GetAlertPatientIdAsync(id);
        if (patientId == null) return NotFound(new { Error = "Alert not found." });
        if (!(await _access.GetPermissionsAsync(User, patientId.Value)).CanView) return this.NoPermission();

        try
        {
            await _alertService.MarkAlertAsReadAsync(id, User.GetUserId());
            return NoContent();
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { Error = ex.Message });
        }
    }

    /// <summary>
    /// Marks ALL of a patient's alerts as read for the logged-in user ("Tümünü okundu yap").
    /// </summary>
    /// <param name="patientId">The unique Guid of the Patient.</param>
    /// <response code="200">`{ "marked": 3 }` = how many alerts were newly marked read.</response>
    /// <response code="403">If the caller may not see this patient.</response>
    [HttpPut("patient/{patientId}/read-all")]
    [ProducesResponseType(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> MarkAllAsRead(Guid patientId)
    {
        if (!(await _access.GetPermissionsAsync(User, patientId)).CanView) return this.NoPermission();

        int marked = await _alertService.MarkAllAsReadAsync(patientId, User.GetUserId());
        return Ok(new { Marked = marked });
    }


    /// <summary>
    /// Deletes one alert from the logged-in user's notification list (swipe to delete).
    /// </summary>
    /// <remarks>
    /// Only for the caller: other care team members still see it. A deleted alert also counts as read,
    /// so it no longer counts in `unreadAlertCount`. Calling it twice is harmless.
    /// </remarks>
    /// <param name="id">The unique Guid of the Alert.</param>
    /// <response code="204">Deleted from the caller's list.</response>
    /// <response code="403">If the caller may not see this patient.</response>
    /// <response code="404">If the alert does not exist.</response>
    [HttpDelete("{id}")]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DeleteAlert(Guid id)
    {
        var patientId = await _access.GetAlertPatientIdAsync(id);
        if (patientId == null) return NotFound(new { Error = "Alert not found." });
        if (!(await _access.GetPermissionsAsync(User, patientId.Value)).CanView) return this.NoPermission();

        try
        {
            await _alertService.DeleteAlertAsync(id, User.GetUserId());
            return NoContent();
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { Error = ex.Message });
        }
    }

    /// <summary>
    /// Clears ALL of a patient's alerts from the logged-in user's notification list ("Tümünü sil").
    /// </summary>
    /// <remarks>
    /// Only for the caller: other care team members still see them. Alerts that arrive later appear normally.
    /// </remarks>
    /// <param name="patientId">The unique Guid of the Patient.</param>
    /// <response code="200">`{ "deleted": 5 }` = how many alerts were removed from the caller's list.</response>
    /// <response code="403">If the caller may not see this patient.</response>
    [HttpDelete("patient/{patientId}")]
    [ProducesResponseType(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> DeleteAllAlerts(Guid patientId)
    {
        if (!(await _access.GetPermissionsAsync(User, patientId)).CanView) return this.NoPermission();

        int deleted = await _alertService.DeleteAllAlertsAsync(patientId, User.GetUserId());
        return Ok(new { Deleted = deleted });
    }


    /// <summary>
    /// SOS: the logged-in patient asks for help (the "Acil Durum" button).
    /// </summary>
    /// <remarks>
    /// **Security:** Patient role only. The patient is taken from the JWT token.
    ///
    /// Records an Emergency alert (`alertType: 3`) and sends a push with `type = EMERGENCY_SOS` to the whole care team,
    /// including the location (the one sent in the body, otherwise the last logged one).
    /// A second press within 60 seconds returns the same alert and does NOT send another push.
    ///
    ///     POST /api/Alerts/emergency
    ///     { "latitude": 41.0082, "longitude": 28.9784, "message": null }
    ///
    /// All fields are optional; an empty body `{}` is fine.
    /// </remarks>
    /// <response code="200">The emergency alert.</response>
    /// <response code="403">If the caller is not a patient.</response>
    [Authorize(Roles = nameof(UserRole.Patient))]
    [HttpPost("emergency")]
    [ProducesResponseType(typeof(AlertResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> SendEmergency([FromBody] EmergencyRequest? request)
    {
        try
        {
            return Ok(await _alertService.SendEmergencyAsync(User.GetUserId(), request ?? new EmergencyRequest()));
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "SOS failed for patient {PatientId}.", User.GetUserId());
            return StatusCode(StatusCodes.Status500InternalServerError,
                new { Error = "The emergency alert could not be sent. Please call your caregiver." });
        }
    }
}