namespace Lilo.Domain;

public class AppUser
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string DisplayName { get; set; } = "";
    public string Email { get; set; } = "";
    public string PasswordHash { get; set; } = "";
    public string? AvatarUrl { get; set; }
    public string PreferredLanguage { get; set; } = "en";
    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;
    public ICollection<StudySession> Sessions { get; set; } = new List<StudySession>();
    public ICollection<StudyTask> Tasks { get; set; } = new List<StudyTask>();
}

public class StudySession
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public AppUser? User { get; set; }
    public string Mode { get; set; } = "focus";
    public string Status { get; set; } = "running";
    public DateTime StartedAtUtc { get; set; } = DateTime.UtcNow;
    public DateTime? PausedAtUtc { get; set; }
    public DateTime? EndedAtUtc { get; set; }
    public int DurationSeconds { get; set; }
    public int PausedSeconds { get; set; }
    public string? Note { get; set; }
}

public class StudyTask
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public AppUser? User { get; set; }
    public string Title { get; set; } = "";
    public string? Description { get; set; }
    public DateOnly? DueDate { get; set; }
    public string Priority { get; set; } = "medium";
    public bool IsCompleted { get; set; }
    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;
}

public class Friendship
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid RequesterId { get; set; }
    public Guid AddresseeId { get; set; }
    public string Status { get; set; } = "pending";
    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;
}

public class StudyChallenge
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid CreatorId { get; set; }
    public string Title { get; set; } = "";
    public string Description { get; set; } = "";
    public int TargetMinutes { get; set; }
    public DateTime StartsAtUtc { get; set; } = DateTime.UtcNow;
    public DateTime EndsAtUtc { get; set; } = DateTime.UtcNow.AddDays(7);
    public ICollection<ChallengeParticipant> Participants { get; set; } = new List<ChallengeParticipant>();
}

public class ChallengeParticipant
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid ChallengeId { get; set; }
    public StudyChallenge? Challenge { get; set; }
    public Guid UserId { get; set; }
    public int ProgressMinutes { get; set; }
    public DateTime JoinedAtUtc { get; set; } = DateTime.UtcNow;
}

public class StudyRoom
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string Name { get; set; } = "";
    public string Description { get; set; } = "";
    public string JoinCode { get; set; } = "";
    public bool IsPrivate { get; set; }
    public Guid OwnerId { get; set; }
    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;
    public ICollection<RoomMember> Members { get; set; } = new List<RoomMember>();
}

public class RoomMember
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid RoomId { get; set; }
    public StudyRoom? Room { get; set; }
    public Guid UserId { get; set; }
    public DateTime JoinedAtUtc { get; set; } = DateTime.UtcNow;
}
