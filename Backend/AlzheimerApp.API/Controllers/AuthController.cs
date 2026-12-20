using AlzheimerApp.Application.DTOs.Auth;
using AlzheimerApp.Application.Interfaces.Services;
using AlzheimerApp.Domain.Entities;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.IdentityModel.Tokens;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;

namespace AlzheimerApp.API.Controllers;

[ApiController]
[Route("api/[controller]")]
public class AuthController : ControllerBase
{
    private readonly IAuthService _authService;
    private readonly IConfiguration _configuration;

    public AuthController(IAuthService authService, IConfiguration configuration)
    {
        _authService = authService;
        _configuration = configuration;
    }
    /// <summary>
    /// Registers a new user (Patient or Follower) into the system.
    /// </summary>
    /// <remarks>
    /// **Role Mapping:**
    /// * 0 = Patient
    /// * 1 = Follower
    /// * 2 = Admin
    /// 
    /// Sample request:
    /// 
    ///     POST /api/auth/register
    ///     {
    ///        "email": "ekrem@example.com",
    ///        "password": "StrongPassword123!",
    ///        "fullName": "Ekrem (Son)",
    ///        "role": 1
    ///     }
    /// </remarks>
    /// <response code="200">Returns the new user's ID and details.</response>
    /// <response code="400">If the email is already taken or validation fails.</response>
    [HttpPost("register")]
    [ProducesResponseType(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> Register([FromBody] RegisterDto dto)
    {
        try
        {
            var user = await _authService.RegisterAsync(dto);
            return Ok(new { Message = "User registered successfully", UserId = user.Id });
        }
        catch (Exception ex)
        {
            return BadRequest(new { Error = ex.Message });
        }
    }

    /// <summary>
    /// Logs in an existing user and returns a JWT token.
    /// </summary>
    /// <remarks>
    /// Sample request:
    /// 
    ///     POST /api/auth/login
    ///     {
    ///        "email": "ekrem@example.com",
    ///        "password": "StrongPassword123!"
    ///     }
    /// </remarks>
    /// <response code="200">Returns the JWT token and user details (including `profilePhotoUrl`, which may be null).</response>
    /// <response code="401">If the email or password is incorrect.</response>
    [HttpPost("login")]
    [ProducesResponseType(typeof(AuthResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> Login([FromBody] LoginDto dto)
    {
        try
        {
            var user = await _authService.LoginAsync(dto);
            var token = GenerateJwtToken(user);

            return Ok(new AuthResponse
            {
                Token = token,
                User = UserDto.FromEntity(user)
            });
        }
        catch (Exception ex)
        {
            return Unauthorized(new { Error = ex.Message });
        }
    }

    /// <summary>
    /// Generates a fresh JWT Token with updated database claims (like new roles).
    /// </summary>
    /// <remarks>
    /// Also returns the latest user profile, including a freshly uploaded `profilePhotoUrl`.
    /// </remarks>
    [Authorize]
    [HttpPost("refresh-my-token")]
    [ProducesResponseType(typeof(AuthResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> RefreshMyToken()
    {
        try
        {
            // 1. Mevcut token içinden kullanıcının ID'sini bul.
            // JwtBearer, "sub" claim'ini varsayılan olarak ClaimTypes.NameIdentifier'a eşler;
            // ham "sub" yalnızca MapInboundClaims kapatılırsa görünür. İkisini de destekliyoruz.
            var userIdClaim = User.FindFirstValue(ClaimTypes.NameIdentifier)
                              ?? User.FindFirstValue(JwtRegisteredClaimNames.Sub);
            if (string.IsNullOrEmpty(userIdClaim) || !Guid.TryParse(userIdClaim, out var userId))
                return Unauthorized(new { Error = "Invalid token claims." });

            // 2. AuthService üzerinden veritabanındaki EN GÜNCEL kullanıcı verisini çek
            var freshUser = await _authService.GetFreshUserByIdAsync(userId);

            // 3. Controller içindeki kendi metodunu kullanarak yepyeni bir token üret
            var newToken = GenerateJwtToken(freshUser);

            // 4. Yeni token'ı ve güncel bilgileri frontend'e gönder
            return Ok(new AuthResponse
            {
                Token = newToken,
                User = UserDto.FromEntity(freshUser)
            });
        }
        catch (Exception ex)
        {
            return BadRequest(new { Error = ex.Message });
        }
    }

    private string GenerateJwtToken(User user)
    {
        var jwtSettings = _configuration.GetSection("JwtSettings");
        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtSettings["Secret"]!));
        var creds = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);

        var claims = new[]
        {
            new Claim(JwtRegisteredClaimNames.Sub, user.Id.ToString()),
            new Claim(JwtRegisteredClaimNames.Email, user.Email),
            new Claim(ClaimTypes.Role, user.Role.ToString()),
            new Claim("FullName", user.FullName)
        };

        var token = new JwtSecurityToken(
            issuer: jwtSettings["Issuer"],
            audience: jwtSettings["Audience"],
            claims: claims,
            expires: DateTime.UtcNow.AddDays(7), // Token lasts for 7 days
            signingCredentials: creds
        );

        return new JwtSecurityTokenHandler().WriteToken(token);
    }

    /// <summary>
    /// Forgot password, step 1: e-mails a 6-digit code.
    /// </summary>
    /// <remarks>
    /// Always answers 200 with the same message, also for e-mails that have no account (so nobody can probe which
    /// e-mails are registered). The code is valid for 15 minutes. Asking again within 60 seconds sends no new e-mail
    /// (the previous code stays valid).
    ///
    ///     POST /api/Auth/forgot-password
    ///     { "email": "ayse@gmail.com" }
    /// </remarks>
    /// <response code="200">`{ "message": "..." }`</response>
    /// <response code="400">If no e-mail was given.</response>
    /// <response code="503">If the e-mail could not be sent (try again later).</response>
    [HttpPost("forgot-password")]
    [ProducesResponseType(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status503ServiceUnavailable)]
    public async Task<IActionResult> ForgotPassword([FromBody] ForgotPasswordRequest request)
    {
        try
        {
            await _authService.RequestPasswordResetAsync(request);
            return Ok(new { Message = "If this e-mail is registered, a reset code has been sent." });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { Error = ex.Message });
        }
        catch (Exception)
        {
            return StatusCode(StatusCodes.Status503ServiceUnavailable,
                new { Error = "The e-mail could not be sent. Please try again later." });
        }
    }

    /// <summary>
    /// Forgot password, optional step 2: checks the code before showing the new-password screen.
    /// </summary>
    /// <remarks>
    /// Does not use the code up. A wrong code counts as an attempt: after 5 wrong attempts the code is cancelled
    /// and a new one must be requested.
    ///
    ///     POST /api/Auth/verify-reset-code
    ///     { "email": "ayse@gmail.com", "code": "482913" }
    /// </remarks>
    /// <response code="200">`{ "valid": true }`</response>
    /// <response code="400">Wrong or expired code.</response>
    [HttpPost("verify-reset-code")]
    [ProducesResponseType(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> VerifyResetCode([FromBody] VerifyResetCodeRequest request)
    {
        try
        {
            await _authService.VerifyResetCodeAsync(request);
            return Ok(new { Valid = true });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { Error = ex.Message });
        }
    }

    /// <summary>
    /// Forgot password, step 3: sets the new password with the code.
    /// </summary>
    /// <remarks>
    /// The code works once. After success, log in with the new password.
    ///
    ///     POST /api/Auth/reset-password
    ///     { "email": "ayse@gmail.com", "code": "482913", "newPassword": "yeniSifre123" }
    /// </remarks>
    /// <response code="200">`{ "message": "..." }`</response>
    /// <response code="400">Wrong or expired code, or the new password is shorter than 6 characters.</response>
    [HttpPost("reset-password")]
    [ProducesResponseType(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> ResetPassword([FromBody] ResetPasswordRequest request)
    {
        try
        {
            await _authService.ResetPasswordAsync(request);
            return Ok(new { Message = "Your password has been changed. You can log in now." });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { Error = ex.Message });
        }
    }
}