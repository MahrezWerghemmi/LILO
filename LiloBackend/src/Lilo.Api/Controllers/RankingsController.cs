using Lilo.Api;
using Lilo.Infrastructure;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace Lilo.Api.Controllers;

[ApiController, Authorize, Route("api/rankings")]
public class RankingsController(LiloDbContext db) : ControllerBase
{
    [HttpGet("global")]
    public Task<IActionResult> Global(
        [FromQuery] string period = "all-time",
        [FromQuery] int skip = 0,
        [FromQuery] int take = 50) => GetRanking(period, friendsOnly: false, skip, take);

    [HttpGet("weekly")]
    public Task<IActionResult> Weekly([FromQuery] int skip = 0, [FromQuery] int take = 50) =>
        GetRanking("weekly", friendsOnly: false, skip, take);

    [HttpGet("monthly")]
    public Task<IActionResult> Monthly([FromQuery] int skip = 0, [FromQuery] int take = 50) =>
        GetRanking("monthly", friendsOnly: false, skip, take);

    [HttpGet("friends")]
    public Task<IActionResult> Friends(
        [FromQuery] string period = "weekly",
        [FromQuery] int skip = 0,
        [FromQuery] int take = 50) => GetRanking(period, friendsOnly: true, skip, take);

    [HttpGet("me")]
    public async Task<IActionResult> Me([FromQuery] string period = "weekly")
    {
        var result = await GetScores(period, friendsOnly: false);
        if (result.Error is not null) return BadRequest(new { message = result.Error });
        var uid = User.UserId();
        var index = result.Scores.FindIndex(x => x.UserId == uid);
        if (index < 0) return Ok(new { rank = (int?)null, userId = uid, focusSeconds = 0, level = 1 });
        var score = result.Scores[index];
        var user = await db.Users.Where(x => x.Id == uid)
            .Select(x => new { x.Id, x.DisplayName, x.AvatarUrl }).SingleAsync();
        return Ok(new {
            rank = index + 1,
            userId = user.Id,
            displayName = user.DisplayName,
            avatarUrl = user.AvatarUrl,
            focusSeconds = score.FocusSeconds,
            studyHours = score.FocusSeconds / 3600d,
            level = score.FocusSeconds / (5 * 3600) + 1
        });
    }

    private async Task<IActionResult> GetRanking(string period, bool friendsOnly, int skip, int take)
    {
        var result = await GetScores(period, friendsOnly);
        if (result.Error is not null) return BadRequest(new { message = result.Error });
        skip = Math.Max(0, skip);
        take = Math.Clamp(take, 1, 100);
        var page = result.Scores.Skip(skip).Take(take).ToList();
        var ids = page.Select(x => x.UserId).ToList();
        var users = await db.Users.Where(x => ids.Contains(x.Id))
            .ToDictionaryAsync(x => x.Id, x => new { x.DisplayName, x.AvatarUrl });
        var entries = page.Select((score, index) => new {
            rank = skip + index + 1,
            userId = score.UserId,
            displayName = users.GetValueOrDefault(score.UserId)?.DisplayName ?? "Student",
            avatarUrl = users.GetValueOrDefault(score.UserId)?.AvatarUrl,
            focusSeconds = score.FocusSeconds,
            studyHours = score.FocusSeconds / 3600d,
            level = score.FocusSeconds / (5 * 3600) + 1,
            isMe = score.UserId == User.UserId()
        });
        return Ok(new { period, metric = "verified-focus-time", skip, take, total = result.Scores.Count, entries });
    }

    private async Task<(List<Score> Scores, string? Error)> GetScores(string period, bool friendsOnly)
    {
        var now = DateTime.UtcNow;
        DateTime? since = period.ToLowerInvariant() switch
        {
            "daily" => now.Date,
            "weekly" => now.Date.AddDays(-6),
            "monthly" => now.Date.AddDays(-29),
            "all-time" => null,
            _ => DateTime.MinValue
        };
        if (since == DateTime.MinValue) return ([], "Period must be daily, weekly, monthly or all-time.");

        var uid = User.UserId();
        IQueryable<Guid>? allowedIds = null;
        if (friendsOnly)
        {
            var friendIds = await db.Friendships
                .Where(x => x.Status == "accepted" && (x.RequesterId == uid || x.AddresseeId == uid))
                .Select(x => x.RequesterId == uid ? x.AddresseeId : x.RequesterId)
                .ToListAsync();
            friendIds.Add(uid);
            var ids = friendIds.Distinct().ToArray();
            allowedIds = db.Users.Where(x => ids.Contains(x.Id)).Select(x => x.Id);
        }

        var sessions = db.StudySessions.Where(x => x.Status == "completed" && x.Mode != "break" && x.DurationSeconds > 0);
        if (since.HasValue) sessions = sessions.Where(x => x.EndedAtUtc >= since.Value);
        if (allowedIds is not null) sessions = sessions.Where(x => allowedIds.Contains(x.UserId));
        var rows = await sessions.GroupBy(x => x.UserId)
            .Select(group => new { UserId = group.Key, FocusSeconds = group.Sum(x => (long)x.DurationSeconds) })
            .OrderByDescending(x => x.FocusSeconds)
            .ThenBy(x => x.UserId)
            .ToListAsync();
        var scores = rows.Select(x => new Score(x.UserId, x.FocusSeconds)).ToList();
        return (scores, null);
    }

    private sealed record Score(Guid UserId, long FocusSeconds);
}
