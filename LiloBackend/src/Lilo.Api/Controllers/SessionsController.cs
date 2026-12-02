using Lilo.Api;
using Lilo.Domain;
using Lilo.Infrastructure;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace Lilo.Api.Controllers;

[ApiController, Authorize, Route("api/sessions")]
public class SessionsController(LiloDbContext db) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> List([FromQuery] int take = 30)
    {
        take = Math.Clamp(take, 1, 100);
        var rows = await db.StudySessions.Where(x => x.UserId == User.UserId())
            .OrderByDescending(x => x.StartedAtUtc).Take(take).ToListAsync();
        return Ok(rows.Select(ToDto));
    }

    [HttpPost("start")]
    public async Task<IActionResult> Start(StartSessionRequest request)
    {
        var mode = (request.Mode ?? "focus").ToLowerInvariant();
        if (mode is not ("focus" or "pomodoro" or "stopwatch" or "break"))
            return BadRequest(new { message = "Mode must be focus, pomodoro, stopwatch or break." });
        var hasRunning = await db.StudySessions.AnyAsync(x => x.UserId == User.UserId() && (x.Status == "running" || x.Status == "paused"));
        if (hasRunning) return Conflict(new { message = "You already have an active session. Stop it before starting another." });
        var session = new StudySession { UserId = User.UserId(), Mode = mode, Note = request.Note };
        db.StudySessions.Add(session);
        await db.SaveChangesAsync();
        return Ok(ToDto(session));
    }

    [HttpPost("{id:guid}/pause")]
    public async Task<IActionResult> Pause(Guid id)
    {
        var s = await Owned(id);
        if (s is null) return NotFound();
        if (s.Status != "running") return Conflict(new { message = "Only a running session can be paused." });
        s.Status = "paused"; s.PausedAtUtc = DateTime.UtcNow;
        await db.SaveChangesAsync();
        return Ok(ToDto(s));
    }

    [HttpPost("{id:guid}/resume")]
    public async Task<IActionResult> Resume(Guid id)
    {
        var s = await Owned(id);
        if (s is null) return NotFound();
        if (s.Status != "paused" || s.PausedAtUtc is null) return Conflict(new { message = "Only a paused session can be resumed." });
        s.PausedSeconds += (int)(DateTime.UtcNow - s.PausedAtUtc.Value).TotalSeconds;
        s.PausedAtUtc = null; s.Status = "running";
        await db.SaveChangesAsync();
        return Ok(ToDto(s));
    }

    [HttpPost("{id:guid}/stop")]
    public async Task<IActionResult> Stop(Guid id)
    {
        var s = await Owned(id);
        if (s is null) return NotFound();
        if (s.Status is "completed" or "cancelled") return Conflict(new { message = "Session is already finished." });
        var now = DateTime.UtcNow;
        if (s.Status == "paused" && s.PausedAtUtc is not null)
            s.PausedSeconds += (int)(now - s.PausedAtUtc.Value).TotalSeconds;
        s.EndedAtUtc = now;
        s.DurationSeconds = Math.Max(0, (int)(now - s.StartedAtUtc).TotalSeconds - s.PausedSeconds);
        s.Status = "completed";
        if (s.Mode != "break")
        {
            var activeParticipants = await db.ChallengeParticipants
                .Where(x => x.UserId == s.UserId && db.Challenges.Any(c =>
                    c.Id == x.ChallengeId && c.StartsAtUtc <= now && c.EndsAtUtc > now))
                .ToListAsync();
            var studiedMinutes = s.DurationSeconds / 60;
            foreach (var participant in activeParticipants)
                participant.ProgressMinutes += studiedMinutes;
        }
        await db.SaveChangesAsync();
        return Ok(ToDto(s));
    }

    private Task<StudySession?> Owned(Guid id) =>
        db.StudySessions.FirstOrDefaultAsync(x => x.Id == id && x.UserId == User.UserId());

    private static SessionDto ToDto(StudySession s) =>
        new(s.Id, s.Mode, s.Status, s.StartedAtUtc, s.EndedAtUtc, s.DurationSeconds, s.Note, s.PausedAtUtc, s.PausedSeconds);
}
