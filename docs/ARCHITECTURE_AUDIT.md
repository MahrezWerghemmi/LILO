# Lilo architecture audit and delivery roadmap

Audit date: 2026-11-29

## Repository inventory

- Flutter client: `lib/`, targeting Android, iOS, web, and desktop. Dependencies include Flutter Riverpod, Provider, GoRouter, Dio, `http`, and SharedPreferences.
- Backend: ASP.NET Core Web API on .NET 10 with EF Core/Npgsql and PostgreSQL 16 under `LiloBackend/`.
- Backend endpoints: authentication, profile, sessions, tasks, overview statistics, friends, challenges, weekly leaderboard, and rooms.
- Delivery: Dockerfile, Compose, and Jenkinsfile exist. Jenkins only restores/builds/tests and builds an image; publish/deploy are intentionally unconfigured.
- Tests: one Flutter widget smoke test; no backend test project was found.
- Database: EF Core entities and indexes exist for users, sessions, tasks, friendships, challenges, rooms, and memberships. There are no migrations; startup calls `EnsureCreated`.

## Architecture and quality findings

### Flutter

- `main.dart` defines a Provider-based app shell and duplicate `LiloApp`; `app.dart` defines a separate Riverpod + GoRouter app. The test imports `app.dart`, while normal launch uses `main.dart`, so tested and shipped navigation differ.
- There are two unrelated API clients (`core/api_client.dart` using `http`, and `core/network/api_client.dart` using Dio), and the repositories use paths that do not match the current backend (`/users/me`, `/study/statistics`, `/friends/requests`).
- Active redesigned screens use placeholder user identity, task lists, chart values, rooms, challenges, and study totals. These must not be represented as live account data.
- `TimerController` uses a one-second decrementing ticker only. It has no persisted session timestamps, lifecycle recovery, backend session link, or timer completion persistence.
- State management and navigation are split across Provider, Riverpod, GoRouter, and the legacy shell. Settings state is not persisted. Arabic localization is absent.
- Auth stores JWT in plain SharedPreferences and register sends `username`, while the API contract requires `displayName`. Login/register response parsing ignores the backend's wrapped auth response and user profile.

### ASP.NET Core/PostgreSQL

- Existing backend technology is ASP.NET Core; keep it. Controllers have useful ownership filters on tasks and sessions, password hashing, JWT auth, DTOs, and initial indexes.
- App startup permits insecure development fallbacks for the DB password and JWT key, allows every CORS origin, exposes Swagger in all environments, and runs `EnsureCreated` on every startup.
- Session endpoints persist start/pause/resume/stop timestamps and compute durations server-side, but the Flutter client does not call them. Session start supports a note but no task/subject association. There is no explicit active-session recovery endpoint, although the list endpoint can return running sessions.
- Overview statistics aggregate completed sessions. Challenges are not updated from completed study time, and leaderboard currently includes sessions from all users (expected for a public leaderboard, but visibility/consent needs a product decision before expanding social exposure).
- Social APIs lack incoming friend request listing, room leave/invitations/presence, challenge progress rules, and real-time transport. XP, achievements, goals, reminders, notifications, and subjects are absent.
- PostgreSQL data uses UTC timestamps in entities; planner due dates are `DateOnly`. No migrations or backend automated tests exist.

### DevOps and documentation

- Compose persists Postgres data and waits on its health check. Credentials and JWT key are hard-coded development values; Compose uses the Development environment.
- Jenkins assumes a Unix agent (`sh`), has no Flutter stages, security checks, reports, image validation, publish credentials, deployment environment, health verification, or rollback.
- Root README accurately warns that integration is incomplete, but the separate design note says social/dashboard values are mock data.

## Prioritized implementation roadmap and current status

### Phase 1 — Audit (complete)

- Inventory client/backend/infrastructure and map contracts.
- Preserve the existing ASP.NET Core/PostgreSQL stack and document observed risks and gaps here.

### Phase 2 — UI foundation and reliability (core slice delivered)

