namespace AlzheimerApp.Application.Interfaces.Services;

/// <summary>Sends transactional e-mails (password reset codes).</summary>
public interface IEmailService
{
    /// <exception cref="InvalidOperationException">E-mail is not configured or the provider rejected the message.</exception>
    Task SendAsync(string toEmail, string? toName, string subject, string htmlContent, string textContent, CancellationToken cancellationToken = default);
}