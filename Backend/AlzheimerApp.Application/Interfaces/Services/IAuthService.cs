using AlzheimerApp.Application.DTOs.Auth;
using AlzheimerApp.Domain.Entities;

namespace AlzheimerApp.Application.Interfaces.Services;

public interface IAuthService
{
    Task<User> RegisterAsync(RegisterDto dto);
    Task<User> LoginAsync(LoginDto dto);
    Task<User> GetFreshUserByIdAsync(Guid userId);


    /// <summary>E-mails a 6-digit reset code if the address belongs to an account (silently does nothing otherwise).</summary>
    /// <exception cref="ArgumentException">No e-mail given.</exception>
    /// <exception cref="InvalidOperationException">The e-mail could not be sent.</exception>
    Task RequestPasswordResetAsync(ForgotPasswordRequest request);

    /// <summary>Checks the code without using it up (counts as an attempt if wrong).</summary>
    /// <exception cref="ArgumentException">Wrong / expired code.</exception>
    Task VerifyResetCodeAsync(VerifyResetCodeRequest request);

    /// <summary>Sets the new password if the code is right; the code can then not be used again.</summary>
    /// <exception cref="ArgumentException">Wrong / expired code, or the new password is too short.</exception>
    Task ResetPasswordAsync(ResetPasswordRequest request);
}