- Consolidate the launch path with the tested app/router without dropping authentication.
- Apply a coherent premium design system consistently, including loading, empty, error, and responsive states.
- Replace fragile countdown behavior with timestamp-based timer state that recovers after suspension/restart; connect it to real session endpoints.
- Remove or clearly replace sample values as actual API-backed screens are completed.

Delivered: a single authenticated launch flow, shared API client, secure JWT storage with one-time migration from the former preference, consistent API-backed dashboard/planner/statistics/social views, theme and locale preferences, Arabic RTL locale support, and server-backed session start/pause/resume/stop with timestamp recovery. Pomodoro breaks are recorded separately and excluded from study totals. Planner supports task create/edit/complete/delete. Settings and timer modes persist locally. Background OS scheduling and notifications still need device-level implementation and validation.

### Phase 3 — Core study workflow (substantial slice delivered)

- Delivered: API/repository alignment, secure token storage and auth restore, dashboard/statistics, planner task CRUD, session history, timer modes, pause/resume recovery and subject/task selection where supported by existing contracts.
- Remaining: backend subject and daily goal entities/endpoints, configurable long/short Pomodoro policy sync, and robust offline queue/reconciliation.

### Phase 4 — Gamification and analytics (partial)

- Delivered: backend challenge progress is credited from completed focus sessions; statistics now include longest session and exclude breaks; leaderboard also excludes breaks.
- Remaining: migrations, server-owned XP/levels/streaks/achievements/missions/daily goals and historical analytics. Challenge progress rules need broader tests and authorization review.

### Phase 5 — Social and challenges (partial)

- Delivered: room search/privacy filters/popularity sort; real room details and participant membership; join/leave/owner delete; private-code join; interactive custom 2.5D room scene with camera pan/zoom, alternate view, hideable controls and selectable real participants. Challenge details, verified progress, participant ranking, join/leave and creator deletion. Server-calculated daily/weekly/monthly/all-time and friends study-time rankings, with pagination and current-user highlighting.
- Remaining: incoming/outgoing request management, invitations, privacy controls, group challenge semantics, configurable room metadata/capacity/password, chat/shared timer, live online presence and SignalR. No online status is inferred from stored room membership.

### Phase 6 — Backend hardening and data evolution (partial)

- Delivered: environment-based production secret and DB requirements, allowlisted CORS, auth rate limiting, Development-only Swagger/schema creation, Arabic locale acceptance, challenge progress on session completion, room/challenge participation management, verified session-time ranking endpoints and a five-case API integration suite. Existing routes remain in use.
- Remaining: EF migrations and upgrade path, common problem responses/input validation review, additional validation of social endpoints and live transport. This feature slice's Docker backend tests and live PostgreSQL smoke checks passed.

### Phase 7 — DevOps (partial)

- Delivered: environment-based Compose secrets, `.env.example`, API health check, persistent Postgres, hardened multi-stage backend build (including tests), and Jenkins Flutter/backend/image validation with opt-in registry publishing.
- Remaining: validate the updated Docker image when base-image network resolution returns; Jenkins execution and deployment health/rollback require a configured Jenkins agent, registry credentials, and deployment target.

### Phase 8 — QA and documentation (partial)

- Delivered: Flutter API/model/timer/widget tests, room/ranking models and API client tests, backend integration tests (5 passed), clean Dart analysis, live PostgreSQL API smoke checks for room/challenge/ranking flows, README and this progress audit. The updated API container is healthy on port 8088.
- Remaining: Flutter widget test process stalled without output in this environment; run the suite on the developer workstation. Validate migrations and expand device/realtime/privacy coverage.

## Risks and sequencing

- The working tree already contains numerous uncommitted additions and edits. Changes should be narrow and preserve them.
- Mobile background execution and notifications require platform-specific setup and device validation; timestamp recovery is the first reliability layer, not a substitute for OS scheduling.
- A production release requires real HTTPS endpoints and secret provisioning. No deployment target is configured in this repository.
