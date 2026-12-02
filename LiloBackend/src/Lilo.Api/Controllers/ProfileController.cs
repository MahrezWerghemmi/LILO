using Lilo.Api;
using Lilo.Infrastructure;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace Lilo.Api.Controllers;

[ApiController, Authorize, Route("api/profile")]
public class ProfileController(LiloDbContext db) : ControllerBase
{
    [HttpGet("me")]
    public async Task<IActionResult> Me()
    {
        var user = await db.Users.FindAsync(User.UserId());
        return user is null ? NotFound() : Ok(user.ToDto());
    }

    [HttpPut("me")]
    public async Task<IActionResult> Update(UpdateProfileRequest request)
    {
        var user = await db.Users.FirstOrDefaultAsync(x => x.Id == User.UserId());
        if (user is null) return NotFound();
        if (string.IsNullOrWhiteSpace(request.DisplayName)) return BadRequest(new { message = "Display name is required." });
        user.DisplayName = request.DisplayName.Trim();
        user.AvatarUrl = request.AvatarUrl;
        user.PreferredLanguage = request.PreferredLanguage is "fr" or "en" or "ar" ? request.PreferredLanguage : "en";
        await db.SaveChangesAsync();
        return Ok(user.ToDto());
    }
}
