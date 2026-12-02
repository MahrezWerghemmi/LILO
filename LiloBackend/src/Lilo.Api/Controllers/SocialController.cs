using Lilo.Api;
using Lilo.Domain;
using Lilo.Infrastructure;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace Lilo.Api.Controllers;

[ApiController, Authorize, Route("api")]
public class SocialController(LiloDbContext db) : ControllerBase
{
    [HttpGet("friends")]
    public async Task<IActionResult> Friends()
    {
        var uid = User.UserId();
        var links = await db.Friendships.Where(x => (x.RequesterId == uid || x.AddresseeId == uid) && x.Status == "accepted").ToListAsync();
        var ids = links.Select(x => x.RequesterId == uid ? x.AddresseeId : x.RequesterId).ToList();
        var users = await db.Users.Where(x => ids.Contains(x.Id)).Select(x => new { x.Id, x.DisplayName, x.AvatarUrl }).ToListAsync();
        return Ok(users);
    }

    [HttpPost("friends/{userId:guid}/request")]
    public async Task<IActionResult> AddFriend(Guid userId)
    {
        var uid = User.UserId();
        if (uid == userId) return BadRequest(new { message = "You cannot add yourself." });
        if (!await db.Users.AnyAsync(x => x.Id == userId)) return NotFound();
        var exists = await db.Friendships.AnyAsync(x =>
            (x.RequesterId == uid && x.AddresseeId == userId) || (x.RequesterId == userId && x.AddresseeId == uid));
        if (exists) return Conflict(new { message = "Friend request already exists." });
        var f = new Friendship { RequesterId = uid, AddresseeId = userId };
        db.Friendships.Add(f); await db.SaveChangesAsync(); return Ok(new { f.Id, f.Status });
    }

    [HttpPost("friends/requests/{id:guid}/accept")]
    public async Task<IActionResult> AcceptFriend(Guid id)
    {
        var f = await db.Friendships.FirstOrDefaultAsync(x => x.Id == id && x.AddresseeId == User.UserId());
        if (f is null) return NotFound();
        f.Status = "accepted"; await db.SaveChangesAsync(); return Ok(new { f.Id, f.Status });
    }

    [HttpGet("challenges")]
    public async Task<IActionResult> Challenges()
    {
        var uid = User.UserId();
        var rows = await db.Challenges.Include(x => x.Participants).OrderByDescending(x => x.StartsAtUtc).ToListAsync();
        return Ok(rows.Select(x => new {
            x.Id, x.Title, x.Description, x.TargetMinutes, x.StartsAtUtc, x.EndsAtUtc,
            participantCount = x.Participants.Count,
            isJoined = x.Participants.Any(p => p.UserId == uid),
            myProgressMinutes = x.Participants.FirstOrDefault(p => p.UserId == uid)?.ProgressMinutes ?? 0
        }));
    }

    [HttpGet("challenges/{id:guid}")]
    public async Task<IActionResult> Challenge(Guid id)
    {
        var uid = User.UserId();
        var challenge = await db.Challenges.Include(x => x.Participants)
            .FirstOrDefaultAsync(x => x.Id == id);
        if (challenge is null) return NotFound();
        var participantIds = challenge.Participants.Select(x => x.UserId).ToList();
        var names = await db.Users.Where(x => participantIds.Contains(x.Id))
            .ToDictionaryAsync(x => x.Id, x => x.DisplayName);
        var participants = challenge.Participants
            .OrderByDescending(x => x.ProgressMinutes)
            .ThenBy(x => x.JoinedAtUtc)
            .Select((x, index) => new {
                rank = index + 1,
                userId = x.UserId,
                displayName = names.GetValueOrDefault(x.UserId, "Student"),
                x.ProgressMinutes,
                x.JoinedAtUtc,
                isMe = x.UserId == uid
            });
        return Ok(new {
            challenge.Id, challenge.Title, challenge.Description,
            challenge.TargetMinutes, challenge.StartsAtUtc, challenge.EndsAtUtc,
            isJoined = challenge.Participants.Any(x => x.UserId == uid),
            isCreator = challenge.CreatorId == uid,
            participantCount = challenge.Participants.Count,
            myProgressMinutes = challenge.Participants.FirstOrDefault(x => x.UserId == uid)?.ProgressMinutes ?? 0,
            participants
        });
    }

