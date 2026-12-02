using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using Lilo.Domain;
using Lilo.Infrastructure;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace Lilo.Api.Tests;

public class ApiWorkflowTests
{
    [Fact]
    public async Task Registration_profile_timer_and_task_workflows_use_owned_data()
    {
        using var factory = new ApiFactory();
        using var client = factory.CreateClient();
        var email = $"{Guid.NewGuid():N}@example.invalid";
        var auth = await Register(client, email);
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", auth.Token);

        var profile = await client.GetFromJsonAsync<JsonElement>("/api/profile/me");
        Assert.Equal(auth.UserId, profile.GetProperty("id").GetGuid());

        var sessionStart = await client.PostAsJsonAsync("/api/sessions/start", new { mode = "focus", note = "test" });
        sessionStart.EnsureSuccessStatusCode();
        var session = await sessionStart.Content.ReadFromJsonAsync<JsonElement>();
        var sessionId = session.GetProperty("id").GetGuid();
        Assert.True(session.TryGetProperty("pausedAtUtc", out _));
        Assert.True(session.TryGetProperty("pausedSeconds", out _));

        (await client.PostAsync($"/api/sessions/{sessionId}/pause", null)).EnsureSuccessStatusCode();
        (await client.PostAsync($"/api/sessions/{sessionId}/resume", null)).EnsureSuccessStatusCode();
        var stopped = await client.PostAsync($"/api/sessions/{sessionId}/stop", null);
        stopped.EnsureSuccessStatusCode();
        Assert.Equal("completed", (await stopped.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("status").GetString());

        var taskResponse = await client.PostAsJsonAsync("/api/tasks", new
        {
            title = "Read a chapter",
            description = "Integration test task",
            dueDate = "2026-12-01",
            priority = "high"
        });
        Assert.Equal(HttpStatusCode.Created, taskResponse.StatusCode);
        var task = await taskResponse.Content.ReadFromJsonAsync<JsonElement>();
        var taskId = task.GetProperty("id").GetGuid();
        var update = await client.PutAsJsonAsync($"/api/tasks/{taskId}", new
        {
            title = "Read a chapter",
            description = "Integration test task",
            dueDate = (string?)null,
            priority = "high",
            isCompleted = true
        });
        update.EnsureSuccessStatusCode();
        Assert.True((await update.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("isCompleted").GetBoolean());
        Assert.Equal(HttpStatusCode.NoContent, (await client.DeleteAsync($"/api/tasks/{taskId}")).StatusCode);

        var overview = await client.GetFromJsonAsync<JsonElement>("/api/statistics/overview");
        Assert.True(overview.GetProperty("totalStudyMinutes").GetInt64() >= 0);
    }

    [Fact]
    public async Task Completed_focus_session_credits_active_challenge_on_server()
    {
        using var factory = new ApiFactory();
        using var client = factory.CreateClient();
        var auth = await Register(client, $"{Guid.NewGuid():N}@example.invalid");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", auth.Token);

        var challengeResponse = await client.PostAsJsonAsync("/api/challenges", new
        {
            title = "One week",
            description = "Server progress test",
            targetMinutes = 60,
            endsAtUtc = DateTime.UtcNow.AddDays(7)
        });
        challengeResponse.EnsureSuccessStatusCode();

        var startResponse = await client.PostAsJsonAsync("/api/sessions/start", new { mode = "focus" });
        startResponse.EnsureSuccessStatusCode();
        var session = await startResponse.Content.ReadFromJsonAsync<JsonElement>();
        var sessionId = session.GetProperty("id").GetGuid();

        using (var scope = factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<LiloDbContext>();
            var saved = await db.StudySessions.FindAsync(sessionId);
            Assert.NotNull(saved);
            saved.StartedAtUtc = DateTime.UtcNow.AddSeconds(-125);
            await db.SaveChangesAsync();
        }

        (await client.PostAsync($"/api/sessions/{sessionId}/stop", null)).EnsureSuccessStatusCode();
        var challenges = await client.GetFromJsonAsync<JsonElement[]>("/api/challenges");
        Assert.NotNull(challenges);
        Assert.Equal(2, challenges.Single().GetProperty("myProgressMinutes").GetInt32());
    }

    [Fact]
    public async Task Break_sessions_do_not_increase_study_statistics()
    {
        using var factory = new ApiFactory();
        using var client = factory.CreateClient();
        var auth = await Register(client, $"{Guid.NewGuid():N}@example.invalid");
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", auth.Token);

        var start = await client.PostAsJsonAsync("/api/sessions/start", new { mode = "break" });
        start.EnsureSuccessStatusCode();
        var session = await start.Content.ReadFromJsonAsync<JsonElement>();
        var id = session.GetProperty("id").GetGuid();
        using (var scope = factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<LiloDbContext>();
            var saved = await db.StudySessions.FindAsync(id);
            Assert.NotNull(saved);
            saved.StartedAtUtc = DateTime.UtcNow.AddMinutes(-5);
            await db.SaveChangesAsync();
        }

        (await client.PostAsync($"/api/sessions/{id}/stop", null)).EnsureSuccessStatusCode();
        var overview = await client.GetFromJsonAsync<JsonElement>("/api/statistics/overview");
        Assert.Equal(0, overview.GetProperty("totalStudyMinutes").GetInt64());
    }

    [Fact]
    public async Task Private_room_membership_and_owner_controls_are_enforced()
    {
        using var factory = new ApiFactory();
        using var ownerClient = factory.CreateClient();
        var owner = await Register(ownerClient, $"{Guid.NewGuid():N}@example.invalid");
        ownerClient.DefaultRequestHeaders.Authorization =
            new AuthenticationHeaderValue("Bearer", owner.Token);
        var roomResponse = await ownerClient.PostAsJsonAsync("/api/rooms", new
        {
            name = "Integration room",
            description = "Private test room",
            isPrivate = true
        });
        roomResponse.EnsureSuccessStatusCode();
        var room = await roomResponse.Content.ReadFromJsonAsync<JsonElement>();
        var roomId = room.GetProperty("id").GetGuid();

        using var guestClient = factory.CreateClient();
        var guest = await Register(guestClient, $"{Guid.NewGuid():N}@example.invalid");
        guestClient.DefaultRequestHeaders.Authorization =
            new AuthenticationHeaderValue("Bearer", guest.Token);
        Assert.Equal(HttpStatusCode.NotFound,
            (await guestClient.GetAsync($"/api/rooms/{roomId}")).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict,
            (await guestClient.PostAsync($"/api/rooms/{roomId}/join", null)).StatusCode);
        var joinResponse = await guestClient.PostAsync(
            $"/api/rooms/join?code={room.GetProperty("joinCode").GetString()}", null);
        Assert.True(joinResponse.StatusCode == HttpStatusCode.OK,
            await joinResponse.Content.ReadAsStringAsync());

        var details = await guestClient.GetFromJsonAsync<JsonElement>($"/api/rooms/{roomId}");
        Assert.True(details.GetProperty("isMember").GetBoolean());
        Assert.Equal(2, details.GetProperty("memberCount").GetInt32());
        Assert.Equal(HttpStatusCode.NoContent,
            (await guestClient.PostAsync($"/api/rooms/{roomId}/leave", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent,
            (await ownerClient.DeleteAsync($"/api/rooms/{roomId}")).StatusCode);
    }

    [Fact]
    public async Task Challenge_details_leave_and_rankings_use_server_data()
    {
        using var factory = new ApiFactory();
        using var ownerClient = factory.CreateClient();
        var owner = await Register(ownerClient, $"{Guid.NewGuid():N}@example.invalid");
        ownerClient.DefaultRequestHeaders.Authorization =
            new AuthenticationHeaderValue("Bearer", owner.Token);
        var response = await ownerClient.PostAsJsonAsync("/api/challenges", new
        {
            title = "Focus together",
            description = "Challenge endpoint workflow",
            targetMinutes = 120,
            endsAtUtc = DateTime.UtcNow.AddDays(5)
        });
        response.EnsureSuccessStatusCode();
        var created = await response.Content.ReadFromJsonAsync<JsonElement>();
        var challengeId = created.GetProperty("id").GetGuid();
        var details = await ownerClient.GetFromJsonAsync<JsonElement>($"/api/challenges/{challengeId}");
        Assert.True(details.GetProperty("isCreator").GetBoolean());

        using var guestClient = factory.CreateClient();
        var guest = await Register(guestClient, $"{Guid.NewGuid():N}@example.invalid");
        guestClient.DefaultRequestHeaders.Authorization =
            new AuthenticationHeaderValue("Bearer", guest.Token);
        var joinChallengeResponse = await guestClient.PostAsync($"/api/challenges/{challengeId}/join", null);
        Assert.True(joinChallengeResponse.StatusCode == HttpStatusCode.OK,
            await joinChallengeResponse.Content.ReadAsStringAsync());
        var leaderboard = await guestClient.GetFromJsonAsync<JsonElement>($"/api/challenges/{challengeId}/leaderboard");
        Assert.Equal(2, leaderboard.GetProperty("participants").GetArrayLength());
        Assert.Equal(HttpStatusCode.NoContent,
            (await guestClient.PostAsync($"/api/challenges/{challengeId}/leave", null)).StatusCode);

        foreach (var period in new[] { "daily", "weekly", "monthly", "all-time" })
        {
            var rankingResponse = await guestClient.GetAsync($"/api/rankings/global?period={period}");
            Assert.True(rankingResponse.IsSuccessStatusCode,
                await rankingResponse.Content.ReadAsStringAsync());
            var ranking = await rankingResponse.Content.ReadFromJsonAsync<JsonElement>();
            Assert.Equal(period, ranking.GetProperty("period").GetString());
        }
        var friends = await guestClient.GetFromJsonAsync<JsonElement>("/api/rankings/friends?period=weekly");
        Assert.Equal(0, friends.GetProperty("total").GetInt32());
        Assert.Equal(HttpStatusCode.NoContent,
            (await ownerClient.DeleteAsync($"/api/challenges/{challengeId}")).StatusCode);
    }

    private static async Task<(string Token, Guid UserId)> Register(HttpClient client, string email)
    {
        var response = await client.PostAsJsonAsync("/api/auth/register", new
        {
            displayName = "Integration Student",
            email,
            password = "SafeTestPassword!746"
        });
        response.EnsureSuccessStatusCode();
        var body = await response.Content.ReadFromJsonAsync<JsonElement>();
        return (body.GetProperty("token").GetString()!, body.GetProperty("user").GetProperty("id").GetGuid());
    }
}
