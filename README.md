<div align="center">

<p>
  <b>English</b> | <a href="README.tr.md">Türkçe</a>
</p>

<img src="mobile/assets/icon/app_icon.png" alt="AlzCare Logo" width="110" />

# AlzCare

**An accessible, real-time safety, medication tracking, and memory support platform built for Alzheimer's patients and their caregivers: Flutter mobile app + .NET 10 backend.**

<p>
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-%5E3.11.4-0175C2?logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Android-API%2024%2B-3DDC84?logo=android&logoColor=white" alt="Android API 24+" />
  <img src="https://img.shields.io/badge/iOS-15.0%2B-000000?logo=apple&logoColor=white" alt="iOS 15.0+" />
  <img src="https://img.shields.io/badge/State-BLoC%20%2F%20Cubit-6A5ACD" alt="BLoC / Cubit" />
  <img src="https://img.shields.io/badge/Architecture-Clean%20Architecture-2E8B57" alt="Clean Architecture" />
  <img src="https://img.shields.io/badge/Maps-MapLibre%20GL-396CB2" alt="MapLibre GL" />
  <img src="https://img.shields.io/badge/Realtime-SignalR-512BD4?logo=dotnet&logoColor=white" alt="SignalR" />
  <img src="https://img.shields.io/badge/Push%20%26%20Storage-Firebase-FFCA28?logo=firebase&logoColor=black" alt="Firebase" />
  <img src="https://img.shields.io/badge/Backend-.NET%2010-512BD4?logo=dotnet&logoColor=white" alt=".NET 10" />
  <img src="https://img.shields.io/badge/DB-PostgreSQL-4169E1?logo=postgresql&logoColor=white" alt="PostgreSQL" />
  <img src="https://img.shields.io/badge/ORM-EF%20Core-512BD4" alt="EF Core" />
  <img src="https://img.shields.io/badge/Deploy-Render-46E3B7?logo=render&logoColor=black" alt="Render" />
  <img src="https://img.shields.io/badge/License-MIT-blue" alt="MIT License" />
</p>

</div>

---

## Table of Contents

