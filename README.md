# Lilo Study Timer

A Flutter study companion inspired by the Lilo Study Timer app. The first screen is a responsive study dashboard with a working focus/break countdown, daily focus goal, streak indicator, and a study-room preview. Bottom navigation introduces the Stats, Rooms, and Challenges areas.

## Product direction

- Focus timer and daily study goal
- Study history, weekly stats, and streaks
- Public and private study rooms
- Friend challenges and leaderboards
- REST API backed by a containerized service
- Jenkins pipeline for building and delivering the app and service

## Planned structure

The Flutter app will be the mobile client. A backend service will expose versioned REST endpoints for accounts, study sessions, stats, rooms, and challenges. Docker will package the backend and its database. Jenkins will run checks and build artifacts when changes are pushed.

The backend framework is still to be selected: Spring Boot (Java) or ASP.NET Core (C#). Once selected, add the API and Docker files alongside this Flutter project, and connect Flutter through a small API client rather than coupling screens to HTTP calls.

## Run the Flutter app

Open this folder in Android Studio and run the `lib/main.dart` entry point, or use `flutter run` from the project directory.
