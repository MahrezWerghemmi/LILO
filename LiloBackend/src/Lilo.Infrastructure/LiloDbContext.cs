using Lilo.Domain;
using Microsoft.EntityFrameworkCore;

namespace Lilo.Infrastructure;

public class LiloDbContext(DbContextOptions<LiloDbContext> options) : DbContext(options)
{
    public DbSet<AppUser> Users => Set<AppUser>();
    public DbSet<StudySession> StudySessions => Set<StudySession>();
    public DbSet<StudyTask> StudyTasks => Set<StudyTask>();
    public DbSet<Friendship> Friendships => Set<Friendship>();
    public DbSet<StudyChallenge> Challenges => Set<StudyChallenge>();
    public DbSet<ChallengeParticipant> ChallengeParticipants => Set<ChallengeParticipant>();
    public DbSet<StudyRoom> Rooms => Set<StudyRoom>();
    public DbSet<RoomMember> RoomMembers => Set<RoomMember>();

    protected override void OnModelCreating(ModelBuilder b)
    {
        b.Entity<AppUser>().HasIndex(x => x.Email).IsUnique();
        b.Entity<AppUser>().Property(x => x.Email).HasMaxLength(320);
        b.Entity<AppUser>().Property(x => x.DisplayName).HasMaxLength(80);
        b.Entity<StudySession>().HasIndex(x => new { x.UserId, x.StartedAtUtc });
        b.Entity<StudySession>().HasOne(x => x.User).WithMany(x => x.Sessions).HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
        b.Entity<StudyTask>().HasOne(x => x.User).WithMany(x => x.Tasks).HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
        b.Entity<Friendship>().HasIndex(x => new { x.RequesterId, x.AddresseeId }).IsUnique();
        b.Entity<ChallengeParticipant>().HasIndex(x => new { x.ChallengeId, x.UserId }).IsUnique();
        b.Entity<ChallengeParticipant>().HasOne(x => x.Challenge).WithMany(x => x.Participants).HasForeignKey(x => x.ChallengeId);
        b.Entity<RoomMember>().HasIndex(x => new { x.RoomId, x.UserId }).IsUnique();
        b.Entity<RoomMember>().HasOne(x => x.Room).WithMany(x => x.Members).HasForeignKey(x => x.RoomId);
        b.Entity<StudyRoom>().HasIndex(x => x.JoinCode).IsUnique();
    }
}
