namespace AlzheimerApp.Application.Interfaces.Services;

public interface INotificationService
{
    Task<bool> SendMulticastAlertAsync(List<string> fcmTokens, string title, string body, string alertType);

    /// <summary>
    /// Sends a push notification with a custom data payload (read by the Flutter app, e.g. <c>type</c>, <c>patientId</c>).
    /// Returns true if at least one device received it.
    /// </summary>
    Task<bool> SendMulticastAsync(List<string> fcmTokens, string title, string body, IReadOnlyDictionary<string, string> data);


    /// <summary>
    /// Silent, data-only push: nothing is shown to the user, the app just receives <paramref name="data"/>
    /// (e.g. <c>type = NETWORK_UPDATED</c>) and refreshes its screens. Returns true if at least one device received it.
    /// </summary>
    Task<bool> SendSilentAsync(List<string> fcmTokens, IReadOnlyDictionary<string, string> data);
}