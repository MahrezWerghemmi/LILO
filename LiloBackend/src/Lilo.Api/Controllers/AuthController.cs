using Lilo.Api;
using Lilo.Domain;
using Lilo.Infrastructure;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.EntityFrameworkCore;

namespace Lilo.Api.Controllers;

[ApiController, EnableRateLimiting("auth"), Route("api/auth")]
public class AuthController(LiloDbContext db, IConfiguration config) : ControllerBase
{
    private readonly PasswordHasher<AppUser> _hasher = new();

    [HttpPost("register")]
    public async Task<ActionResult<AuthResponse>> Register(RegisterRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.DisplayName) || request.DisplayName.Length > 80)
            return BadRequest(new { message = "Display name is required (max 80 characters)." });
        if (!new System.ComponentModel.DataAnnotations.EmailAddressAttribute().IsValid(request.Email))
            return BadRequest(new { message = "A valid email is required." });
        if (request.Password.Length < 8)
            return BadRequest(new { message = "Password must contain at least 8 characters." });

        var email = request.Email.Trim().ToLowerInvariant();
        if (await db.Users.AnyAsync(x => x.Email == email))
            return Conflict(new { message = "An account with this email already exists." });

        var user = new AppUser { DisplayName = request.DisplayName.Trim(), Email = email };
        user.PasswordHash = _hasher.HashPassword(user, request.Password);
        db.Users.Add(user);
        await db.SaveChangesAsync();
        var token = ApiHelpers.CreateToken(user, config, out var expires);
        return Ok(new AuthResponse(token, expires, user.ToDto()));
    }

    [HttpPost("login")]
    public async Task<ActionResult<AuthResponse>> Login(LoginRequest request)
    {
        var email = request.Email.Trim().ToLowerInvariant();
        var user = await db.Users.SingleOrDefaultAsync(x => x.Email == email);
        if (user is null || _hasher.VerifyHashedPassword(user, user.PasswordHash, request.Password) == PasswordVerificationResult.Failed)
            return Unauthorized(new { message = "Email or password is incorrect." });

        var token = ApiHelpers.CreateToken(user, config, out var expires);
        return Ok(new AuthResponse(token, expires, user.ToDto()));
    }
}
