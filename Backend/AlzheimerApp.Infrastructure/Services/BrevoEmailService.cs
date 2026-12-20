using AlzheimerApp.Application.Interfaces.Services;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging;
using System.Net.Http.Json;

namespace AlzheimerApp.Infrastructure.Services;

/// <summary>
/// Sends e-mail through Brevo's HTTPS API (free: 300 e-mails/day). HTTPS is used on purpose:
/// Render's free plan blocks the SMTP ports (25, 465, 587), so Gmail SMTP etc. would time out there.
/// </summary>
/// <remarks>
/// Environment variables (Render): <c>BrevoSettings__ApiKey</c>, <c>BrevoSettings__SenderEmail</c>
/// (a sender verified in Brevo), optional <c>BrevoSettings__SenderName</c>.
/// </remarks>
public class BrevoEmailService : IEmailService
{
    private const string SendUrl = "https://api.brevo.com/v3/smtp/email";

    // One shared client for the app's lifetime (registered as a singleton); connections are recycled for DNS changes.
    private static readonly HttpClient Http = new(new SocketsHttpHandler { PooledConnectionLifetime = TimeSpan.FromMinutes(5) })
    {
        Timeout = TimeSpan.FromSeconds(15)
    };

    private readonly string? _apiKey;
    private readonly string? _senderEmail;
    private readonly string _senderName;
    private readonly ILogger<BrevoEmailService> _logger;

    public BrevoEmailService(IConfiguration configuration, ILogger<BrevoEmailService> logger)
    {
        _apiKey = configuration["BrevoSettings:ApiKey"];
        _senderEmail = configuration["BrevoSettings:SenderEmail"];
        _senderName = configuration["BrevoSettings:SenderName"] ?? "AlzTracker";
        _logger = logger;
    }

    public async Task SendAsync(string toEmail, string? toName, string subject, string htmlContent, string textContent, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(_apiKey) || string.IsNullOrWhiteSpace(_senderEmail))
        {
            _logger.LogError("E-mail is not configured: set BrevoSettings__ApiKey and BrevoSettings__SenderEmail.");
            throw new InvalidOperationException("E-mail sending is not configured.");
        }

        using var message = new HttpRequestMessage(HttpMethod.Post, SendUrl)
        {
            Content = JsonContent.Create(new
            {
                sender = new { name = _senderName, email = _senderEmail },
                to = new[] { new { email = toEmail, name = string.IsNullOrWhiteSpace(toName) ? toEmail : toName } },
                subject,
                htmlContent,
                textContent
            })
        };
        message.Headers.Add("api-key", _apiKey);
        message.Headers.Add("accept", "application/json");

        using var response = await Http.SendAsync(message, cancellationToken);
        if (!response.IsSuccessStatusCode)
        {
            var body = await response.Content.ReadAsStringAsync(cancellationToken);
            _logger.LogError("Brevo rejected the e-mail to {Email}: {Status} {Body}", toEmail, (int)response.StatusCode, body);
            throw new InvalidOperationException("The e-mail could not be sent.");
        }
    }
}