- [Overview & Role-Based Experience](#overview--role-based-experience)
- [Features](#features)
- [Screenshots](#screenshots)
- [System Architecture & Project Structure](#system-architecture--project-structure)
- [Core Services & Workflows](#core-services--workflows)
  - [Adaptive Background Location Tracking Engine](#adaptive-background-location-tracking-engine)
  - [Live Map, SignalR & Safe Zones](#live-map-signalr--safe-zones)
  - [Notification Orchestration & Local Medication Alarm System](#notification-orchestration--local-medication-alarm-system)
  - [Voice & Visual Memory System, Media Processing & Caching](#voice--visual-memory-system-media-processing--caching)
  - [Network Security, Permissions, Connectivity & Theme Layers](#network-security-permissions-connectivity--theme-layers)
- [Backend (AlzCare API)](#backend-alzcare-api)
  - [Layered Architecture (Clean Architecture)](#layered-architecture-clean-architecture)
  - [Data Model](#data-model)
  - [Authentication & Authorization](#authentication--authorization)
  - [REST API Endpoints](#rest-api-endpoints)
  - [Real-Time Communication (SignalR)](#real-time-communication-signalr)
  - [Push Notifications (FCM)](#push-notifications-fcm)
  - [Background Workers](#background-workers)
  - [Medication & Location Rules](#medication--location-rules)
  - [Configuration (Environment Variables)](#configuration-environment-variables)
  - [Deployment (Render)](#deployment-render)
- [Tech Stack & Packages](#tech-stack--packages)
- [Platform Configuration & Permissions](#platform-configuration--permissions)
- [Setup & Running Guide](#setup--running-guide)
- [Team & License](#team--license)

---

## Overview & Role-Based Experience

**AlzCare** brings together daily safety for Alzheimer's and dementia patients with remote monitoring, medication management, emergency response, and emotional/cognitive support for caregivers in a single platform.

This repository consists of two parts:

| Directory | Contents |
|---|---|
| `mobile/` | **Flutter** client application (patient and caregiver modes) |
| `Backend/` | **.NET 10 Web API** (PostgreSQL, EF Core, SignalR, Firebase, background workers) |

The mobile app communicates with the backend via REST API (Dio), SignalR (`/hubs/location`), and Firebase Cloud Messaging (FCM), and uploads media files to Firebase Storage.

### Role-Based Experience Summary

| Feature / Permission | Patient (`patient`) | Primary Admin (`primary admin`) | Care Team Member (`follower`) |
|---|---|---|---|
| **Background GPS location sharing** | Yes (adaptive service) | No | No |
| **Emergency (SOS) alert** | Yes (slide button) | No | No |
| **Live map & patient tracking** | No | Yes | Yes |
| **Add/remove safe zones (geofence)** | No | Yes | View only |
| **Medication scheduling & editing** | No | Yes | View only |
| **Daily medication check-off** | Yes | Yes | View status |
| **Memory feed (photo / audio)** | View & listen | Create / edit / delete | Create (own content) |
| **Care network management** | Generate invite code | Remove members, transfer admin, label | View / leave |
| **Alert center (notifications)** | Medication reminders | Manage all alerts | View alerts |

### Accessibility Principles (Patient Mode)

- **High readability & contrast:** Semantic color tokens managed via `ThemeExtension<AppColors>` across both light and dark themes.
- **Large touch targets & low cognitive load:** Simplified 4-tab navigation with clear status badges.
- **Accidental-trigger protection for SOS:** Slide-to-confirm (`SlideToSosButton`) emergency trigger instead of a single tap.
- **One-tap calling:** Direct phone calls via loved ones' cards (`tel:` scheme).

---

## Features

### Patient Mode

- **Accessible Home Screen (`PatientDashboardScreen`):** Daily medication progress badge, pending/completed medication cards, and quick access to loved ones.
- **Slide-to-SOS Emergency Alert (`SlideToSosButton`):** Attempts to acquire a high-accuracy GPS fix for up to `5 seconds`, falling back to the last known location on timeout. Even if no location is available, the emergency alert is sent immediately with `null` coordinates — **missing location never blocks a call for help.**
- **Quick-Call Loved Ones Grid:** One-tap dialing directly from photo cards of care team members (`url_launcher` / `tel:`).
- **Memory Feed:** Simplified interface for viewing photo/text cards and listening to voice messages shared by family members.

### Caregiver Mode

- **Multi-Patient Dashboard:** Instant switching between multiple patients via `ActivePatientSwitcherChip`, real-time safety summary with `SafetyStatusCard`, latest alert summary with `LatestAlertBanner`, and daily medication overview.
- **Live Map & Safe Zone Management:** Real-time patient tracking on a MapLibre vector map, creating/updating/deleting geofences, and displaying the caregiver's own location with heading indicator.
- **Medication Scheduling & Daily Tracking:** Configure medication name, dosage selector, weekly days, multiple time slots, start/end dates, and usage instructions; browse and mark daily dose logs with a date bar.
- **Voice & Visual Memory Creation:** Record and preview voice messages via microphone; create, edit, and delete cropped photo and text posts from camera or gallery.
- **Care Network (`care_network`):** Generate and accept invite codes, edit member relationship labels, transfer primary admin rights, remove members, leave the team, and view member details.
- **Alert Center (`notifications`):** List safe zone violations, lost location, missed medication, and SOS alerts; mark single/all as read, delete single/all, and jump directly to the relevant screen on tap.
- **Profile & Appearance:** Edit profile details, circular avatar crop/upload/remove, and Light / Dark / System theme selection.

### Onboarding & Authentication

- **App Onboarding Slides (`AppOnboardingScreen`):** Interactive walkthrough displayed on first launch.
- **Role-Based Setup (`PatientSetupScreen`, `CaregiverSetupScreen`):** Generate an invite code for patients; pair using an invite code for caregivers.
- **Authentication:** Role-based registration, session restoration, and 3-step OTP-verified password reset (`ForgotPasswordBottomSheet`: email → OTP code → new password).

---

## Screenshots

| Patient Mode — Home & SOS | Patient Mode — Medications | Patient Mode — Memory Feed |
| :---: | :---: | :---: |
| <img src="screenshots/patient_dashboard.png" alt="Patient Mode — Home & SOS" width="240" /> | <img src="screenshots/patient_medicine_screen.png" alt="Patient Mode — Medications" width="240" /> | <img src="screenshots/patient_memories.png" alt="Patient Mode — Memory Feed" width="240" /> |

| Caregiver — Dashboard | Caregiver — Live Map | Caregiver — Care Network |
| :---: | :---: | :---: |
| <img src="screenshots/caregiver_dashboard.png" alt="Caregiver — Dashboard" width="240" /> | <img src="screenshots/caregiver_map.png" alt="Caregiver — Live Map" width="240" /> | <img src="screenshots/caregiver_network.png" alt="Caregiver — Care Network" width="240" /> |

---

## System Architecture & Project Structure

The app follows **Feature-First Clean Architecture**. Each feature module is split into `data`, `domain`, and `presentation` layers, with shared infrastructure under `lib/core/`.

- **State Management:** `flutter_bloc` (`BLoC` and `Cubit`), `equatable`.
- **Functional Error Handling:** `fpdart` (`Either<Failure, T>`) for predictable error propagation across repositories/use cases, paired with a centralized `ErrorHandler`.
- **Navigation:** `go_router` with `StatefulShellRoute.indexedStack` (Patient: 4 tabs, Caregiver: 6 tabs), reactive auth redirection via `GoRouterRefreshStream(AuthBloc)`, and automatic audio pause on navigation via `AudioRouteObserver`.
- **Dual DI Container Architecture (`getIt` & `bgGetIt`):**
  - `injectable` + `get_it` (`getIt`) for the foreground UI isolate.
  - Lightweight, isolated `bgGetIt` for the background location service isolate (`location_bg_service.dart`), which does not share memory with the main app and registers only `FlutterSecureStorage`, `Dio` + `AuthInterceptor`, location repository/use cases, `Battery`, and `Connectivity`.

```mermaid
flowchart TD
  subgraph Presentation["Presentation Layer"]
    UI["Pages & Widgets"]
    BLOC["BLoC / Cubit"]
    ROUTER["GoRouter (StatefulShellRoute)"]
    OVERLAY["Connectivity & Permission Overlays"]
  end

  subgraph Domain["Domain Layer"]
    UC["UseCases"]
    ENT["Entities & Repository Interfaces"]
    EITHER["Either<Failure, T> (fpdart)"]
  end

  subgraph Data["Data & Infrastructure Layer"]
    REPO["Repository Implementations"]
    DIO["DioClient + Interceptors"]
    HUB["LocationHubDataSource (SignalR)"]
    CACHE["Audio & Image Cache Managers"]
    NOTIF["NotificationService & Local Alarms"]
  end

  subgraph External["External & Device Services"]
    REST["REST API"]
    SR["SignalR Hub (/hubs/location)"]
    FB["Firebase (FCM & Storage)"]
    DEV["GPS, Battery, Compass, Mic & Local Notifications"]
  end

  UI --> BLOC
  ROUTER --> UI
  OVERLAY --> UI
  BLOC --> UC
  UC --> ENT
  UC --> EITHER
  REPO --> ENT
  DIO --> REST
  HUB --> SR
  REPO --> DIO
  REPO --> HUB
  REPO --> CACHE
  NOTIF --> FB
  NOTIF --> DEV
  REPO --> FB
  REPO --> DEV
```

<details>
<summary><strong>Directory Tree & 13 Feature Module Responsibilities</strong></summary>

```text
lib/
├── core/
│   ├── cache/       # AppAudioCacheManager, AppImageCacheManager
│   ├── di/          # getIt (foreground) & bgGetIt (background), injectable config
│   ├── errors/      # ErrorHandler, Exceptions, Failures
│   ├── network/     # DioClient, ConnectivityService, Interceptors
│   ├── router/      # app_router.dart, AudioRouteObserver, GoRouterRefreshStream
│   ├── services/    # AppAudioPlayerService, AudioRecordService, MediaService, PermissionService
│   ├── theme/       # AppTheme, AppColors (ThemeExtension), ThemeCubit
│   ├── utils/       # SafeZoneCalculator, PhoneLauncher
│   └── widgets/     # Shared UI components
├── features/
│   ├── auth/
│   ├── care_network/
│   ├── caregiver/
│   ├── connectivity_overlay/
│   ├── location_tracking/
│   ├── map_viewer/
│   ├── medication/
│   ├── memory_content/
│   ├── notifications/
│   ├── onboarding/
│   ├── patient/
│   ├── permission_overlay/
│   └── profile/
├── firebase_options.dart
└── main.dart
```

| Module | Responsibility |
|---|---|
| `auth` | Login, role-based registration, JWT session check, logout, and 3-step OTP password reset |
| `onboarding` | App walkthrough slides, patient/caregiver initial setup, and invite-code pairing |
| `patient` | Patient home screen, daily medication summary, quick-call loved ones, and slide-to-SOS |
| `caregiver` | Multi-patient caregiver dashboard, safety status card, and latest alert banner |
| `medication` | Medication CRUD, daily intake logs, and date-based list/detail views |
| `location_tracking` | Background GPS service on patient devices and `AdaptiveLocationTrackerPolicy` decision engine |
| `map_viewer` | MapLibre vector map, SignalR live tracking, safe zone management, and caregiver location |
| `memory_content` | Memory feed and content creation via sub-modules (`feed`, `create_audio_post`, `create_text_post`) |
| `care_network` | Care team list, invite codes, relationship labels, admin transfer, and member management |
| `notifications` | FCM + local notification orchestration, 6 notification channels, alert center, and medication alarms |
| `profile` | Profile editing, avatar management, and theme mode selection |
| `permission_overlay` | Role-based mandatory permission shield and Android exact alarm / battery exemption handling |
| `connectivity_overlay` | Real internet reachability verification and offline overlay guard |

</details>

---

## Core Services & Workflows

### Adaptive Background Location Tracking Engine

Location collection and reporting are strictly separated by user role:

- **Patient (`patient`):** The background location service (`LocationBgService`) is only configured (`autoStart: false`) in `main.dart`. It is started by `PermissionOverlayRepositoryImpl` once the patient session, enabled GPS, and **"Always"** location permission are all verified.
- **Caregiver (`caregiver`):** The background location reporting service is **never run** on caregiver devices; if found active during session or permission checks, it is stopped immediately.
- **Session Safety:** Before sending updates, the background isolate validates the JWT patient session with a `60-second` cached TTL. If the token is missing or a `401` fails fresh validation, all subscriptions are cancelled and `stopSelf()` terminates the service.
- **Platform Mechanism:**
  - **Android:** `FOREGROUND_SERVICE_LOCATION` + `WatchdogReceiver` + `autoStartOnBoot: true` + low-priority persistent notification channel (`location_channel`, ID: `888`).
  - **iOS:** Continuous location updates (`allowBackgroundLocationUpdates: true`, `pauseLocationUpdatesAutomatically: false`) + periodic `onIosBackground` Background Fetch (minimum `60-second` interval).

`AdaptiveLocationTrackerPolicy` uses 3 power modes plus a low-battery overlay profile to preserve battery without missing real movement:

```mermaid
stateDiagram-v2
  [*] --> active: "Service started"
  active --> stationary: "4 min stationary"
  stationary --> deepStationary: "20 min stationary"
  stationary --> active: "Real movement or vehicle speed (>= 3.5 m/s, >= 15 m)"
  deepStationary --> active: "Real movement or vehicle speed (>= 3.5 m/s, >= 15 m)"

  note right of active
    When battery <= 20% and not charging,
    the Low Battery Profile overrides all modes;
    returns to normal immediately when plugged in.
  end note
```

**5-Stage Location Evaluation Pipeline (`evaluatePosition`):**

1. **Indoor GPS Drift Filter:** If accuracy radius `> 80 m` and a prior position has been sent, samples are rejected as noise unless displacement exceeds `max(accuracy × 1.2, 100 m)`.
2. **Real Movement & Vehicle Speed Detection:** Minimum displacement is `25 m` on normal battery and `40 m` on low battery. Waking from stationary requires `max(minMove, 40 m, accuracy × 1.1)`. Speed `≥ 3.5 m/s` (~12.6 km/h) with displacement `≥ 15 m` switches immediately to `active`.
3. **Exponential Backoff on Errors:** Consecutive send failures back off from `15 s → 30 s → 60 s → 120 s → 240 s → max 5 min`, resetting on reconnection or success.
4. **Throttle & Trailing-Edge Flush:** Normal battery throttles at `25 s` (`15 s` fast movement); low battery throttles at `50 s` (`30 s` fast movement). Throttled real movement is queued and flushed once the window expires.
5. **Concurrency, Offline & Maintenance Checks:** An `isSending` lock prevents overlapping requests (`pendingPosition` queue). A `2-minute` maintenance timer manages stationary transitions and **heartbeat** sends (`10 min` normal, `15 min` deep stationary, `20 min` low battery). Charging state transitions are debounced by `30 s`.

<details>
<summary><strong>Platform GPS Stream Profiles & Parameter Reference</strong></summary>

| Mode / Battery State | Accuracy | Android Distance / Interval | iOS Distance / ActivityType |
|---|---|---|---|
| **Active (Normal Battery)** | `High` | `25 m` / `15 s` | `25 m` / `otherNavigation` |
| **Active (Low Battery ≤ 20%)** | `Medium` | `35 m` / `30 s` | `35 m` / `other` |
| **Stationary (4+ min idle)** | `Medium` | `40 m` / `60 s` | `50 m` / `other` |
| **Deep Stationary (20+ min idle)** | `Medium` | `50 m` / `60 s` | `100 m` / `other` |

| Parameter | Value | Description |
|---|---|---|
| Maintenance timer | `2 min` | Stationary transition and heartbeat check |
| Heartbeat (normal / deep stationary / low battery) | `10 min` / `15 min` / `20 min` | Liveness and battery report while idle |
| Stationary / DeepStationary threshold | `4 min` / `20 min` | Power step-down after last real movement |
| Low battery threshold | `≤ 20%` (unplugged) | Switches accuracy, distance, throttle, and heartbeat profile |
| Standard throttle (normal / low battery) | `25 s` / `50 s` | Rate limit for consecutive normal movement sends |
| Fast movement throttle (normal / low battery) | `15 s` / `30 s` | Rate limit for vehicle speed or `≥ 100 m` jumps |
| Indoor GPS drift threshold | `> 80 m` | Filters inaccurate indoor GPS drift |
| Backoff range | `15 s → 5 min` | Exponential backoff on consecutive send failures |
| Charging state debounce | `30 s` | Smooths rapid plug/unplug events |
| iOS Background Fetch min interval | `60 s` | Minimum spacing between background wakeups |
| Background JWT cache TTL | `60 s` | Session validation without thrashing secure storage |
| SOS GPS timeout | `5 s` (`High`) | Falls back to last known location / `null` on timeout |
| Caregiver map GPS timeout / filter | `3 s` / `15 m` (`High`) | Used only for caregiver's own position on the Map tab |

</details>

---

### Live Map, SignalR & Safe Zones

- **MapLibre GL + OpenFreeMap Vector Tiles:** Uses vector tile styles instead of raster PNG tiles (`MapLibreStyleConfig`): `bright` (`https://tiles.openfreemap.org/styles/bright`) in light mode and `fiord` (`https://tiles.openfreemap.org/styles/fiord`) in dark mode.
- **Real-Time Stream (`LocationHubDataSourceImpl`):** Connects to SignalR (`/hubs/location`) with a JWT `accessTokenFactory`, subscribes via `SubscribeToPatientTracking`, and forwards `ReceiveLocationUpdate` and `SafeZonesUpdated` events to broadcast streams. `_resubscribe` runs automatically after `.withAutomaticReconnect()`, and a `_connectionGeneration` counter prevents race conditions from stale async connections.
- **Resource Saving Policy:**
  - The caregiver's own GPS stream (3-stage: `getLastKnownPosition` → `3 s` timeout `getCurrentPosition` → `15 m` `getPositionStream`) runs only while the **Map tab (index 2)** is active in the foreground.
  - The live SignalR connection is kept active only on the **Dashboard (tab 0)** and **Map (tab 2)** tabs.
- **Web Mercator `SafeZoneCalculator`:** Converts between fixed screen-pixel circles and real-world meter radii (latitude-compensated via `cos(lat)`) and inverse zoom (`2.0..19.0`) on MapLibre's `512 px` vector tile projection.
- **Map Details:** Heading cone via `flutter_compass`, expandable patient markers, and deterministic marker z-order sorting (`patient_marker_z_order.dart`).

---

### Notification Orchestration & Local Medication Alarm System

`NotificationService` orchestrates both remote **Firebase Cloud Messaging (FCM)** messages and on-device scheduled medication alarms from a single center:

```mermaid
flowchart LR
  FCM_FG["FCM Foreground (onMessage)"] --> NS["NotificationService"]
  FCM_BG["FCM Background / Terminated"] --> BG_FLAG["NetworkSyncFlagStorage (NETWORK_UPDATED)"]
  FCM_BG --> OS_BANNER["OS Notification Banner"]
  OS_BANNER --> NS
  LOCAL["Local Medication Alarms (zonedSchedule)"] --> NS

  NS --> FILTER["Session & Role Filter + 1500 ms Dedup"]
  FILTER --> READ["Mark Alert as Read"]
  FILTER --> ROUTE["go_router Role-Based Deep Link"]
```

- **6 Dedicated Android Channels & iOS `InterruptionLevel`:**
  - `emergency_sos_channel` (`max`, `alarm` category, triple vibration `[0, 500, 250, 500, 250, 500]`, iOS `timeSensitive`)
  - `safezone_alerts_channel` (`max`, iOS `timeSensitive`)
  - `medication_reminders_channel` (`max`, `alarm` category + `fullScreenIntent`, iOS `timeSensitive`)
  - `care_team_channel` (`high`, iOS `active`)
  - `status_updates_channel` (`default`, iOS `active`)
  - `alzcare_high_priority_channel` (`max`, iOS `active`)
- **Diff-Based Local Medication Alarms (`calculateMedicationAlarms`):**
  - Calculates one-time (`none`), daily (`daily`), and weekly (`weekly`) alarms in the `Europe/Istanbul` time zone.
  - Generates deterministic 31-bit positive alarm IDs using **FNV-1a** hashing; syncing only touches added, changed, or removed alarms.
  - Uses a 3-tier scheduling fallback against Android Doze and OEM restrictions: `alarmClock` → `exactAllowWhileIdle` → `inexactAllowWhileIdle`.
- **Duplicate Prevention & Silent Sync:** Background FCM messages are displayed directly by the OS without recreating duplicate local notifications. On `NETWORK_UPDATED`, only a refresh flag is persisted to disk via `NetworkSyncFlagStorage` for the foreground isolate to consume.

---

### Voice & Visual Memory System, Media Processing & Caching

- **Single Central Audio Player (`AppAudioPlayerService`):** Manages a single `just_audio` `AudioPlayer` instance app-wide:
  - Architecturally prevents two audio tracks from playing simultaneously.
  - Separates `trackListenable` from `positionListenable` (`~60 FPS` / `16 ms`) so only the active card rebuilds during playback.
  - Maintains a `50`-entry LRU resume-position cache and protects against resume frame jitter (`_positionFloorOnResume`).
  - Automatically pauses on `AudioSession` interruptions (phone calls, unplugged headphones), `WidgetsBindingObserver` (backgrounding), and `AudioRouteObserver` (route changes).
- **Audio Recording (`AudioRecordService`):** Records `AAC-LC`, `128 kbps`, `44.1 kHz` `.m4a` files via `record`; stops active playback before recording and cleans up temp files on cancel.
- **Image Processing (`MediaService`) & Firebase Storage:** Theme-aware `image_picker` + `image_cropper` UI (`avatar`: `600×600` 1:1 circular crop; `memoryPhoto`: max `1600 px` JPEG). Media files are uploaded/deleted via `FirebaseStorageRepositoryImpl` with `cacheControl: public, max-age=31536000`.
- **Disk & Memory Caches:**
  - `AppAudioCacheManager`: `7-day` / `50`-file disk cache + `200`-entry LRU duration cache in `SharedPreferences`.
  - `AppImageCacheManager`: `7-day` / `50`-file disk cache + automatic memory/disk eviction of previous avatars when profile photo URLs change.

---

### Network Security, Permissions, Connectivity & Theme Layers

- **JWT & `AuthInterceptor`:** Stores access tokens encrypted in `FlutterSecureStorage`. Concurrent `401` responses share a single `_refreshTokenFuture` lock; if the refresh request itself returns `401`/`403`, the loop breaks and the session is cleared. Compatible with both `getIt` and `bgGetIt`.
- **Permission Guard (`PermissionOverlayHost`):**
  - **Patient:** GPS service + Foreground location + "Always" background location + Notifications + Android exact alarm (`SCHEDULE_EXACT_ALARM`) + Battery optimization exemption (`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`).
  - **Caregiver:** Notification permission.
  - Once patient permissions are satisfied, the background location service starts automatically and the FCM token syncs with the backend.
- **Connectivity Guard (`ConnectivityOverlayHost` & `ConnectivityService`):** Verifies actual internet reachability via `connectivity_plus` and `internet_connection_checker_plus`. `ConnectivityInterceptor` triggers immediate checks on Dio connection errors; listeners pause when the app enters the background.
- **Dual Theme (`ThemeCubit` & `AppColors`):** Persists Light / Dark / System preference in `SharedPreferences` and syncs system bars via `SystemUiMode.edgeToEdge`.

---

## Backend (AlzCare API)

The server powering the mobile app lives in `Backend/`: **.NET 10 Web API**, **Entity Framework Core** on **PostgreSQL**, **SignalR** for real-time location, **Firebase Admin SDK** for push notifications and storage, and **Brevo** for email. Runs as a Docker container on Render.

### Layered Architecture (Clean Architecture)

| Layer | Project | Responsibility |
|---|---|---|
| **Domain** | `AlzheimerApp.Domain` | Pure C# entities and enums (`UserRole`, `MedicineStatus`, `SafeZoneStatus`, `AlertType`, etc.). Zero external dependencies. |
| **Application** | `AlzheimerApp.Application` | Business logic (services), DTOs, repository/service interfaces, authorization policy (`PatientPermissions`), scheduling and geofence helpers (`ScheduleCalendar`, `SafeZoneGeometry`). |
| **Infrastructure** | `AlzheimerApp.Infrastructure` | `ApplicationDbContext`, EF Core migrations, repositories, and external service implementations (`FirebaseNotificationService`, `FirebaseStorageService`, `BrevoEmailService`). |
| **API** | `AlzheimerApp.API` | Thin controllers, `LocationHub` (SignalR), background workers (`BackgroundJobs`), and `Program.cs` wiring. |

```mermaid
flowchart LR
  APP["Flutter App"] -->|"REST + JWT"| API["API Layer<br/>Controllers"]
  APP <-->|"WebSocket + JWT"| HUB["LocationHub<br/>/hubs/location"]
  API --> SVC["Application<br/>Services & Rules"]
  HUB --> SVC
  JOBS["BackgroundJobs<br/>4 workers"] --> SVC
  SVC --> REPO["Infrastructure<br/>Repositories"]
  REPO --> DB[("PostgreSQL")]
  SVC --> FCM["Firebase Cloud Messaging"]
  SVC --> STO["Firebase Storage"]
  SVC --> MAIL["Brevo Email API"]
  FCM -->|"Push"| APP
```

### Data Model

```mermaid
erDiagram
  User ||--o{ PatientFollower : "as patient"
  User ||--o{ PatientFollower : "as follower"
  User ||--o{ PatientInvite : "invite codes"
  User ||--o{ LocationLog : "locations"
  User ||--o{ SafeZone : "safe zones"
  User ||--o{ Medicine : "medications"
  Medicine ||--o{ MedicineLog : "daily doses"
  User ||--o{ MemoryContent : "memories"
  User ||--o{ AlertHistory : "alerts"
  AlertHistory ||--o{ AlertRead : "per-user read/deleted"
```

| Table | Contents |
|---|---|
| `Users` | Account (role, email, BCrypt password hash, phone, profile photo, `FcmToken`, password reset code hash) |
| `PatientFollowers` | Patient ↔ follower link, relationship label, and `IsPrimary` (team admin) |
| `PatientInvites` | Invite codes (admin invite / member invite, expiration) |
| `LocationLogs` | Coordinates, accuracy, battery, charging, `ZoneStatus` (0/1/2), notification-sent flag |
| `SafeZones` | Center + radius (meters), active/inactive |
| `Medicines` | Medication rule: times (`interval[]`), per-time dose (`text[]`), days, date range |
| `MedicineLogs` | Single dose: scheduled instant (UTC), status, taken time, snapshot dosage, reminder-sent flag |
| `MemoryContents` | Photo / audio / identity card memories (uploader, person name, relationship) |
| `AlertHistories` + `AlertReads` | Alert center; read and deleted flags are tracked **per user** |

### Authentication & Authorization

- **JWT (7-day expiry):** User identity is always read from the token's `NameIdentifier` claim; `userId` is never trusted from clients.
- **Roles (`UserRole`):** `0` Patient, `1` Follower (caregiver), `2` Admin (system admin). Only `0` and `1` can be chosen during registration.
- **Per-patient permissions:** The JWT role determines which app flow opens. Actions permitted on a specific patient are computed by `PatientPermissions`, enforced by the API (`403 { error }`), and returned in `my-patients` / dashboard responses as `permissions`:

| Permission | Patient | Team Admin (primary) | Other Followers |
|---|---|---|---|
| View (`canView`) | ✅ | ✅ | ✅ |
| Mark doses (`canMarkDoses`) | ✅ | ✅ | ✅ |
| Manage medications (`canManageMedicines`) | ❌ | ✅ | ❌ |
| Manage safe zones (`canManageSafeZones`) | ❌ | ✅ | ❌ |
| Add memories / edit own (`canAddMemories`) | ❌ | ✅ | ✅ |
| Manage all memories (`canManageAllMemories`) | ❌ | ✅ | ❌ |
| Manage care team (`canManageCareTeam`) | ❌ | ✅ | ❌ |

- **SignalR auth:** Since WebSocket clients cannot send headers, tokens are accepted via `?access_token=` strictly on `/hubs` routes. `SubscribeToPatientTracking` permits only the patient, their care team, and system admins.
- **Forgot password:** Sends a 6-digit email code (15-min validity, 60-sec resend cooldown, invalidated after 5 wrong attempts, stored hashed). Unregistered emails return the exact same response.

### REST API Endpoints

All endpoints are prefixed with `/api`. Every endpoint except `register`, `login`, and password reset requires `Authorization: Bearer <token>`. Swagger UI is available at `/swagger`.

<details>
<summary><strong>All endpoints</strong></summary>

| Module | Method & Path | Description |
|---|---|---|
| **Auth** | `POST /Auth/register` | Register (role `0` or `1`, optional profile photo URL) |
| | `POST /Auth/login` | Login → `token` + `user` |
| | `POST /Auth/refresh-my-token` | Issue a fresh JWT with current user info |
| | `POST /Auth/forgot-password` | Send 6-digit reset code by email |
| | `POST /Auth/verify-reset-code` | Verify code without consuming it |
| | `POST /Auth/reset-password` | Code + new password |
| **Users** | `PUT /Users/me` | Update profile (name, phone, email, password) |
| | `POST /Users/me/photo` | Upload profile photo (jpg/png/webp, file signature checked) → Firebase Storage |
| | `PUT /Users/fcm-token` | Save device FCM token |
| **Patient** | `GET /Patient/dashboard` | Patient home: today's doses, loved ones |
| **Follower** | `GET /Follower/my-patients` | Followed patients + `permissions` per patient |
| | `GET /Follower/patient/{id}/dashboard` | Caregiver dashboard: last location, `zoneStatus`, medication summary, latest alert, unread count |
| | `POST /Follower/invite/generate` · `POST /Follower/invite/accept` | Generate invite code / join team with code |
| | `GET /Follower/patient/{id}/has-admin` | Check if patient has a team admin |
| | `GET /Follower/patient/{id}/team` | Care team member list |
| | `PUT /Follower/patient/{id}/members/{followerId}/relationship` | Update relationship label |
| | `PUT /Follower/patient/{id}/transfer-admin/{newAdminId}` | Transfer admin role |
| | `DELETE /Follower/patient/{id}/remove/{followerId}` · `DELETE /Follower/patient/{id}/leave` | Remove member / leave team |
| | `POST /Follower/link` | Manual link (system admin only) |
| **Location** | `POST /Location/log` | Log location + battery from patient device (patient only) |
| | `GET /Location/patients/latest` | Latest location, `zoneStatus`, phone, and active safe zones for all patients (single request) |
| | `GET /Location/patient/{id}/latest` · `GET /Location/patient/{id}/history` | Single patient latest location / location history |
| **SafeZone** | `GET /SafeZone/patient/{id}` | Safe zones (`?includeInactive=true` includes paused zones) |
| | `POST /SafeZone` · `PUT /SafeZone/{id}` · `DELETE /SafeZone/{id}` | Create / update / delete (admin) |
| **Medicine** | `POST /Medicine` · `PUT /Medicine/{id}` · `DELETE /Medicine/{id}` | Medication CRUD (admin); per-time doses via `schedules` |
| | `GET /Medicine/patient/{id}` · `GET /Medicine/{id}` | List medications / single medication |
| **MedicineLogs** | `GET /MedicineLogs/patient/{id}/date/{yyyy-MM-dd}` | Doses for that day (Turkey calendar date) |
| | `PUT /MedicineLogs/{id}/status` | Mark dose taken (`1`) / undo (`0`) |
| **MemoryContent** | `POST /MemoryContent` · `PUT /MemoryContent/{id}` · `DELETE /MemoryContent/{id}` | Create / partial update / delete memory |
| | `GET /MemoryContent/patient/{id}` · `GET /MemoryContent/patient/{id}/profiles` | Filtered memories / paginated per-person cards |
| **Alerts** | `GET /Alerts/patient/{id}` | Alert center (per-user read state) |
| | `PUT /Alerts/{id}/read` · `PUT /Alerts/patient/{id}/read-all` | Mark as read |
| | `DELETE /Alerts/{id}` · `DELETE /Alerts/patient/{id}` | Delete from user's own list |
| | `POST /Alerts/emergency` | SOS (patient only; repeated presses within 60 s suppress duplicate push) |
| **System** | `GET /health` | Status, process start time, and last run timestamp of each worker |

</details>

### Real-Time Communication (SignalR)

The `/hubs/location` hub maintains one group per patient. Clients subscribe with `SubscribeToPatientTracking(patientId)` and receive:

| Event | When | Payload |
|---|---|---|
| `ReceiveLocationUpdate` | Patient sends a location | `{ patientId, latitude, longitude, recordedAt, zoneStatus, batteryLevel, isCharging }` |
| `SafeZonesUpdated` | Safe zone added, edited, or deleted | `{ patientId, safeZones: [...] }`: full list of active zones; client replaces list as-is |

### Push Notifications (FCM)

The mobile app routes based on `data["type"]`. All messages except `NETWORK_UPDATED` display a title and body; `NETWORK_UPDATED` is silent (data-only).

| `type` | Recipient | When |
|---|---|---|
| `SAFEZONE_EXIT` | Care team | Exit from safe zone + reminders at 15, 30, 45, and 60 min while outside (`isReminder: "true"`) |
| `SAFEZONE_RETURN` | Care team | Return to safe zone after an exit |
| `LOCATION_LOST` / `LOCATION_RESTORED` | Care team | No location for 1 hour / location resumes |
| `EMERGENCY_SOS` | Care team | Patient triggered SOS (includes coordinates if available) |
| `MEDICATION_REMINDER` | Patient | Dose still not taken 15 min after scheduled time |
| `MEDICATION_MISSED` | Care team | Dose still not taken 60 min after scheduled time (marked `Missed`) |
| `ROLE_UPDATED` | New admin | Admin role transferred |
| `CARE_TEAM_JOINED` / `CARE_TEAM_REMOVED` | Admin / removed member | Member joined / removed from team |
| `NETWORK_UPDATED` (silent) | Patient + team (excluding actor) | Any team change; triggers silent client refresh |

Persisted alert center types (`alertType`): `0` safe zone exit, `2` missed medication, `3` SOS, `5` location lost. Detailed payloads are documented in `FCM_BILDIRIMLERI.md`.

### Background Workers

| Worker | Interval | Task |
|---|---|---|
| `MedicineDailyGeneratorWorker` | On startup + daily at 00:01 (Turkey) | Generates today's pending doses for active medications |
| `MedicineAlarmWorker` | Every 1 min | Sends `MEDICATION_REMINDER` to patients for doses unlogged 15 min past due |
| `MedicineStatusSweeperWorker` | Every 5 min | Marks doses 60 min past due as `Missed` and sends `MEDICATION_MISSED` to the team |
| `LocationWatchdogWorker` | Every 5 min | Sends `LOCATION_LOST` for patients silent for 1 hour (once per silence period) |

Each worker writes its last run timestamp to `WorkerHeartbeat`, exposed by `GET /health`. If the server wakes from sleep, stale events outside the 30-minute notification window are updated silently without firing notifications.

### Medication & Location Rules

- **Time zone:** Medication schedules use Turkey local time (`Europe/Istanbul`); dose `scheduledAt` values are stored in UTC. Daily views follow the Turkey calendar day.
- **One medication = one record:** Multiple daily times are stored in a single record via `scheduleTimes` (or `schedules` for per-time dosages). Each dose snapshots its dosage at creation so future edits never corrupt history.
- **Dose statuses:** `0` pending, `1` taken, `2` missed, `3` overdue (past scheduled time, under 60 min; computed in API responses only). Doses are never backfilled for past days.
- **Safe zone status (`zoneStatus`):** `0` no zones defined, `1` inside, `2` outside. Dashboard and map evaluate against the **current** active zones using the latest location. Accuracy radius (capped at 50 m) is credited in the patient's favor near boundaries.

### Configuration (Environment Variables)

`appsettings.json` is excluded via `.gitignore`. Production settings are supplied via double-underscore environment variables:

| Variable | Description |
|---|---|
| `ConnectionStrings__DefaultConnection` | PostgreSQL connection string. Render's `postgres://user:pass@host:port/db` format is automatically converted to Npgsql format in `Program.cs`. |
| `JwtSettings__Secret` · `JwtSettings__Issuer` · `JwtSettings__Audience` | JWT signing settings |
| `FirebaseSettings__Type` · `__ProjectId` · `__PrivateKeyId` · `__PrivateKey` · `__ClientEmail` · `__ClientId` | Firebase service account (FCM). Escaped `\n` in `PrivateKey` are converted to real newlines in `Program.cs`. |
| `FirebaseSettings__StorageBucket` | Storage bucket for profile photos |
| `BrevoSettings__ApiKey` · `BrevoSettings__SenderEmail` · `BrevoSettings__SenderName` | Password reset emails (verified sender in Brevo) |
| `MedicineSettings__TimeZone` · `__ReminderDelayMinutes` · `__MissedAfterMinutes` · `__NotificationWindowMinutes` | Optional; defaults are `Europe/Istanbul`, `15`, `60`, `30` |

### Deployment (Render)

- Multi-stage build via `Backend/Dockerfile`; container listens on port `8080`.
- **Automatic migrations:** `MigrateAsync()` runs on startup so new migrations apply automatically. Ensure Render logs contain no `An error occurred while migrating` entries after deploy.
- **Email:** Because Render's free tier blocks SMTP ports (25, 465, 587), emails are sent over Brevo's HTTPS API.
- **Sleep prevention:** Free-tier services sleep after 15 minutes of inactivity, pausing background workers. Calling `GET /health` every 10 minutes via a service such as cron-job.org keeps it awake.

---

## Tech Stack & Packages

| Layer | Technology |
|---|---|
| **Framework & Language** | Flutter, Dart `^3.11.4` |
| **State Management** | `flutter_bloc`, `equatable` |
| **Navigation** | `go_router` |
| **Dependency Injection** | `get_it`, `injectable` |
| **Networking & Real-Time** | `dio`, `signalr_netcore`, `connectivity_plus`, `internet_connection_checker_plus` |
| **Maps & Location** | `maplibre` + `OpenFreeMap`, `geolocator`, `latlong2`, `flutter_compass`, `flutter_background_service` |
| **Notifications & Scheduling** | `firebase_core`, `firebase_messaging`, `flutter_local_notifications`, `timezone` |
| **Media & Storage** | `firebase_storage`, `record`, `just_audio`, `audio_session`, `image_picker`, `image_cropper`, `cached_network_image`, `flutter_cache_manager` |
| **Security & Local Data** | `flutter_secure_storage`, `jwt_decoder`, `shared_preferences`, `flutter_dotenv` |
| **Codegen & Utilities** | `fpdart`, `json_annotation`, `json_serializable`, `injectable_generator`, `build_runner`, `intl`, `battery_plus`, `permission_handler`, `app_settings`, `url_launcher` |
| **Backend Framework** | .NET 10 Web API (ASP.NET Core), Clean Architecture |
| **Backend Data** | PostgreSQL, Entity Framework Core 10 + `Npgsql.EntityFrameworkCore.PostgreSQL` (code-first, auto-migrations) |
| **Backend Real-Time & Push** | SignalR, `FirebaseAdmin` (FCM), `Google.Cloud.Storage.V1` (Firebase Storage), Brevo email API |
| **Backend Security & Validation** | JWT Bearer (`Microsoft.AspNetCore.Authentication.JwtBearer`), `BCrypt.Net-Next`, `FluentValidation` |
| **Backend Docs & Deploy** | Swagger (`Swashbuckle.AspNetCore`), Docker, Render |

<details>
<summary><strong>Packages & Roles (<code>pubspec.yaml</code> Summary)</strong></summary>

| Category | Packages | Role |
|---|---|---|
| Architecture & DI | `flutter_bloc`, `equatable`, `fpdart`, `get_it`, `injectable` | BLoC/Cubit, value equality, `Either` error model, and DI |
| Navigation | `go_router` | Role-based declarative routing and `StatefulShellRoute` |
| Networking | `dio`, `signalr_netcore`, `connectivity_plus`, `internet_connection_checker_plus` | REST client, live location hub, and real reachability check |
| Security & Config | `flutter_secure_storage`, `jwt_decoder`, `flutter_dotenv`, `shared_preferences` | JWT storage/decoding, `.env` loading, and local preferences |
| Maps & Location | `maplibre`, `latlong2`, `geolocator`, `flutter_compass`, `flutter_background_service`, `battery_plus` | Vector maps, GPS, compass heading, background service, and battery profile |
| Notifications | `firebase_core`, `firebase_messaging`, `flutter_local_notifications`, `timezone` | FCM push and diff-based scheduled local medication alarms |
| Media & Cache | `firebase_storage`, `record`, `just_audio`, `audio_session`, `image_picker`, `image_cropper`, `path_provider`, `cached_network_image`, `flutter_cache_manager` | Audio record/play, image cropping, cloud storage, and disk caching |
| Permissions & System | `permission_handler`, `app_settings`, `url_launcher`, `intl` | Permissions, settings links, phone dialing, and localization |
| Codegen & Assets | `build_runner`, `injectable_generator`, `json_serializable`, `json_annotation`, `flutter_launcher_icons`, `flutter_native_splash` | DI/JSON codegen, app icon, and native splash |

</details>

---

## Platform Configuration & Permissions

| Aspect | Android | iOS |
|---|---|---|
| **Min / Compile Target** | `minSdk 24` / `compileSdk 37` / Java 17 | `iOS 15.0+` |
| **Extra Build Config** | `coreLibraryDesugaring` (`desugar_jdk_libs`) | CocoaPods (`use_frameworks!` / standard Podfile) |
| **Background Mechanism** | `BackgroundService` (`foregroundServiceType="location"`), `WatchdogReceiver`, `ScheduledNotificationBootReceiver` | `UIBackgroundModes`: `location`, `fetch`, `processing`, `remote-notification`; `BGTaskScheduler`: `dev.flutter.background.refresh` |
| **Key Permissions** | `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `ACCESS_BACKGROUND_LOCATION`, `FOREGROUND_SERVICE_LOCATION`, `WAKE_LOCK`, `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `USE_FULL_SCREEN_INTENT`, `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`, `RECEIVE_BOOT_COMPLETED`, `VIBRATE`, `RECORD_AUDIO`, `CAMERA`, `READ_MEDIA_IMAGES` | `NSLocationAlwaysAndWhenInUseUsageDescription`, `NSLocationAlwaysUsageDescription`, `NSLocationWhenInUseUsageDescription`, `NSMicrophoneUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSCameraUsageDescription` |
| **External URL Schemes** | `tel`, `https`, `geo` | `tel`, `maps` |

---

## Setup & Running Guide

### A) Backend

**Prerequisites:** .NET 10 SDK, PostgreSQL (local or Render), `dotnet-ef` (`dotnet tool install --global dotnet-ef`), a Firebase service account, and a Brevo account (for password reset emails).

1. Create `Backend/AlzheimerApp.API/appsettings.Development.json` (do not commit):

```json
{
  "ConnectionStrings": { "DefaultConnection": "Host=localhost;Port=5432;Database=alzcare;Username=postgres;Password=postgres" },
  "JwtSettings": { "Secret": "<at least 32 characters>", "Issuer": "AlzCare", "Audience": "AlzCareApp" },
  "FirebaseSettings": {
    "Type": "service_account",
    "ProjectId": "<project-id>",
    "PrivateKeyId": "<...>",
    "PrivateKey": "-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n",
    "ClientEmail": "<...>",
    "ClientId": "<...>",
    "StorageBucket": "<project-id>.firebasestorage.app"
  },
  "BrevoSettings": { "ApiKey": "<...>", "SenderEmail": "<verified sender>", "SenderName": "AlzCare" }
}
```

2. Run the API. Migrations apply automatically on startup:

```bash
cd Backend
dotnet run --project AlzheimerApp.API
```

3. Swagger: `http://localhost:<port>/swagger`, Health: `http://localhost:<port>/health`.

To generate a new migration after schema changes (applied automatically on next startup):

```bash
dotnet ef migrations add <MigrationName> -p AlzheimerApp.Infrastructure -s AlzheimerApp.API
```

**Deploying to Render:** Create a Web Service using `Backend/Dockerfile` and configure the environment variables listed in [Configuration](#configuration-environment-variables). Render's PostgreSQL URL (`postgres://user:pass@host:5432/db`) can be passed directly to `ConnectionStrings__DefaultConnection`; `Program.cs` converts it to Npgsql format (append `:5432` if no port is present).

### B) Mobile App

Run the commands below inside `mobile/`.

#### Prerequisites

- **Flutter SDK** and **Dart SDK** (`^3.11.4`)
- **Android Studio** + Android SDK + **JDK 17** (for Android builds)
- **Xcode** + **CocoaPods** (for iOS builds, macOS required)
- **FlutterFire CLI** (to connect your own Firebase project)

#### Step 1 — Install Dependencies

```bash
flutter pub get
```

For iOS, install Pods:

```bash
cd ios && pod install && cd ..
```

#### Step 2 — Create Environment File (`.env`)

Create `.env` inside `mobile/` with your backend URL (local LAN IP for local development, Render URL for production):

```env
BASE_URL=https://api.example.com
```

> `.env` is bundled as an asset in `pubspec.yaml`; never commit real API URLs or secrets.

#### Step 3 — Configure Firebase

Enable **Cloud Messaging (FCM)** and **Firebase Storage** in your Firebase project, then run FlutterFire CLI:

```bash
flutterfire configure
```

This generates/updates:

- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`
- `lib/firebase_options.dart`

#### Step 4 — Run Code Generation

Generate `injectable` (DI) and `json_serializable` files:

```bash
dart run build_runner build --delete-conflicting-outputs
```

#### Step 5 — Run the App

```bash
flutter run
```

> **Note:** Background location tracking, `SCHEDULE_EXACT_ALARM`, battery optimization exemptions, and real FCM push notifications behave differently or are restricted on emulators/simulators; testing on a **physical device** is recommended.

---

## Team & License

### Project Team

| Name | Role | GitHub |
|---|---|---|
| [Ekrem Baş](https://www.linkedin.com/in/ekrem-bas/) | `Frontend Developer (Mobile)` | [@ekrem-bas](https://github.com/ekrem-bas) |
| [Eymen Saitoğlu](https://www.linkedin.com/in/ayman-saeid-/) | `Backend Developer` | [@aymansaeid](https://github.com/aymansaeid) |

### License

This project is licensed under the **[MIT License](LICENSE)**.
