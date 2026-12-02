# Lilo Study Timer — ASP.NET Core Backend

Backend starter for the existing Flutter Lilo Study Timer app.

## Stack
- ASP.NET Core 10 LTS Web API
- PostgreSQL 16
- Entity Framework Core + Npgsql
- JWT authentication
- Docker Compose
- Swagger / OpenAPI
- Jenkins pipeline starter

## Folder structure
```text
LiloBackend/
├── src/
│   ├── Lilo.Api/              # HTTP controllers, JWT, Swagger
│   ├── Lilo.Domain/           # Entities
│   └── Lilo.Infrastructure/   # EF Core DbContext + PostgreSQL
├── Dockerfile
├── docker-compose.yml
├── Jenkinsfile
└── LiloBackend.sln
```

## 1. Start the API and PostgreSQL with Docker

From this folder:

```powershell
docker compose up --build -d
docker compose ps
```

Open:
- Swagger: http://localhost:8088/swagger
- Health: http://localhost:8088/health

The API container waits for PostgreSQL health before starting. On first start, the development bootstrap creates the schema using `EnsureCreated`.
For a production deployment, replace this bootstrap with EF Core migrations.

Stop:
```powershell
docker compose down
```

Stop and DELETE the local database volume (destructive):
```powershell
docker compose down -v
```

## 2. Run without Docker (optional)

Start PostgreSQL separately, then:

```powershell
dotnet restore
dotnet run --project src/Lilo.Api
```

Local API URL: `http://localhost:8088` only if you configure that URL in launchSettings; otherwise use the URL printed by `dotnet run`.

## 3. Flutter connection

Android emulator:
```powershell
flutter run --dart-define=API_URL=http://10.0.2.2:8088
```

Physical Android/iPhone on the same Wi-Fi:
```powershell
flutter run --dart-define=API_URL=http://YOUR_PC_LAN_IP:8088
```

Windows Firewall must allow inbound TCP port 8088 for a physical phone. `10.0.2.2` is only for the Android emulator.

Your Flutter HTTP client must send:
```http
Content-Type: application/json
Authorization: Bearer YOUR_JWT_TOKEN
```
The auth endpoints return `token`, `expiresAtUtc`, and `user`.

## 4. REST API

### Public
| Method | Endpoint | Purpose |
|---|---|---|
| POST | `/api/auth/register` | Create account |
| POST | `/api/auth/login` | Login |
| GET | `/` | API status |
| GET | `/health` | Health check |

Register JSON:
```json
{
  "displayName": "Alex",
  "email": "alex@example.com",
  "password": "Passw0rd!"
}
```

Login JSON:
```json
{
  "email": "alex@example.com",
  "password": "Passw0rd!"
}
```

### Authenticated (Bearer token required)
| Method | Endpoint | Purpose |
|---|---|---|
| GET / PUT | `/api/profile/me` | Get/update profile |
| GET | `/api/sessions` | List own sessions |
| POST | `/api/sessions/start` | Start focus/pomodoro/stopwatch/break session |
| POST | `/api/sessions/{id}/pause` | Pause |
| POST | `/api/sessions/{id}/resume` | Resume |
| POST | `/api/sessions/{id}/stop` | Stop and save duration |
| GET | `/api/statistics/overview` | Totals, streak, last 7 days |
| GET / POST | `/api/tasks` | List/create planner tasks |
| PUT / DELETE | `/api/tasks/{id}` | Update/delete task |
| GET | `/api/friends` | Accepted friends |
| POST | `/api/friends/{userId}/request` | Send friend request |
| POST | `/api/friends/requests/{id}/accept` | Accept request |
| GET / POST | `/api/challenges` | List/create challenges |
| GET | `/api/challenges/{id}` | Challenge summary and participant ranking |
| POST | `/api/challenges/{id}/join` | Join challenge |
| POST | `/api/challenges/{id}/leave` | Leave a challenge when allowed |
| DELETE | `/api/challenges/{id}` | Delete a challenge as its creator |
| GET | `/api/challenges/{id}/participants` | Ordered participant progress |
| GET | `/api/challenges/{id}/leaderboard` | Challenge progress ranking |
| GET | `/api/users/me/challenges` | Challenges the current user joined |
| GET | `/api/leaderboard/weekly` | Weekly ranking |
| GET / POST | `/api/rooms` | List/create study rooms |
| POST | `/api/rooms/join?code=XXXXXXXX` | Join room by code |
| GET | `/api/rooms/{id}` | Room details and persisted members |
| GET | `/api/rooms/{id}/participants` | Persisted room member list |
| POST | `/api/rooms/{id}/join` | Join a public room by ID |
| POST | `/api/rooms/{id}/leave` | Leave a room (owner must delete it) |
| DELETE | `/api/rooms/{id}` | Delete room as its owner |
| GET | `/api/rankings/global?period=daily\|weekly\|monthly\|all-time` | Paginated verified focus-time rankings (`skip`, `take`) |
| GET | `/api/rankings/friends?period=...` | Current user and accepted friends |
| GET | `/api/rankings/weekly` | Weekly verified focus-time ranking |
| GET | `/api/rankings/monthly` | Monthly verified focus-time ranking |
| GET | `/api/rankings/me?period=...` | Current user's rank and verified focus time |