    [HttpGet("users/me/challenges")]
    public async Task<IActionResult> MyChallenges()
    {
        var uid = User.UserId();
        var rows = await db.Challenges.Include(x => x.Participants)
            .Where(x => x.Participants.Any(p => p.UserId == uid))
            .OrderByDescending(x => x.EndsAtUtc > DateTime.UtcNow)
            .ThenByDescending(x => x.StartsAtUtc)
            .ToListAsync();
        return Ok(rows.Select(x => new {
            x.Id, x.Title, x.Description, x.TargetMinutes, x.StartsAtUtc, x.EndsAtUtc,
            participantCount = x.Participants.Count, isJoined = true,
            myProgressMinutes = x.Participants.First(p => p.UserId == uid).ProgressMinutes
        }));
    }

    [HttpPost("challenges")]
    public async Task<IActionResult> CreateChallenge(CreateChallengeRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Title) || request.TargetMinutes <= 0 || request.EndsAtUtc <= DateTime.UtcNow)
            return BadRequest(new { message = "Provide a title, positive target and future end date." });
        var c = new StudyChallenge { CreatorId = User.UserId(), Title = request.Title.Trim(), Description = request.Description ?? "",
            TargetMinutes = request.TargetMinutes, EndsAtUtc = request.EndsAtUtc.ToUniversalTime() };
        c.Participants.Add(new ChallengeParticipant { UserId = User.UserId() });
        db.Challenges.Add(c); await db.SaveChangesAsync(); return Ok(new { c.Id, c.Title, c.TargetMinutes, c.EndsAtUtc });
    }

    [HttpPost("challenges/{id:guid}/join")]
    public async Task<IActionResult> JoinChallenge(Guid id)
    {
        var c = await db.Challenges.Include(x => x.Participants).FirstOrDefaultAsync(x => x.Id == id);
        if (c is null) return NotFound();
        if (c.EndsAtUtc <= DateTime.UtcNow) return Conflict(new { message = "This challenge has ended." });
        if (c.Participants.Any(x => x.UserId == User.UserId())) return Conflict(new { message = "Already joined." });
        db.ChallengeParticipants.Add(new ChallengeParticipant { ChallengeId = c.Id, UserId = User.UserId() });
        await db.SaveChangesAsync(); return Ok(new { message = "Joined challenge." });
    }

    [HttpPost("challenges/{id:guid}/leave")]
    public async Task<IActionResult> LeaveChallenge(Guid id)
    {
        var uid = User.UserId();
        var participant = await db.ChallengeParticipants
            .FirstOrDefaultAsync(x => x.ChallengeId == id && x.UserId == uid);
        if (participant is null) return NotFound(new { message = "You are not a participant." });
        var challenge = await db.Challenges.FirstOrDefaultAsync(x => x.Id == id);
        if (challenge is null) return NotFound();
        if (challenge.CreatorId == uid) return Conflict(new { message = "The challenge creator cannot leave their challenge." });
        if (challenge.EndsAtUtc <= DateTime.UtcNow) return Conflict(new { message = "This challenge has ended." });
        db.ChallengeParticipants.Remove(participant);
        await db.SaveChangesAsync();
        return NoContent();
    }

    [HttpDelete("challenges/{id:guid}")]
    public async Task<IActionResult> DeleteChallenge(Guid id)
    {
        var uid = User.UserId();
        var challenge = await db.Challenges.FirstOrDefaultAsync(x => x.Id == id && x.CreatorId == uid);
        if (challenge is null) return NotFound();
        db.Challenges.Remove(challenge);
        await db.SaveChangesAsync();
        return NoContent();
    }

    [HttpGet("challenges/{id:guid}/participants")]
    public async Task<IActionResult> ChallengeParticipants(Guid id)
    {
        var participants = await GetChallengeRanking(id);
        return participants is null ? NotFound() : Ok(participants);
    }

    [HttpGet("challenges/{id:guid}/leaderboard")]
    public async Task<IActionResult> ChallengeLeaderboard(Guid id)
    {
        var participants = await GetChallengeRanking(id);
        return participants is null ? NotFound() : Ok(new { challengeId = id, participants });
    }

    private async Task<List<ChallengeRankingDto>?> GetChallengeRanking(Guid id)
    {
        if (!await db.Challenges.AnyAsync(x => x.Id == id)) return null;
        var rows = await db.ChallengeParticipants.Where(x => x.ChallengeId == id)
            .OrderByDescending(x => x.ProgressMinutes)
            .ThenBy(x => x.JoinedAtUtc)
            .ToListAsync();
        var ids = rows.Select(x => x.UserId).ToList();
        var names = await db.Users.Where(x => ids.Contains(x.Id))
            .ToDictionaryAsync(x => x.Id, x => x.DisplayName);
        var uid = User.UserId();
        return rows.Select((x, index) => new ChallengeRankingDto(
            index + 1, x.UserId, names.GetValueOrDefault(x.UserId, "Student"),
            x.ProgressMinutes, x.JoinedAtUtc, x.UserId == uid)).ToList();
    }

    [HttpGet("leaderboard/weekly")]
    public async Task<IActionResult> Leaderboard()
    {
        var since = DateTime.UtcNow.Date.AddDays(-6);
        var result = await db.StudySessions.Where(x => x.Status == "completed" && x.Mode != "break" && x.EndedAtUtc >= since)
            .GroupBy(x => x.UserId)
            .Select(g => new { userId = g.Key, minutes = g.Sum(x => x.DurationSeconds) / 60 })
            .OrderByDescending(x => x.minutes).Take(50).ToListAsync();
        var ids = result.Select(x => x.userId).ToList();
        var names = await db.Users.Where(x => ids.Contains(x.Id)).ToDictionaryAsync(x => x.Id, x => x.DisplayName);
        return Ok(result.Select((x, i) => new { rank = i + 1, x.userId, displayName = names.GetValueOrDefault(x.userId, "Student"), x.minutes }));
    }

    [HttpGet("rooms")]
    public async Task<IActionResult> Rooms()
    {
        var uid = User.UserId();
        var rows = await db.Rooms.Include(x => x.Members).Where(x => !x.IsPrivate || x.OwnerId == uid || x.Members.Any(m => m.UserId == uid)).ToListAsync();
        return Ok(rows.Select(x => new {
            x.Id, x.Name, x.Description, x.IsPrivate,
            x.OwnerId,
            isOwner = x.OwnerId == uid,
            joinCode = x.OwnerId == uid ? x.JoinCode : null,
            memberCount = x.Members.Count,
            isMember = x.Members.Any(m => m.UserId == uid)
        }));
    }

    [HttpGet("rooms/{id:guid}")]
    public async Task<IActionResult> Room(Guid id)
    {
        var uid = User.UserId();
        var room = await db.Rooms.Include(x => x.Members).FirstOrDefaultAsync(x => x.Id == id);
        if (room is null || (room.IsPrivate && room.OwnerId != uid && !room.Members.Any(x => x.UserId == uid))) return NotFound();
        var memberIds = room.Members.Select(x => x.UserId).ToList();
        var users = await db.Users.Where(x => memberIds.Contains(x.Id))
            .ToDictionaryAsync(x => x.Id, x => new { x.DisplayName, x.AvatarUrl });
        var participants = room.Members.OrderBy(x => x.JoinedAtUtc).Select(x => new {
            userId = x.UserId,
            displayName = users.GetValueOrDefault(x.UserId)?.DisplayName ?? "Student",
            avatarUrl = users.GetValueOrDefault(x.UserId)?.AvatarUrl,
            x.JoinedAtUtc,
            isOwner = x.UserId == room.OwnerId,
            isMe = x.UserId == uid
        });
        return Ok(new {
            room.Id, room.Name, room.Description, room.IsPrivate,
            room.OwnerId, room.CreatedAtUtc,
            memberCount = room.Members.Count,
            isMember = room.Members.Any(x => x.UserId == uid),
            isOwner = room.OwnerId == uid,
            joinCode = room.OwnerId == uid ? room.JoinCode : null,
            participants
        });
    }

    [HttpGet("rooms/{id:guid}/participants")]
    public async Task<IActionResult> RoomParticipants(Guid id)
    {
        var uid = User.UserId();
        var room = await db.Rooms.Include(x => x.Members).FirstOrDefaultAsync(x => x.Id == id);
        if (room is null || (room.IsPrivate && room.OwnerId != uid && !room.Members.Any(x => x.UserId == uid))) return NotFound();
        var memberIds = room.Members.Select(x => x.UserId).ToList();
        var users = await db.Users.Where(x => memberIds.Contains(x.Id))
            .ToDictionaryAsync(x => x.Id, x => new { x.DisplayName, x.AvatarUrl });
        return Ok(room.Members.OrderBy(x => x.JoinedAtUtc).Select(x => new {
            userId = x.UserId,
            displayName = users.GetValueOrDefault(x.UserId)?.DisplayName ?? "Student",
            avatarUrl = users.GetValueOrDefault(x.UserId)?.AvatarUrl,
            x.JoinedAtUtc,
            isOwner = x.UserId == room.OwnerId,
            isMe = x.UserId == uid
        }));
    }

    [HttpPost("rooms")]
    public async Task<IActionResult> CreateRoom(CreateRoomRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Name)) return BadRequest(new { message = "Room name is required." });
        var room = new StudyRoom { Name = request.Name.Trim(), Description = request.Description ?? "", IsPrivate = request.IsPrivate,
            OwnerId = User.UserId(), JoinCode = Guid.NewGuid().ToString("N")[..8].ToUpperInvariant() };
        room.Members.Add(new RoomMember { UserId = User.UserId() });
        db.Rooms.Add(room); await db.SaveChangesAsync();
        return Ok(new { room.Id, room.Name, room.Description, room.IsPrivate, room.JoinCode });
    }

    [HttpPost("rooms/join")]
    public async Task<IActionResult> JoinRoom([FromQuery] string code)
    {
        var room = await db.Rooms.Include(x => x.Members).FirstOrDefaultAsync(x => x.JoinCode == code.ToUpper());
        if (room is null) return NotFound();
        if (!room.Members.Any(x => x.UserId == User.UserId()))
            db.RoomMembers.Add(new RoomMember { RoomId = room.Id, UserId = User.UserId() });
        await db.SaveChangesAsync(); return Ok(new { room.Id, room.Name, message = "Joined room." });
    }

    [HttpPost("rooms/{id:guid}/join")]
    public async Task<IActionResult> JoinRoom(Guid id)
    {
        var uid = User.UserId();
        var room = await db.Rooms.Include(x => x.Members).FirstOrDefaultAsync(x => x.Id == id);
        if (room is null) return NotFound();
        if (room.IsPrivate) return Conflict(new { message = "Use the room invite code to join a private room." });
        if (!room.Members.Any(x => x.UserId == uid))
        {
            db.RoomMembers.Add(new RoomMember { RoomId = room.Id, UserId = uid });
            await db.SaveChangesAsync();
        }
        return Ok(new { room.Id, room.Name, message = "Joined room." });
    }

    [HttpPost("rooms/{id:guid}/leave")]
    public async Task<IActionResult> LeaveRoom(Guid id)
    {
        var uid = User.UserId();
        var room = await db.Rooms.Include(x => x.Members).FirstOrDefaultAsync(x => x.Id == id);
        if (room is null) return NotFound();
        if (room.OwnerId == uid) return Conflict(new { message = "The room owner cannot leave. Delete the room to close it." });
        var member = room.Members.FirstOrDefault(x => x.UserId == uid);
        if (member is null) return NotFound(new { message = "You are not a room member." });
        db.RoomMembers.Remove(member);
        await db.SaveChangesAsync();
        return NoContent();
    }

    [HttpDelete("rooms/{id:guid}")]
    public async Task<IActionResult> DeleteRoom(Guid id)
    {
        var uid = User.UserId();
        var room = await db.Rooms.FirstOrDefaultAsync(x => x.Id == id && x.OwnerId == uid);
        if (room is null) return NotFound();
        db.Rooms.Remove(room);
        await db.SaveChangesAsync();
        return NoContent();
    }

    private sealed record ChallengeRankingDto(
        int Rank, Guid UserId, string DisplayName, int ProgressMinutes,
        DateTime JoinedAtUtc, bool IsMe);
}
