namespace Lilo.Api;

public record RegisterRequest(string DisplayName, string Email, string Password);
public record LoginRequest(string Email, string Password);
public record AuthResponse(string Token, DateTime ExpiresAtUtc, UserDto User);
public record UserDto(Guid Id, string DisplayName, string Email, string? AvatarUrl, string PreferredLanguage);
public record UpdateProfileRequest(string DisplayName, string? AvatarUrl, string PreferredLanguage);
public record StartSessionRequest(string Mode, string? Note);
public record SessionDto(Guid Id, string Mode, string Status, DateTime StartedAtUtc, DateTime? EndedAtUtc, int DurationSeconds, string? Note, DateTime? PausedAtUtc, int PausedSeconds);
public record CreateTaskRequest(string Title, string? Description, DateOnly? DueDate, string Priority);
public record UpdateTaskRequest(string Title, string? Description, DateOnly? DueDate, string Priority, bool IsCompleted);
public record TaskDto(Guid Id, string Title, string? Description, DateOnly? DueDate, string Priority, bool IsCompleted, DateTime CreatedAtUtc);
public record CreateChallengeRequest(string Title, string Description, int TargetMinutes, DateTime EndsAtUtc);
public record CreateRoomRequest(string Name, string Description, bool IsPrivate);
