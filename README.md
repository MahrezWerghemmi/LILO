# Lilo Study

Lilo is a Flutter study timer project with Android, iOS, web and desktop targets. The repository also contains an ASP.NET Core API and PostgreSQL setup in `LiloBackend/`.

## Run the Flutter app

### One-time setup

1. Install Flutter and Android Studio. In Android Studio, install the Android SDK and create an Android emulator (Device Manager → Create Device).
2. Open this project folder in Android Studio, or open a terminal in the project root (`LILO`).
3. In PowerShell, check Flutter can find its Android tools:

   ```powershell
   flutter doctor
   ```

   Follow any Android toolchain instructions it reports, then accept Android licenses with `flutter doctor --android-licenses`.
4. Download the app packages:

   ```powershell
   flutter pub get
   ```

### Launch

1. Start an Android emulator from Android Studio's Device Manager, or connect an Android phone with USB debugging enabled.
2. From the project root, list available devices:

   ```powershell
   flutter devices
   ```
3. Run the app:

   ```powershell
   flutter run
   ```

The app's default API address is `http://10.0.2.2:8088`, which points from the Android emulator to an API running on your PC. To run the app without the API, the login and data screens that call the API will not be able to load live data.

## Run the API and database

Docker Desktop must be installed and running. In a second PowerShell window:

```powershell
cd .\LiloBackend
Copy-Item .env.example .env
docker compose up --build -d
docker compose ps
```

The included `.env.example` values are for local development only. Replace `POSTGRES_PASSWORD` and `JWT_SIGNING_KEY` with generated secrets before exposing the API. Keep `ASPNETCORE_ENVIRONMENT=Development` only for local use; production startup requires an explicit 32-byte JWT key, a database connection string, and allowed CORS origins. Production schema migrations are still pending.

When both containers are running, open [http://localhost:8088/swagger](http://localhost:8088/swagger) to view the API, or [http://localhost:8088/health](http://localhost:8088/health) to check its health. Then start the Flutter app from the project root as above.

To stop the API and database, run `docker compose down` from `LiloBackend`. To remove the database and all its saved local data as well, run `docker compose down -v`.

## Use a physical phone

Connect both the phone and PC to the same Wi-Fi network. Find the PC's IPv4 address with `ipconfig`, then run from the project root (replace the example address):

```powershell
flutter run --dart-define=API_URL=http://192.168.1.25:8088
```

Allow inbound port 8088 through Windows Firewall if the phone cannot reach the API. Android debug builds allow local HTTP for development; use HTTPS for a release build or a public deployment.

## Current implementation status

The signed-in Flutter flow uses the existing ASP.NET Core API for account registration/login, profile, timestamped study sessions, statistics, planner tasks, study rooms, and challenges. The dashboard, planner, statistics, rooms, challenge, and profile screens display API-backed data and explicit loading/error/empty states. Challenge progress is calculated by the API when a non-break study session completes. The timer recovers from saved timestamps and reconciles active sessions from the server.

Set the API base URL at build time with `--dart-define=API_URL=...`. The default points to `10.0.2.2` for an Android emulator. Backend execution, database connectivity, and container startup still need validation in an environment with the .NET SDK and Docker Desktop.

Social support is partial: friend request/list API endpoints exist, but the app does not yet implement full incoming request management, room presence/invitations, or real-time collaboration. Subjects, daily goals, notifications, achievements, XP, and password reset are not implemented. The deployment stage remains disabled until a deployment environment is configured.

## Useful Flutter commands

```powershell
flutter analyze
flutter run
flutter build apk --release
```

The release APK is written under `build\app\outputs\flutter-apk\`.
