using AlzheimerApp.Application.Common;
using AlzheimerApp.Application.DTOs.Auth;
using AlzheimerApp.Application.Interfaces.Repositories;
using AlzheimerApp.Application.Interfaces.Services;
using AlzheimerApp.Domain.Entities;
using BCrypt.Net;
using AlzheimerApp.Domain.Enums;
using System.Net;
using System.Security.Cryptography;

namespace AlzheimerApp.Application.Services;

public class AuthService : IAuthService
{
    private readonly IUserRepository _userRepository;
    private readonly IEmailService _emailService;

    // Forgot password rules
    private static readonly TimeSpan ResetCodeLifetime = TimeSpan.FromMinutes(15);
    private static readonly TimeSpan ResetCodeResendCooldown = TimeSpan.FromSeconds(60);
    private const int MaxResetCodeAttempts = 5;
    private const int MinPasswordLength = 6;
    private const string InvalidResetCode = "The code is invalid or has expired.";

    public AuthService(IUserRepository userRepository, IEmailService emailService)
    {
        _userRepository = userRepository;
        _emailService = emailService;
    }

    public async Task<User> RegisterAsync(RegisterDto dto)
    {

        // 0. Public sign-up may only create Patient or Follower accounts. System admins are created manually.
        if (dto.Role != UserRole.Patient && dto.Role != UserRole.Follower)
        {
            throw new Exception("Only Patient (0) or Follower (1) accounts can be registered.");
        }

        // 1. Check if user already exists
        var existingUser = await _userRepository.GetByEmailAsync(dto.Email);
        if (existingUser != null)
        {
            throw new Exception("A user with this email already exists.");
        }

        // 2. Optional profile photo URL (must be https if provided)
        var profilePhotoUrl = PhotoUrlValidator.Normalize(dto.ProfilePhotoUrl);

        // 3. Hash the password securely
        string passwordHash = BCrypt.Net.BCrypt.HashPassword(dto.Password);

        // 4. Create the Domain Entity
        var user = new User
        {
            Email = dto.Email,
            PasswordHash = passwordHash,
            FullName = dto.FullName,
            Phone = dto.Phone,
            Role = dto.Role,
            ProfilePhotoUrl = profilePhotoUrl,
            IsActive = true
        };

        // 5. Save to database
        return await _userRepository.AddAsync(user);
    }

    public async Task<User> LoginAsync(LoginDto dto)
    {
        // 1. Find the user
        var user = await _userRepository.GetByEmailAsync(dto.Email);
        if (user == null)
        {
            throw new Exception("Invalid email or password.");
        }

        // 2. Verify the password
        bool isPasswordValid = BCrypt.Net.BCrypt.Verify(dto.Password, user.PasswordHash);
        if (!isPasswordValid)
        {
            throw new Exception("Invalid email or password.");
        }

        return user;
    }

    public async Task<User> GetFreshUserByIdAsync(Guid userId)
    {
        // Kullanıcıyı veritabanından güncel rolüyle birlikte çek
        var user = await _userRepository.GetByIdAsync(userId);
        if (user == null) throw new Exception("User not found.");

        return user;
    }

    // ------------------------------------------------------------------ forgot password

    public async Task RequestPasswordResetAsync(ForgotPasswordRequest request)
    {
        var email = request.Email?.Trim() ?? string.Empty;
        if (email.Length == 0) throw new ArgumentException("Email is required.");

        // Unknown e-mail: do nothing, but the caller answers the same way (nobody can probe which e-mails exist).
        var user = await _userRepository.GetByEmailAsync(email);
        if (user == null || !user.IsActive) return;

        // Double taps / spam: at most one e-mail per minute. The previous code stays valid.
        var now = DateTime.UtcNow;
        if (user.PasswordResetCodeExpiresAt is DateTime expiresAt && expiresAt - ResetCodeLifetime > now - ResetCodeResendCooldown)
            return;

        var code = RandomNumberGenerator.GetInt32(0, 1_000_000).ToString("D6");
        user.PasswordResetCodeHash = BCrypt.Net.BCrypt.HashPassword(code);
        user.PasswordResetCodeExpiresAt = now + ResetCodeLifetime;
        user.PasswordResetAttempts = 0;
        await _userRepository.UpdateAsync(user);

        var name = WebUtility.HtmlEncode(user.FullName);
        var html = $@"<div style=""font-family:Arial,sans-serif;max-width:480px"">
  <p>Merhaba {name},</p>
  <p>AlzheimerApp şifrenizi sıfırlamak için kodunuz:</p>
  <p style=""font-size:32px;font-weight:bold;letter-spacing:8px"">{code}</p>
  <p>Kod {(int)ResetCodeLifetime.TotalMinutes} dakika geçerlidir.</p>
  <p style=""color:#777"">Bu isteği siz yapmadıysanız bu e-postayı dikkate almayın; şifreniz değişmez.</p>
</div>";
        var text = $"Merhaba {user.FullName},\n\nAlzheimerApp şifre sıfırlama kodunuz: {code}\n" +
                   $"Kod {(int)ResetCodeLifetime.TotalMinutes} dakika geçerlidir.\n\n" +
                   "Bu isteği siz yapmadıysanız bu e-postayı dikkate almayın.";

        await _emailService.SendAsync(user.Email, user.FullName, $"AlzheimerApp şifre sıfırlama kodu: {code}", html, text);
    }

    public async Task VerifyResetCodeAsync(VerifyResetCodeRequest request)
    {
        await CheckResetCodeAsync(request.Email, request.Code);
    }

    public async Task ResetPasswordAsync(ResetPasswordRequest request)
    {
        if (string.IsNullOrEmpty(request.NewPassword) || request.NewPassword.Length < MinPasswordLength)
            throw new ArgumentException($"The new password must be at least {MinPasswordLength} characters.");

        var user = await CheckResetCodeAsync(request.Email, request.Code);

        user.PasswordHash = BCrypt.Net.BCrypt.HashPassword(request.NewPassword);
        ClearResetCode(user); // one code = one reset
        await _userRepository.UpdateAsync(user);
    }

    /// <summary>Returns the user if the code is right; otherwise counts the attempt and throws.</summary>
    private async Task<User> CheckResetCodeAsync(string? email, string? code)
    {
        var user = await _userRepository.GetByEmailAsync(email?.Trim() ?? string.Empty);
        if (user?.PasswordResetCodeHash == null || user.PasswordResetCodeExpiresAt == null)
            throw new ArgumentException(InvalidResetCode);

        if (user.PasswordResetCodeExpiresAt < DateTime.UtcNow || user.PasswordResetAttempts >= MaxResetCodeAttempts)
        {
            ClearResetCode(user);
            await _userRepository.UpdateAsync(user);
            throw new ArgumentException(InvalidResetCode + " Please request a new code.");
        }

        if (!BCrypt.Net.BCrypt.Verify((code ?? string.Empty).Trim(), user.PasswordResetCodeHash))
        {
            // 5 wrong tries burn the code, so a 6-digit code cannot be guessed.
            user.PasswordResetAttempts++;
            if (user.PasswordResetAttempts >= MaxResetCodeAttempts) ClearResetCode(user);
            await _userRepository.UpdateAsync(user);
            throw new ArgumentException(InvalidResetCode);
        }

        return user;
    }

    private static void ClearResetCode(User user)
    {
        user.PasswordResetCodeHash = null;
        user.PasswordResetCodeExpiresAt = null;
        user.PasswordResetAttempts = 0;
    }
}