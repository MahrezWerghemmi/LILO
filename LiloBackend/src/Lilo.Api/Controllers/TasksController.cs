using Lilo.Api;
using Lilo.Domain;
using Lilo.Infrastructure;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace Lilo.Api.Controllers;

[ApiController, Authorize, Route("api/tasks")]
public class TasksController(LiloDbContext db) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> List([FromQuery] bool? completed = null)
    {
        var q = db.StudyTasks.Where(x => x.UserId == User.UserId());
        if (completed.HasValue) q = q.Where(x => x.IsCompleted == completed.Value);
        var rows = await q.OrderBy(x => x.DueDate).ThenByDescending(x => x.CreatedAtUtc).ToListAsync();
        return Ok(rows.Select(ToDto));
    }

    [HttpPost]
    public async Task<IActionResult> Create(CreateTaskRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Title)) return BadRequest(new { message = "Title is required." });
        var task = new StudyTask { UserId = User.UserId(), Title = request.Title.Trim(), Description = request.Description,
            DueDate = request.DueDate, Priority = NormalizePriority(request.Priority) };
        db.StudyTasks.Add(task); await db.SaveChangesAsync();
        return Created($"/api/tasks/{task.Id}", ToDto(task));
    }

    [HttpPut("{id:guid}")]
    public async Task<IActionResult> Update(Guid id, UpdateTaskRequest request)
    {
        var task = await db.StudyTasks.FirstOrDefaultAsync(x => x.Id == id && x.UserId == User.UserId());
        if (task is null) return NotFound();
        if (string.IsNullOrWhiteSpace(request.Title)) return BadRequest(new { message = "Title is required." });
        task.Title = request.Title.Trim(); task.Description = request.Description; task.DueDate = request.DueDate;
        task.Priority = NormalizePriority(request.Priority); task.IsCompleted = request.IsCompleted;
        await db.SaveChangesAsync(); return Ok(ToDto(task));
    }

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id)
    {
        var task = await db.StudyTasks.FirstOrDefaultAsync(x => x.Id == id && x.UserId == User.UserId());
        if (task is null) return NotFound();
        db.StudyTasks.Remove(task); await db.SaveChangesAsync(); return NoContent();
    }

    private static string NormalizePriority(string p) => p?.ToLowerInvariant() is "low" or "high" ? p.ToLowerInvariant() : "medium";
    private static TaskDto ToDto(StudyTask t) => new(t.Id, t.Title, t.Description, t.DueDate, t.Priority, t.IsCompleted, t.CreatedAtUtc);
}
