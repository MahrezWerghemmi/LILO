using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using Lilo.Domain;
using Microsoft.IdentityModel.Tokens;

namespace Lilo.Api;

public static class ApiHelpers
{
    public static Guid UserId(this ClaimsPrincipal principal)
        => Guid.Parse(principal.FindFirstValue(ClaimTypes.NameIdentifier)!);

    public static UserDto ToDto(this AppUser u)
        => new(u.Id, u.DisplayName, u.Email, u.AvatarUrl, u.PreferredLanguage);

    public static string CreateToken(AppUser user, IConfiguration config, out DateTime expires)
    {
        expires = DateTime.UtcNow.AddDays(7);
        var keyText = config["Jwt:Key"] ?? "DEV_ONLY_CHANGE_THIS_KEY_TO_AT_LEAST_32_CHARS";
        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(keyText));
        var creds = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);
        var claims = new[]
        {
            new Claim(ClaimTypes.NameIdentifier, user.Id.ToString()),
            new Claim(ClaimTypes.Name, user.DisplayName),
            new Claim(ClaimTypes.Email, user.Email)
        };
        var token = new JwtSecurityToken(
            issuer: config["Jwt:Issuer"] ?? "Lilo.Api",
            audience: config["Jwt:Audience"] ?? "Lilo.Mobile",
            claims: claims, expires: expires, signingCredentials: creds);
        return new JwtSecurityTokenHandler().WriteToken(token);
    }
}