Session `GET`, `start`, `pause`, `resume`, and `stop` responses include session identity/status and timing fields. The DTO includes `pausedAtUtc` and `pausedSeconds` for client recovery. Stopping a completed non-break session credits its whole-minute duration to the user's active challenge participants in the same database save; break sessions do not count toward statistics, streaks, challenge progress, or the weekly leaderboard.

## 5. Flutter integration

The current Flutter client uses the routes documented here for authentication, profiles, sessions, statistics, planner tasks, challenges, and rooms. API paths and JSON serialization live in `lib/core/api_client.dart`.

## 6. Security before deployment

This package is a development starter:
- Copy `.env.example` to `.env` for local development and change both secrets before deployment.
- In production set `ASPNETCORE_ENVIRONMENT=Production`, a 32+ byte JWT signing key, a database connection string, and allowed CORS origins. Startup refuses development JWT keys and missing production settings.
- Swagger is only exposed in Development. Authentication endpoints are rate limited to 8 requests per minute per client IP.
- Configure HTTPS termination, backups, and secret storage. Production database migrations remain pending; the API deliberately runs `EnsureCreated` only in Development.
- Add email verification/password reset before public release.

## 7. Jenkins CI/CD

1. Push this repository to the configured SCM.
2. Run Jenkins with Docker and install Pipeline, Git, Docker Pipeline and Credentials Binding plugins.
3. Configure a Jenkins agent that has the .NET 10 SDK and Docker CLI/daemon access.
4. Create a Pipeline job for the repository root using `LiloBackend/Jenkinsfile`.
5. Ensure the agent has Flutter, Dart, .NET 10, and Docker installed.
6. Add a Jenkins username/password credential named `dockerhub` before enabling the optional image publish parameter.
7. Configure a webhook to trigger the pipeline. Deployment remains disabled until a target and rollback procedure are configured.

The included Jenkinsfile currently performs checkout, restore, build, test and Docker image build. Push/deploy are intentionally not enabled until credentials and a deployment server are configured.

## 8. Current scope / next iteration

Included: registration/login, JWT, profile, focus sessions, pause/resume/stop, planner tasks, weekly stats and streak, friend requests, challenge participation/details/progress ranking, owner-controlled room membership, and server-calculated daily/weekly/monthly/all-time study-time rankings. The Flutter rooms page uses real room data and an interactive custom 2.5D scene with pan/zoom and participant selection. Rankings are based on completed non-break sessions; displayed levels are derived from verified focus time and are not XP.

Not included yet: SignalR live online presence/shared timer/chat, room invitations and configurable capacity/category/password/environment, subject-scoped challenges, XP/reward claims, profile privacy controls, and password reset/email verification. Room participants are persisted members; the app does not label them online. The room scene is an original interactive 2.5D Flutter drawing rather than a Unity or native 3D engine. These features require realtime transport, schema design/migrations, or additional user privacy settings before implementation.
