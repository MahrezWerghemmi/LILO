using Lilo.Api;
using Lilo.Infrastructure;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace Lilo.Api.Controllers;

[ApiController, Authorize, Route("api/statistics")]
public class StatisticsController(LiloDbContext db) : ControllerBase
{
    [HttpGet("overview")]
    public async Task<IActionResult> Overview()
    {
        var uid = User.UserId();
        var completed = db.StudySessions.Where(x => x.UserId == uid && x.Status == "completed" && x.Mode != "break");
        var totalSeconds = await completed.SumAsync(x => (long?)x.DurationSeconds) ?? 0;
        var totalSessions = await completed.CountAsync();
        var longestSessionSeconds = await completed.Select(x => (int?)x.DurationSeconds).MaxAsync() ?? 0;
        var today = DateTime.UtcNow.Date;
        var todaySeconds = await completed.Where(x => x.EndedAtUtc >= today).SumAsync(x => (long?)x.DurationSeconds) ?? 0;
        var last7 = await completed.Where(x => x.EndedAtUtc >= today.AddDays(-6))
            .GroupBy(x => x.EndedAtUtc!.Value.Date)
            .Select(g => new { date = g.Key, minutes = g.Sum(x => x.DurationSeconds) / 60 })
            .ToListAsync();
        var byDay = Enumerable.Range(0, 7).Select(i =>
        {
            var date = today.AddDays(-6 + i);
            return new { date = date.ToString("yyyy-MM-dd"), minutes = last7.FirstOrDefault(x => x.date == date)?.minutes ?? 0 };
        });
        var streak = await CalculateStreak(uid);
        return Ok(new {
            totalStudyMinutes = totalSeconds / 60,
            totalSessions,
            longestSessionSeconds,
            todayStudyMinutes = todaySeconds / 60,
            currentStreakDays = streak,
            weeklyMinutes = byDay
        });
    }

    private async Task<int> CalculateStreak(Guid uid)
    {
        var dates = await db.StudySessions.Where(x => x.UserId == uid && x.Status == "completed" && x.Mode != "break" && x.EndedAtUtc != null)
            .Select(x => x.EndedAtUtc!.Value.Date).Distinct().ToListAsync();
        var set = dates.ToHashSet();
        var day = DateTime.UtcNow.Date;
        if (!set.Contains(day)) day = day.AddDays(-1);
        var count = 0;
        while (set.Contains(day)) { count++; day = day.AddDays(-1); }
        return count;
    }
}
