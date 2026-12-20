namespace AlzheimerApp.Application.DTOs.Auth;

/// <summary>Body of <c>POST /api/Auth/forgot-password</c>.</summary>
public class ForgotPasswordRequest
{
    public string Email { get; set; } = string.Empty;
}

/// <summary>Body of <c>POST /api/Auth/verify-reset-code</c> (optional "is this code right?" step before the new-password screen).</summary>
public class VerifyResetCodeRequest
{
    public string Email { get; set; } = string.Empty;

    /// <summary>The 6-digit code from the e-mail.</summary>
    public string Code { get; set; } = string.Empty;
}

/// <summary>Body of <c>POST /api/Auth/reset-password</c>.</summary>
public class ResetPasswordRequest
{
    public string Email { get; set; } = string.Empty;

    /// <summary>The 6-digit code from the e-mail.</summary>
    public string Code { get; set; } = string.Empty;

    /// <summary>At least 6 characters.</summary>
    public string NewPassword { get; set; } = string.Empty;
}